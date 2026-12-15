import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_platform.dart';

/// Selected gallery assets plus the first cached thumbnail returned immediately
/// by [AndroidGalleryPicker.pickSelection] so the workspace can drive a single
/// continuous import progress overlay without double-spinner transitions.
class GalleryPickSelection {
  const GalleryPickSelection({required this.assets, this.previewThumb});

  final List<GalleryAsset> assets;
  final Uint8List? previewThumb;

  bool get isEmpty => assets.isEmpty;
}

class _ByteSlot extends ValueNotifier<Uint8List?> {
  _ByteSlot(super.value);
  bool get isIdle => !hasListeners;
}

/// Shared bounded byte LRU cache with per-key [ValueNotifier]s used by both
/// grid thumbnails (200 entries) and fullscreen previews (18 entries).
class _ByteLruCache {
  _ByteLruCache({
    required this.maxEntries,
    required this.loader,
    this.trackFailures = false,
  });

  final int maxEntries;
  final Future<Uint8List?> Function(String id) loader;
  final bool trackFailures;

  final LinkedHashMap<String, Uint8List> _entries =
      LinkedHashMap<String, Uint8List>();
  final Map<String, _ByteSlot> _notifiers = <String, _ByteSlot>{};
  final Set<String> _inFlight = <String>{};
  final Set<String> _failed = <String>{};
  bool _disposed = false;

  Uint8List? read(String id) {
    final Uint8List? bytes = _entries.remove(id);
    if (bytes != null) _entries[id] = bytes;
    return bytes;
  }

  ValueListenable<Uint8List?> listenableFor(String id) {
    final _ByteSlot notifier = _notifiers.putIfAbsent(
      id,
      () => _ByteSlot(read(id)),
    );
    final Uint8List? cached = read(id);
    if (cached != null && notifier.value == null) notifier.value = cached;
    return notifier;
  }

  void ensureLoaded(String id, {Iterable<String> Function()? pinnedIds}) {
    if (_disposed) return;
    if (_entries.containsKey(id)) {
      read(id);
      return;
    }
    if (_inFlight.contains(id) || (trackFailures && _failed.contains(id))) {
      return;
    }
    _inFlight.add(id);
    unawaited(
      loader(id).then((Uint8List? bytes) {
        _inFlight.remove(id);
        if (_disposed) return;
        if (bytes == null || bytes.isEmpty) {
          if (trackFailures) _failed.add(id);
          return;
        }
        _entries.remove(id);
        _entries[id] = bytes;
        if (_entries.length > maxEntries) {
          final Set<String> pinned = pinnedIds == null
              ? const <String>{}
              : pinnedIds().toSet();
          for (final String key in _entries.keys.toList()) {
            if (_entries.length <= maxEntries) break;
            if (pinned.contains(key) || key == id) continue;
            _entries.remove(key);
            final _ByteSlot? notifier = _notifiers[key];
            if (notifier != null) {
              notifier.value = null;
              if (notifier.isIdle) {
                _notifiers.remove(key);
                notifier.dispose();
              }
            }
          }
        }
        _notifiers[id]?.value = bytes;
      }, onError: (Object _, StackTrace _) {
        _inFlight.remove(id);
        if (trackFailures) _failed.add(id);
      }),
    );
  }

  void dispose() {
    _disposed = true;
    for (final ValueNotifier<Uint8List?> notifier in _notifiers.values) {
      notifier.dispose();
    }
    _notifiers.clear();
    _entries.clear();
  }
}

/// In-app Android gallery picker backed directly by [AppPlatform]'s MediaStore
/// bridge. Preserves full camera EXIF (bypassing OEM Photo Picker metadata
/// stripping), defaults to date-added descending order, uses a two-mode
/// Browse / Select workflow, and shares a bottom selected-thumbnail tray.
class AndroidGalleryPicker extends StatefulWidget {
  const AndroidGalleryPicker({
    super.key,
    required this.platform,
    required this.initialPermission,
    this.maxSelection = 50,
  });

  final AppPlatform platform;
  final GalleryPermissionState initialPermission;
  final int maxSelection;

  static String? _savedBucketId;
  static String? _savedBucketName;
  static bool _savedMotionOnly = false;
  static GallerySortBy _savedSortBy = GallerySortBy.dateAdded;

  @visibleForTesting
  static void resetSessionMemory() {
    _savedBucketId = null;
    _savedBucketName = null;
    _savedMotionOnly = false;
    _savedSortBy = GallerySortBy.dateAdded;
  }

  static Future<GalleryPickSelection?> pickSelection(
    BuildContext context, {
    required AppPlatform platform,
    int maxSelection = 50,
  }) async {
    final GalleryPermissionState perm =
        await platform.requestGalleryPermission();
    if (perm == GalleryPermissionState.denied) return null;
    if (!context.mounted) {
      return const GalleryPickSelection(assets: <GalleryAsset>[]);
    }
    final GalleryPickSelection? result = await Navigator.of(context)
        .push<GalleryPickSelection>(
          MaterialPageRoute<GalleryPickSelection>(
            fullscreenDialog: true,
            builder: (_) => AndroidGalleryPicker(
              platform: platform,
              initialPermission: perm,
              maxSelection: maxSelection,
            ),
          ),
        );
    return result ?? const GalleryPickSelection(assets: <GalleryAsset>[]);
  }

  @override
  State<AndroidGalleryPicker> createState() => _AndroidGalleryPickerState();
}

class _AndroidGalleryPickerState extends State<AndroidGalleryPicker> {
  static const int _pageSize = 90;
  static const double _gridGap = GlSpace.xxs;
  static const Duration _snackDuration = Duration(milliseconds: 1800);

  final ScrollController _scrollController = ScrollController();
  late final _ByteLruCache _thumbs;

  late GalleryPermissionState _permission;
  List<GalleryAlbum> _albums = const <GalleryAlbum>[];
  String? _selectedBucketId;
  String? _selectedBucketName;
  bool _motionOnly = false;
  GallerySortBy _sortBy = GallerySortBy.dateAdded;
  bool _selectionMode = false;
  bool _filterMenuOpen = false;

  final List<GalleryAsset> _assets = <GalleryAsset>[];
  final List<GalleryAsset> _selected = <GalleryAsset>[];
  final ValueNotifier<int> _selectionVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> _assetsVersion = ValueNotifier<int>(0);

  bool _loadingInitial = true;
  bool _loadError = false;
  int? _loadingMoreGen;
  bool _hasMore = true;
  int _loadGeneration = 0;

  final GlobalKey _gridKey = GlobalKey();
  int? _dragAnchorIndex;
  int? _dragLastHoverIndex;
  bool? _dragSelectTarget;
  List<GalleryAsset> _dragPreSnapshot = const <GalleryAsset>[];
  bool _dragLimitNotified = false;
  Timer? _autoScrollTimer;
  double _autoScrollVelocity = 0;
  Offset? _lastDragGlobalPos;
  int _lastGridCols = 3;
  double _lastGridWidth = 0;
  double _lastGridHeight = 0;

  @override
  void initState() {
    super.initState();
    _thumbs = _ByteLruCache(
      maxEntries: 200,
      loader: widget.platform.loadGalleryThumbnail,
      trackFailures: true,
    );
    _permission = widget.initialPermission;
    _selectedBucketId = AndroidGalleryPicker._savedBucketId;
    _selectedBucketName = AndroidGalleryPicker._savedBucketName;
    _motionOnly = AndroidGalleryPicker._savedMotionOnly;
    _sortBy = AndroidGalleryPicker._savedSortBy;
    _scrollController.addListener(_onScroll);
    unawaited(_loadAlbumsAndReset());
  }

  @override
  void dispose() {
    _stopAutoScroll();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _selectionVersion.dispose();
    _assetsVersion.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  void _ensureThumbnail(String assetId) => _thumbs.ensureLoaded(
    assetId,
    pinnedIds: () => _selected.map((GalleryAsset a) => a.id),
  );

  void _saveSessionMemory() {
    AndroidGalleryPicker._savedBucketId = _selectedBucketId;
    AndroidGalleryPicker._savedBucketName = _selectedBucketName;
    AndroidGalleryPicker._savedMotionOnly = _motionOnly;
    AndroidGalleryPicker._savedSortBy = _sortBy;
  }

  void _onScroll() {
    if (!_hasMore || _loadingMoreGen == _loadGeneration || _loadingInitial) {
      return;
    }
    if (!_scrollController.hasClients) return;
    final ScrollPosition pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 640) {
      unawaited(_loadNextPage());
    }
  }

  Future<void> _loadAlbumsAndReset() async {
    final int gen = ++_loadGeneration;
    setState(() {
      _loadingInitial = true;
      _loadError = false;
      _assets.clear();
      _hasMore = true;
    });
    try {
      final List<GalleryAlbum> albums = await widget.platform
          .listGalleryAlbums();
      if (!mounted || gen != _loadGeneration) return;
      if (_selectedBucketId != null &&
          !albums.any((GalleryAlbum a) => a.id == _selectedBucketId)) {
        _selectedBucketId = null;
        _selectedBucketName = null;
        _saveSessionMemory();
      }
      setState(() => _albums = albums);
      await _loadNextPage(generation: gen);
    } catch (_) {
      if (mounted && gen == _loadGeneration) {
        setState(() {
          _loadingInitial = false;
          _loadError = _assets.isEmpty;
          _hasMore = false;
        });
      }
    }
  }

  Future<void> _reloadAssets() async {
    _saveSessionMemory();
    final int gen = ++_loadGeneration;
    setState(() {
      _loadingInitial = true;
      _loadError = false;
      _assets.clear();
      _hasMore = true;
    });
    _assetsVersion.value += 1;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _loadNextPage(generation: gen);
  }

  Future<void> _selectAlbum(GalleryAlbum? album) async {
    if (album?.id == _selectedBucketId) return;
    _selectedBucketId = album?.id;
    _selectedBucketName = album?.name;
    await _reloadAssets();
  }

  Future<void> _loadNextPage({int? generation}) async {
    final int gen = generation ?? _loadGeneration;
    if (_loadingMoreGen == gen || !_hasMore) return;
    _loadingMoreGen = gen;
    try {
      final List<GalleryAsset> page = await widget.platform.listGalleryAssets(
        bucketId: _selectedBucketId,
        motionOnly: _motionOnly,
        sortBy: _sortBy,
        offset: _assets.length,
        limit: _pageSize,
      );
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _assets.addAll(page);
        _hasMore = page.length >= _pageSize;
        _loadingInitial = false;
        _loadError = false;
      });
      _assetsVersion.value += 1;
    } catch (_) {
      if (mounted && gen == _loadGeneration) {
        final bool hadAssets = _assets.isNotEmpty;
        setState(() {
          _loadingInitial = false;
          _loadError = !hadAssets;
          if (!hadAssets) _hasMore = false;
        });
        if (hadAssets) {
          final AppLocalizations l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.galleryPickerLoadFailed),
                action: SnackBarAction(
                  label: l10n.retry,
                  onPressed: () => unawaited(_loadNextPage()),
                ),
              ),
            );
        }
      }
    } finally {
      if (_loadingMoreGen == gen) _loadingMoreGen = null;
    }
  }

  int _selectionIndexOf(String assetId) =>
      _selected.indexWhere((GalleryAsset a) => a.id == assetId);

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(duration: _snackDuration, content: Text(text)));
  }

  void _showLimitSnack() => _showSnack(
    AppLocalizations.of(context).galleryPickerLimitReached(widget.maxSelection),
  );

  bool _setSelected(GalleryAsset asset, bool wantSelected) {
    final int idx = _selectionIndexOf(asset.id);
    if (wantSelected) {
      if (idx >= 0) return true;
      if (_selected.length >= widget.maxSelection) {
        _showLimitSnack();
        return false;
      }
      setState(() => _selected.add(asset));
    } else {
      if (idx < 0) return true;
      setState(() => _selected.removeAt(idx));
    }
    _selectionVersion.value += 1;
    return true;
  }

  void _toggleSelect(GalleryAsset asset) =>
      _setSelected(asset, _selectionIndexOf(asset.id) < 0);

  Future<void> _requestMoreAccess() async {
    final GalleryPermissionState next = await widget.platform
        .requestGalleryPermission(forcePrompt: true);
    if (!mounted) return;
    setState(() => _permission = next);
    await _loadAlbumsAndReset();
  }

  void _enterSelectionMode() {
    if (_selectionMode) return;
    setState(() => _selectionMode = true);
  }

  void _exitSelectionMode() {
    if (!_selectionMode) return;
    _handleRangeDragEnd();
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _selectionVersion.value += 1;
  }

  void _confirmImportAssets(List<GalleryAsset> toImport) {
    if (toImport.isEmpty) return;
    Navigator.of(context).pop<GalleryPickSelection>(
      GalleryPickSelection(
        assets: List<GalleryAsset>.unmodifiable(toImport),
        previewThumb: _thumbs.read(toImport.first.id),
      ),
    );
  }

  Offset? _gridLocalOffset(Offset globalPosition) {
    final RenderObject? ro = _gridKey.currentContext?.findRenderObject();
    return ro is RenderBox ? ro.globalToLocal(globalPosition) : null;
  }

  int _assetIndexAtGlobalOffset(Offset globalPosition) {
    if (_lastGridWidth <= 0 || _assets.isEmpty) return -1;
    final Offset? local = _gridLocalOffset(globalPosition);
    if (local == null) return -1;
    final int cols = _lastGridCols;
    final double innerWidth = _lastGridWidth - (_gridGap * 2);
    final double cellExtent = (innerWidth - _gridGap * (cols - 1)) / cols;
    if (innerWidth <= 0 || cellExtent <= 0) return -1;
    final double x = (local.dx - _gridGap).clamp(0.0, innerWidth - 1.0);
    final double y =
        local.dy +
        (_scrollController.hasClients ? _scrollController.offset : 0.0) -
        _gridGap;
    if (y < 0) return 0;
    final int col = (x / (cellExtent + _gridGap)).floor().clamp(0, cols - 1);
    final int row = (y / (cellExtent + _gridGap)).floor();
    return (row * cols + col).clamp(0, _assets.length - 1);
  }

  void _applyRangeSelection(int hoverIndex) {
    final int? anchor = _dragAnchorIndex;
    final bool? target = _dragSelectTarget;
    if (anchor == null || target == null) return;
    final List<GalleryAsset> next = List<GalleryAsset>.from(_dragPreSnapshot);

    if (target) {
      final Set<String> existingIds = next.map((GalleryAsset a) => a.id).toSet();
      final bool forward = hoverIndex >= anchor;
      final int step = forward ? 1 : -1;
      bool hitLimit = false;
      for (
        int i = anchor;
        forward ? i <= hoverIndex : i >= hoverIndex;
        i += step
      ) {
        if (i < 0 || i >= _assets.length) continue;
        final GalleryAsset item = _assets[i];
        if (existingIds.contains(item.id)) continue;
        if (next.length >= widget.maxSelection) {
          hitLimit = true;
          break;
        }
        next.add(item);
        existingIds.add(item.id);
      }
      if (hitLimit && !_dragLimitNotified) {
        _dragLimitNotified = true;
        _showLimitSnack();
      }
    } else {
      final int lo = math.min(anchor, hoverIndex);
      final int hi = math.max(anchor, hoverIndex);
      final Set<String> removeIds = <String>{
        for (int i = lo; i <= hi; i++)
          if (i >= 0 && i < _assets.length) _assets[i].id,
      };
      next.removeWhere((GalleryAsset a) => removeIds.contains(a.id));
    }

    setState(() {
      _selected
        ..clear()
        ..addAll(next);
    });
    _selectionVersion.value += 1;
  }

  void _startAutoScrollIfNeeded(Offset globalPosition) {
    _lastDragGlobalPos = globalPosition;
    final Offset? local = _gridLocalOffset(globalPosition);
    if (local == null || _lastGridHeight <= 0) {
      _stopAutoScroll();
      return;
    }
    const double edgeZone = 72.0;
    const double maxStep = 14.0;
    double velocity = 0;
    if (local.dy < edgeZone) {
      velocity = -maxStep * ((edgeZone - local.dy) / edgeZone).clamp(0.0, 1.0);
    } else if (local.dy > _lastGridHeight - edgeZone) {
      velocity =
          maxStep *
          ((local.dy - (_lastGridHeight - edgeZone)) / edgeZone).clamp(
            0.0,
            1.0,
          );
    }
    _autoScrollVelocity = velocity;
    if (velocity == 0) {
      _stopAutoScroll();
      return;
    }
    _autoScrollTimer ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted ||
          _dragAnchorIndex == null ||
          !_scrollController.hasClients ||
          _autoScrollVelocity == 0) {
        _stopAutoScroll();
        return;
      }
      final ScrollPosition pos = _scrollController.position;
      final double nextOffset = (pos.pixels + _autoScrollVelocity).clamp(
        pos.minScrollExtent,
        pos.maxScrollExtent,
      );
      if ((nextOffset - pos.pixels).abs() < 0.5) return;
      _scrollController.jumpTo(nextOffset);
      final Offset? dragPos = _lastDragGlobalPos;
      if (dragPos != null) {
        final int idx = _assetIndexAtGlobalOffset(dragPos);
        if (idx >= 0 && idx != _dragLastHoverIndex) {
          _dragLastHoverIndex = idx;
          _applyRangeSelection(idx);
        }
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollVelocity = 0;
    _lastDragGlobalPos = null;
  }

  void _handleRangeDragStart(int startIndex) {
    if (startIndex < 0 || startIndex >= _assets.length) return;
    _dragAnchorIndex = startIndex;
    _dragLastHoverIndex = startIndex;
    _dragPreSnapshot = List<GalleryAsset>.from(_selected);
    _dragLimitNotified = false;
    setState(
      () => _dragSelectTarget = _selectionIndexOf(_assets[startIndex].id) < 0,
    );
    _applyRangeSelection(startIndex);
    unawaited(HapticFeedback.selectionClick());
  }

  void _handleRangeDragUpdate(Offset globalPosition) {
    if (_dragAnchorIndex == null || _dragSelectTarget == null) return;
    _startAutoScrollIfNeeded(globalPosition);
    final int idx = _assetIndexAtGlobalOffset(globalPosition);
    if (idx < 0 || idx == _dragLastHoverIndex) return;
    _dragLastHoverIndex = idx;
    _applyRangeSelection(idx);
    unawaited(HapticFeedback.selectionClick());
  }

  void _handleRangeDragEnd() {
    _stopAutoScroll();
    if (_dragSelectTarget == null && _dragAnchorIndex == null) return;
    setState(() => _dragSelectTarget = null);
    _dragAnchorIndex = null;
    _dragLastHoverIndex = null;
    _dragPreSnapshot = const <GalleryAsset>[];
    _dragLimitNotified = false;
  }

  Future<void> _openPreview(int initialIndex) async {
    if (initialIndex < 0 || initialIndex >= _assets.length) return;
    final List<GalleryAsset>? toImport = await Navigator.of(context)
        .push<List<GalleryAsset>>(
          MaterialPageRoute<List<GalleryAsset>>(
            builder: (_) => _GalleryFullscreenPreview(
              platform: widget.platform,
              assets: _assets,
              selected: _selected,
              thumbListenableFor: _thumbs.listenableFor,
              selectionVersion: _selectionVersion,
              assetsVersion: _assetsVersion,
              initialIndex: initialIndex,
              initialSelectionMode: _selectionMode,
              onEnterSelectionMode: () {
                if (!_selectionMode && mounted) {
                  setState(() => _selectionMode = true);
                }
              },
              onToggleSelect: _toggleSelect,
              onEnsureThumbnail: _ensureThumbnail,
              onLoadMore: () => unawaited(_loadNextPage()),
            ),
          ),
        );
    if (toImport != null && toImport.isNotEmpty && mounted) {
      _confirmImportAssets(toImport);
    }
  }

  Future<void> _showAlbumPicker() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final int totalCount = _albums.fold<int>(
      0,
      (int sum, GalleryAlbum a) => sum + a.count,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(GlRadius.xl)),
      ),
      builder: (BuildContext sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.62,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GlSheetHeader(
                title: l10n.galleryPickerSelectAlbum,
                showBottomBorder: true,
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    _GalleryOptionRow.album(
                      name: l10n.galleryPickerAllPhotos,
                      count: totalCount,
                      selected: _selectedBucketId == null,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_selectAlbum(null));
                      },
                    ),
                    for (final GalleryAlbum album in _albums)
                      _GalleryOptionRow.album(
                        name: album.name,
                        count: album.count,
                        selected: _selectedBucketId == album.id,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(_selectAlbum(album));
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasActiveFilter =>
      _motionOnly || _sortBy != GallerySortBy.dateAdded;

  Future<void> _showFilterMenu() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    final Size viewport = MediaQuery.sizeOf(context);
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    final double topOffset = pad.top + GlSize.topBar;
    final double endOffset = (isRtl ? pad.left : pad.right) + GlSpace.sm;
    final double maxMenuWidth = math.max(
      212.0,
      math.min(280.0, viewport.width - pad.horizontal - GlSpace.lg),
    );
    final double maxMenuHeight = math.max(
      140.0,
      viewport.height - topOffset - pad.bottom - GlSpace.md,
    );
    setState(() => _filterMenuOpen = true);
    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: l10n.cancel,
        barrierColor: p.scrim.withValues(alpha: 0.16),
        transitionDuration: context.glDuration(GlDuration.fast),
        pageBuilder: (BuildContext dialogContext, _, _) {
          void setSort(GallerySortBy next) {
            Navigator.of(dialogContext).pop();
            if (_sortBy == next) return;
            _sortBy = next;
            unawaited(_reloadAssets());
          }

          Widget sectionHeader(String text, {double top = GlSpace.xxs}) =>
              Padding(
                padding: EdgeInsets.fromLTRB(
                  GlSpace.sm,
                  top,
                  GlSpace.sm,
                  GlSpace.xxs,
                ),
                child: Text(
                  text,
                  style: GlType.micro.copyWith(
                    color: p.ink3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );

          Widget divider() => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.xs,
              vertical: GlSpace.xxs,
            ),
            child: Divider(height: 1, thickness: 1, color: p.lineSoft),
          );

          return Stack(
            children: <Widget>[
              PositionedDirectional(
                top: topOffset,
                end: endOffset,
                child: Material(
                  color: p.raised,
                  elevation: p.isLight ? 8 : 3,
                  shadowColor: p.shadow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GlRadius.lg),
                    side: BorderSide(color: p.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: 212,
                      maxWidth: maxMenuWidth,
                      maxHeight: maxMenuHeight,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(GlSpace.xs),
                      child: IntrinsicWidth(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            sectionHeader(
                              l10n.galleryPickerSortSection,
                              top: GlSpace.xs,
                            ),
                            _GalleryOptionRow.menu(
                              icon: Icons.schedule_outlined,
                              label: l10n.galleryPickerSortAdded,
                              selected: _sortBy == GallerySortBy.dateAdded,
                              onTap: () => setSort(GallerySortBy.dateAdded),
                            ),
                            _GalleryOptionRow.menu(
                              icon: Icons.calendar_today_outlined,
                              label: l10n.galleryPickerSortTaken,
                              selected: _sortBy == GallerySortBy.dateTaken,
                              onTap: () => setSort(GallerySortBy.dateTaken),
                            ),
                            divider(),
                            sectionHeader(l10n.galleryPickerFilter),
                            _GalleryOptionRow.menu(
                              icon: Icons.motion_photos_on_outlined,
                              label: l10n.galleryPickerMotionOnly,
                              selected: _motionOnly,
                              checkbox: true,
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                _motionOnly = !_motionOnly;
                                unawaited(_reloadAssets());
                              },
                            ),
                            if (_permission ==
                                GalleryPermissionState.limited) ...<Widget>[
                              divider(),
                              _GalleryOptionRow.menu(
                                icon: Icons.lock_outline,
                                label: l10n.galleryPickerAddMore,
                                selected: false,
                                trailingChevron: true,
                                onTap: () {
                                  Navigator.of(dialogContext).pop();
                                  unawaited(_requestMoreAccess());
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        transitionBuilder: (_, Animation<double> anim, _, Widget child) =>
            FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: GlCurve.standard),
              child: child,
            ),
      );
    } finally {
      if (mounted) setState(() => _filterMenuOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String albumTitle =
        _selectedBucketName ?? l10n.galleryPickerAllPhotos;

    return PopScope(
      canPop: !_selectionMode,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && _selectionMode) _exitSelectionMode();
      },
      child: Scaffold(
        backgroundColor: p.surface,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: GlSpace.xs,
                  vertical: GlSpace.xxs,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(bottom: BorderSide(color: p.lineSoft)),
                ),
                child: Row(
                  children: <Widget>[
                    if (_selectionMode) ...<Widget>[
                      GlButton(
                        label: l10n.cancel,
                        variant: GlButtonVariant.ghost,
                        onPressed: _exitSelectionMode,
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            l10n.galleryPickerSelectedCount(_selected.length),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlType.heading.copyWith(
                              color: p.ink,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const <FontFeature>[GlType.tabular],
                            ),
                          ),
                        ),
                      ),
                    ] else ...<Widget>[
                      GlIconButton(
                        icon: Icons.close,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonLabel,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: '$albumTitle ${l10n.galleryPickerSelectAlbum}',
                          onTap: _albums.isEmpty ? null : _showAlbumPicker,
                          excludeSemantics: true,
                          child: Material(
                            type: MaterialType.transparency,
                            borderRadius: BorderRadius.circular(GlRadius.sm),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _albums.isEmpty
                                  ? null
                                  : () => unawaited(_showAlbumPicker()),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: context.density.tapTarget,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: GlSpace.xs,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          albumTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GlType.heading.copyWith(
                                            color: p.ink,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: GlSpace.xxs),
                                      Icon(
                                        Icons.keyboard_arrow_down,
                                        size: GlIconSize.lg,
                                        color: p.ink3,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_assets.isNotEmpty) ...<Widget>[
                        GlCompactPill(
                          label: l10n.galleryPickerSelectMode,
                          onTap: _enterSelectionMode,
                        ),
                        const SizedBox(width: GlSpace.xxs),
                      ],
                    ],
                    _FilterIconButton(
                      tooltip: l10n.galleryPickerFilter,
                      open: _filterMenuOpen,
                      hasActiveFilter: _hasActiveFilter,
                      onPressed: _showFilterMenu,
                    ),
                  ],
                ),
              ),
              if (_permission == GalleryPermissionState.limited)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: GlSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    border: Border(bottom: BorderSide(color: p.lineSoft)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline,
                        size: GlIconSize.md,
                        color: p.accentText,
                      ),
                      const SizedBox(width: GlSpace.sm),
                      Expanded(
                        child: Text(
                          l10n.galleryPickerLimitedNotice,
                          style: GlType.caption.copyWith(color: p.accentText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: GlSpace.sm),
                      GlCompactPill(
                        label: l10n.galleryPickerAddMore,
                        onTap: () => unawaited(_requestMoreAccess()),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _loadingInitial
                    ? Center(
                        child: SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.accent,
                          ),
                        ),
                      )
                    : _assets.isEmpty
                    ? Center(
                        child: _loadError
                            ? GlEmptyState(
                                icon: Icons.error_outline,
                                title: l10n.galleryPickerLoadFailed,
                                message: l10n.galleryPickerLoadFailedHint,
                                action: GlButton(
                                  label: l10n.retry,
                                  icon: Icons.refresh,
                                  variant: GlButtonVariant.primary,
                                  onPressed: () =>
                                      unawaited(_loadAlbumsAndReset()),
                                ),
                              )
                            : GlEmptyState(
                                icon: _motionOnly
                                    ? Icons.motion_photos_off_outlined
                                    : Icons.photo_library_outlined,
                                title: _motionOnly
                                    ? l10n.galleryPickerEmptyMotion
                                    : l10n.galleryPickerEmpty,
                                message: '',
                              ),
                      )
                    : LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final int cols =
                              constraints.maxWidth >= GlBreakpoint.contactGrid5
                              ? 5
                              : constraints.maxWidth >=
                                    GlBreakpoint.contactGrid4
                              ? 4
                              : 3;
                          _lastGridCols = cols;
                          _lastGridWidth = constraints.maxWidth;
                          _lastGridHeight = constraints.maxHeight;
                          return GestureDetector(
                            onHorizontalDragStart: _selectionMode
                                ? (DragStartDetails d) {
                                    final int idx = _assetIndexAtGlobalOffset(
                                      d.globalPosition,
                                    );
                                    if (idx >= 0) _handleRangeDragStart(idx);
                                  }
                                : null,
                            onHorizontalDragUpdate: _selectionMode
                                ? (DragUpdateDetails d) =>
                                      _handleRangeDragUpdate(d.globalPosition)
                                : null,
                            onHorizontalDragEnd: _selectionMode
                                ? (_) => _handleRangeDragEnd()
                                : null,
                            onHorizontalDragCancel: _selectionMode
                                ? _handleRangeDragEnd
                                : null,
                            onLongPressStart: (LongPressStartDetails d) {
                              final int idx = _assetIndexAtGlobalOffset(
                                d.globalPosition,
                              );
                              if (idx < 0) return;
                              if (!_selectionMode) {
                                setState(() => _selectionMode = true);
                              }
                              _handleRangeDragStart(idx);
                            },
                            onLongPressMoveUpdate:
                                (LongPressMoveUpdateDetails d) =>
                                    _handleRangeDragUpdate(d.globalPosition),
                            onLongPressEnd: (_) => _handleRangeDragEnd(),
                            onLongPressCancel: _handleRangeDragEnd,
                            child: GridView.builder(
                              key: _gridKey,
                              controller: _scrollController,
                              physics: _dragSelectTarget != null
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              padding: const EdgeInsets.all(_gridGap),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    crossAxisSpacing: _gridGap,
                                    mainAxisSpacing: _gridGap,
                                  ),
                              itemCount: _assets.length,
                              itemBuilder: (BuildContext context, int index) {
                                final GalleryAsset asset = _assets[index];
                                _ensureThumbnail(asset.id);
                                return _GalleryAssetTile(
                                  key: ValueKey<String>(asset.id),
                                  asset: asset,
                                  thumbListenable: _thumbs.listenableFor(
                                    asset.id,
                                  ),
                                  selectionIndex: _selectionIndexOf(asset.id),
                                  selectionMode: _selectionMode,
                                  motionBadgeLabel: l10n.motionLiveBadge,
                                  selectLabel: l10n.galleryPickerSelectPhoto,
                                  previewLabel: l10n.galleryPickerPreviewPhoto,
                                  onTap: _selectionMode
                                      ? () => _toggleSelect(asset)
                                      : () => unawaited(_openPreview(index)),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
              if (_selectionMode)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: GlSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border(top: BorderSide(color: p.lineSoft)),
                  ),
                  child: _SelectionActionRow(
                    selected: _selected,
                    thumbListenableFor: _thumbs.listenableFor,
                    onEnsureThumbnail: _ensureThumbnail,
                    emptyText: l10n.galleryPickerSelectHint,
                    trayActionHint: l10n.galleryPickerRemoveFromSelection,
                    importLabel: l10n.galleryPickerImportCount(_selected.length),
                    onTapTrayItem: (GalleryAsset a) => _setSelected(a, false),
                    onImport: _selected.isEmpty
                        ? null
                        : () => _confirmImportAssets(_selected),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared memory-thumbnail view used by grid tiles and the bottom tray.
class _ThumbMemoryImage extends StatelessWidget {
  const _ThumbMemoryImage({
    required this.listenable,
    this.placeholder,
  });

  final ValueListenable<Uint8List?> listenable;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Uint8List?>(
      valueListenable: listenable,
      builder: (_, Uint8List? bytes, _) {
        if (bytes == null) return placeholder ?? const SizedBox.shrink();
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
        );
      },
    );
  }
}

/// Shared numbered accent pill badge for grid tiles, bottom tray items, and
/// fullscreen preview selection toggle.
class _SelectionOrderBadge extends StatelessWidget {
  const _SelectionOrderBadge({
    required this.number,
    required this.palette,
    this.size = 24,
    this.horizontalPadding = GlSpace.xs,
    this.maxScale = 1.25,
    this.shadow = false,
  });

  final int number;
  final GlPalette palette;
  final double size;
  final double horizontalPadding;
  final double maxScale;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxScale,
      child: Container(
        constraints: BoxConstraints(minWidth: size, minHeight: size),
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.accent,
          borderRadius: BorderRadius.circular(GlRadius.pill),
          boxShadow: shadow
              ? <BoxShadow>[
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          '$number',
          style: GlType.micro.copyWith(
            color: palette.onAccent,
            fontWeight: FontWeight.w600,
            fontFeatures: const <FontFeature>[GlType.tabular],
          ),
        ),
      ),
    );
  }
}

class _SelectionActionRow extends StatelessWidget {
  const _SelectionActionRow({
    required this.selected,
    required this.thumbListenableFor,
    required this.onEnsureThumbnail,
    required this.emptyText,
    required this.trayActionHint,
    required this.importLabel,
    required this.onTapTrayItem,
    required this.onImport,
    this.activeAssetId,
    this.dark = false,
  });

  final List<GalleryAsset> selected;
  final ValueListenable<Uint8List?> Function(String assetId) thumbListenableFor;
  final ValueChanged<String> onEnsureThumbnail;
  final String emptyText;
  final String trayActionHint;
  final String importLabel;
  final ValueChanged<GalleryAsset> onTapTrayItem;
  final VoidCallback? onImport;
  final String? activeAssetId;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = dark ? GlPalette.dark : context.gl;
    return Row(
      children: <Widget>[
        Expanded(
          child: selected.isEmpty
              ? Text(
                  emptyText,
                  style: GlType.caption.copyWith(
                    color: p.ink3,
                    fontFeatures: const <FontFeature>[GlType.tabular],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : _SelectedThumbnailTray(
                  selected: selected,
                  thumbListenableFor: thumbListenableFor,
                  onEnsureThumbnail: onEnsureThumbnail,
                  actionHint: trayActionHint,
                  activeAssetId: activeAssetId,
                  dark: dark,
                  onTapItem: onTapTrayItem,
                ),
        ),
        const SizedBox(width: GlSpace.md),
        GlButton(
          label: importLabel,
          variant: GlButtonVariant.primary,
          onPressed: onImport,
        ),
      ],
    );
  }
}

class _GalleryAssetTile extends StatelessWidget {
  const _GalleryAssetTile({
    super.key,
    required this.asset,
    required this.thumbListenable,
    required this.selectionIndex,
    required this.selectionMode,
    required this.motionBadgeLabel,
    required this.selectLabel,
    required this.previewLabel,
    required this.onTap,
  });

  final GalleryAsset asset;
  final ValueListenable<Uint8List?> thumbListenable;
  final int selectionIndex;
  final bool selectionMode;
  final String motionBadgeLabel;
  final String selectLabel;
  final String previewLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool selected = selectionIndex >= 0;
    final StringBuffer label = StringBuffer(
      selectionMode
          ? '$selectLabel ${asset.name}${selected ? ' #${selectionIndex + 1}' : ''}'
          : '${asset.name} $previewLabel',
    );
    if (asset.isMotionPhoto) label.write(' $motionBadgeLabel');

    return Semantics(
      button: true,
      selected: selectionMode ? selected : null,
      label: label.toString(),
      onTap: onTap,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlRadius.xs),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: p.sunken),
            _ThumbMemoryImage(listenable: thumbListenable),
            if (selected) ColoredBox(color: p.accent.withValues(alpha: 0.14)),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  splashColor: p.accent.withValues(alpha: 0.16),
                  highlightColor: p.accent.withValues(alpha: 0.08),
                ),
              ),
            ),
            if (selected)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: p.accent, width: 2),
                  ),
                ),
              ),
            if (asset.isMotionPhoto)
              Positioned(
                left: GlSpace.xs,
                bottom: GlSpace.xs,
                child: IgnorePointer(
                  child: GlMotionBadge(semanticLabel: motionBadgeLabel),
                ),
              ),
            if (selected)
              Positioned(
                top: GlSpace.xs,
                right: GlSpace.xs,
                child: IgnorePointer(
                  child: _SelectionOrderBadge(
                    number: selectionIndex + 1,
                    palette: p,
                    shadow: true,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectedThumbnailTray extends StatelessWidget {
  const _SelectedThumbnailTray({
    required this.selected,
    required this.thumbListenableFor,
    required this.onEnsureThumbnail,
    required this.actionHint,
    required this.onTapItem,
    this.activeAssetId,
    this.dark = false,
  });

  final List<GalleryAsset> selected;
  final ValueListenable<Uint8List?> Function(String assetId) thumbListenableFor;
  final ValueChanged<String> onEnsureThumbnail;
  final String actionHint;
  final ValueChanged<GalleryAsset> onTapItem;
  final String? activeAssetId;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = dark ? GlPalette.dark : context.gl;
    final double tapTarget = context.density.tapTarget;
    return SizedBox(
      height: tapTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: selected.length,
        separatorBuilder: (_, _) => const SizedBox(width: GlSpace.sm),
        itemBuilder: (BuildContext context, int index) {
          final GalleryAsset asset = selected[index];
          onEnsureThumbnail(asset.id);
          final bool isActive = activeAssetId == asset.id;
          return Semantics(
            button: true,
            label: '${index + 1} ${asset.name} $actionHint',
            onTap: () => onTapItem(asset),
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(GlRadius.sm),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTapItem(asset),
                child: SizedBox.square(
                  dimension: tapTarget,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 40,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(GlRadius.sm),
                                border: Border.all(
                                  color: isActive
                                      ? p.accent
                                      : p.line.withValues(alpha: 0.7),
                                  width: isActive ? 2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  isActive ? GlRadius.sm - 2 : GlRadius.sm - 1,
                                ),
                                child: _ThumbMemoryImage(
                                  listenable: thumbListenableFor(asset.id),
                                  placeholder: ColoredBox(color: p.sunken),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -2,
                            right: -2,
                            child: _SelectionOrderBadge(
                              number: index + 1,
                              palette: p,
                              size: 16,
                              horizontalPadding: GlSpace.xxs,
                              maxScale: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Fadeable top/bottom chrome overlay bar shared inside fullscreen preview.
class _FadeChromeBar extends StatelessWidget {
  const _FadeChromeBar({
    required this.visible,
    required this.duration,
    required this.top,
    required this.decoration,
    required this.padding,
    required this.child,
  });

  final bool visible;
  final Duration duration;
  final bool top;
  final Decoration decoration;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: 0,
      right: 0,
      child: ExcludeSemantics(
        excluding: !visible,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            duration: duration,
            curve: GlCurve.standard,
            opacity: visible ? 1.0 : 0.0,
            child: Container(
              decoration: decoration,
              child: SafeArea(
                top: top,
                bottom: !top,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryFullscreenPreview extends StatefulWidget {
  const _GalleryFullscreenPreview({
    required this.platform,
    required this.assets,
    required this.selected,
    required this.thumbListenableFor,
    required this.selectionVersion,
    required this.assetsVersion,
    required this.initialIndex,
    required this.initialSelectionMode,
    required this.onEnterSelectionMode,
    required this.onToggleSelect,
    required this.onEnsureThumbnail,
    required this.onLoadMore,
  });

  final AppPlatform platform;
  final List<GalleryAsset> assets;
  final List<GalleryAsset> selected;
  final ValueListenable<Uint8List?> Function(String assetId) thumbListenableFor;
  final ValueNotifier<int> selectionVersion;
  final ValueNotifier<int> assetsVersion;
  final int initialIndex;
  final bool initialSelectionMode;
  final VoidCallback onEnterSelectionMode;
  final ValueChanged<GalleryAsset> onToggleSelect;
  final ValueChanged<String> onEnsureThumbnail;
  final VoidCallback onLoadMore;

  @override
  State<_GalleryFullscreenPreview> createState() =>
      _GalleryFullscreenPreviewState();
}

class _GalleryFullscreenPreviewState extends State<_GalleryFullscreenPreview> {
  static final Color _viewerBg = GlPalette.dark.stage;

  late final PageController _pageController;
  late final _ByteLruCache _previews;

  late int _currentIndex;
  late bool _selectionMode;
  bool _chromeVisible = true;
  bool _isZoomed = false;
  ThemeData? _darkTheme;
  bool? _darkThemeTouch;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool touch = context.density.touch;
    if (_darkTheme == null || _darkThemeTouch != touch) {
      _darkThemeTouch = touch;
      _darkTheme = GlTheme.build(brightness: Brightness.dark, touch: touch);
    }
  }

  String? _playingAssetId;
  int? _playingTextureId;
  Size? _playingVideoSize;
  bool _startingMotion = false;
  int _motionSeq = 0;

  @override
  void initState() {
    super.initState();
    _previews = _ByteLruCache(
      maxEntries: 18,
      loader: widget.platform.loadGalleryPreview,
    );
    _currentIndex = widget.initialIndex;
    _selectionMode = widget.initialSelectionMode || widget.selected.isNotEmpty;
    _pageController = PageController(initialPage: widget.initialIndex);
    widget.platform.addMotionPreviewCompletedListener(
      _handleMotionPreviewCompleted,
    );
    _prefetchAround(_currentIndex);
  }

  @override
  void dispose() {
    widget.platform.removeMotionPreviewCompletedListener(
      _handleMotionPreviewCompleted,
    );
    if (_playingAssetId != null || _startingMotion) {
      unawaited(widget.platform.stopMotionPreview());
    }
    _previews.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _clearMotionState() {
    _playingAssetId = null;
    _playingTextureId = null;
    _playingVideoSize = null;
    _startingMotion = false;
  }

  void _handleMotionPreviewCompleted() {
    if (!mounted || (_playingAssetId == null && !_startingMotion)) return;
    setState(_clearMotionState);
  }

  Future<void> _stopMotionPlayback() async {
    _motionSeq += 1;
    final bool wasActive = _playingAssetId != null || _startingMotion;
    if (mounted) setState(_clearMotionState);
    if (wasActive) await widget.platform.stopMotionPreview();
  }

  Future<void> _startMotionPlayback(GalleryAsset asset) async {
    if (!asset.isMotionPhoto) return;
    final int seq = ++_motionSeq;
    setState(() {
      _clearMotionState();
      _playingAssetId = asset.id;
      _startingMotion = true;
    });
    final String? videoPath = await widget.platform.extractGalleryMotionVideo(
      asset.id,
    );
    if (!mounted || seq != _motionSeq) return;
    if (videoPath == null || videoPath.isEmpty) {
      setState(_clearMotionState);
      return;
    }
    final MotionPreviewSession session = await widget.platform
        .startMotionPreview(videoPaths: <String>[videoPath], muted: false);
    if (!mounted || seq != _motionSeq) {
      if (session.textureIds.isNotEmpty) {
        unawaited(widget.platform.stopMotionPreview());
      }
      return;
    }
    final int? texId = session.textureIds[videoPath];
    if (texId == null) {
      setState(_clearMotionState);
      return;
    }
    setState(() {
      _playingAssetId = asset.id;
      _playingTextureId = texId;
      _playingVideoSize = session.sizes[videoPath];
      _startingMotion = false;
    });
  }

  void _toggleMotionPlayback(GalleryAsset asset) {
    if (_playingAssetId == asset.id || _startingMotion) {
      unawaited(_stopMotionPlayback());
    } else {
      unawaited(HapticFeedback.selectionClick());
      unawaited(_startMotionPlayback(asset));
    }
  }

  void _prefetchAround(int index) {
    for (final int offset in const <int>[0, 1, -1]) {
      final int i = index + offset;
      if (i < 0 || i >= widget.assets.length) continue;
      final String id = widget.assets[i].id;
      widget.onEnsureThumbnail(id);
      _previews.ensureLoaded(id);
    }
    if (index >= widget.assets.length - 8) widget.onLoadMore();
  }

  int _selectionIndexOf(String assetId) =>
      widget.selected.indexWhere((GalleryAsset a) => a.id == assetId);

  void _jumpToAsset(GalleryAsset asset) {
    final int idx = widget.assets.indexWhere(
      (GalleryAsset a) => a.id == asset.id,
    );
    if (idx >= 0 && idx != _currentIndex) _pageController.jumpToPage(idx);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    const GlPalette dark = GlPalette.dark;
    final Duration anim = context.glDuration(GlDuration.fast);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Theme(
        data: _darkTheme!,
        child: Scaffold(
        backgroundColor: _viewerBg,
        body: ValueListenableBuilder<int>(
          valueListenable: widget.assetsVersion,
          builder: (BuildContext context, _, _) {
            final int total = widget.assets.length;
            final int safeIndex = total == 0 ? 0 : _currentIndex.clamp(0, total - 1);
            final GalleryAsset? current = total == 0 ? null : widget.assets[safeIndex];

            return Stack(
              children: <Widget>[
                Positioned.fill(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: _isZoomed
                        ? const NeverScrollableScrollPhysics()
                        : const PageScrollPhysics(),
                    itemCount: total,
                    onPageChanged: (int index) {
                      if (_playingAssetId != null || _startingMotion) {
                        unawaited(_stopMotionPlayback());
                      }
                      setState(() {
                        _currentIndex = index;
                        _isZoomed = false;
                      });
                      _prefetchAround(index);
                    },
                    itemBuilder: (_, int index) {
                      final GalleryAsset asset = widget.assets[index];
                      final bool playing =
                          _playingAssetId == asset.id && _playingTextureId != null;
                      return _ZoomablePreviewPage(
                        key: ValueKey<String>(asset.id),
                        semanticLabel: asset.name,
                        hiResListenable: _previews.listenableFor(asset.id),
                        thumbListenable: widget.thumbListenableFor(asset.id),
                        motionTextureId: playing ? _playingTextureId : null,
                        motionVideoSize: playing ? _playingVideoSize : null,
                        onSingleTap: () =>
                            setState(() => _chromeVisible = !_chromeVisible),
                        onLongPressStart: asset.isMotionPhoto
                            ? () {
                                unawaited(HapticFeedback.mediumImpact());
                                unawaited(_startMotionPlayback(asset));
                              }
                            : null,
                        onLongPressEnd: asset.isMotionPhoto
                            ? () => unawaited(_stopMotionPlayback())
                            : null,
                        onZoomChanged: (bool zoomed) {
                          if (zoomed != _isZoomed) {
                            setState(() => _isZoomed = zoomed);
                          }
                        },
                      );
                    },
                  ),
                ),
                _FadeChromeBar(
                  visible: _chromeVisible,
                  duration: anim,
                  top: true,
                  decoration: BoxDecoration(
                    color: _viewerBg.withValues(alpha: 0.84),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.sm,
                    vertical: GlSpace.xs,
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: widget.selectionVersion,
                    builder: (BuildContext context, _, _) {
                      final int selIdx = current == null
                          ? -1
                          : _selectionIndexOf(current.id);
                      final bool selected = selIdx >= 0;
                      return Row(
                        children: <Widget>[
                          GlIconButton(
                            icon: Icons.arrow_back,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            onPressed: () =>
                                Navigator.of(context).pop<List<GalleryAsset>>(),
                          ),
                          const SizedBox(width: GlSpace.xs),
                          Text(
                            total == 0 ? '' : '${safeIndex + 1} / $total',
                            style: GlType.body.copyWith(
                              color: dark.ink2,
                              fontFeatures: const <FontFeature>[GlType.tabular],
                            ),
                          ),
                          const Spacer(),
                          if (current != null &&
                              current.isMotionPhoto) ...<Widget>[
                            GlCompactPill(
                              label: _playingAssetId == current.id
                                  ? l10n.motionPreviewStop
                                  : l10n.motionLiveBadge,
                              icon: _playingAssetId == current.id
                                  ? Icons.stop_circle_outlined
                                  : Icons.motion_photos_on_outlined,
                              selected: _playingAssetId == current.id,
                              solidAccent: true,
                              outlined: _playingAssetId != current.id,
                              toggled: true,
                              onTap: () => _toggleMotionPlayback(current),
                            ),
                            const SizedBox(width: GlSpace.xs),
                          ],
                          if (current != null && _selectionMode)
                            Semantics(
                              button: true,
                              selected: selected,
                              label:
                                  '${l10n.galleryPickerSelectPhoto} ${current.name}${selected ? ' #${selIdx + 1}' : ''}',
                              onTap: () => widget.onToggleSelect(current),
                              excludeSemantics: true,
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => widget.onToggleSelect(current),
                                  child: SizedBox.square(
                                    dimension: context.density.tapTarget,
                                    child: Center(
                                      child: MediaQuery.withClampedTextScaling(
                                        maxScaleFactor: 1.25,
                                        child: AnimatedContainer(
                                          duration: anim,
                                          curve: GlCurve.standard,
                                          constraints: const BoxConstraints(
                                            minWidth: 28,
                                            minHeight: 28,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: GlSpace.xs,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? dark.accent
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              GlRadius.pill,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? dark.accent
                                                  : dark.ink.withValues(
                                                      alpha: 0.88,
                                                    ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: selected
                                              ? Text(
                                                  '${selIdx + 1}',
                                                  style: GlType.caption
                                                      .copyWith(
                                                        color: dark.onAccent,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontFeatures:
                                                            const <FontFeature>[
                                                              GlType.tabular,
                                                            ],
                                                      ),
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                _FadeChromeBar(
                  visible: _chromeVisible,
                  duration: anim,
                  top: false,
                  decoration: BoxDecoration(
                    color: _viewerBg.withValues(alpha: 0.90),
                    border: Border(
                      top: BorderSide(color: dark.ink.withValues(alpha: 0.08)),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: GlSpace.sm,
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: widget.selectionVersion,
                    builder: (BuildContext context, _, _) {
                      if (!_selectionMode) {
                        if (current == null) return const SizedBox.shrink();
                        final Widget addBtn = GlButton(
                          label: l10n.galleryPickerAddToSelection,
                          variant: GlButtonVariant.secondary,
                          onPressed: () {
                            widget.onEnterSelectionMode();
                            widget.onToggleSelect(current);
                            setState(() => _selectionMode = true);
                          },
                        );
                        final Widget importBtn = GlButton(
                          label: l10n.galleryPickerImportSingle,
                          variant: GlButtonVariant.primary,
                          onPressed: () => Navigator.of(context)
                              .pop<List<GalleryAsset>>(<GalleryAsset>[current]),
                        );
                        if (context.isLargeTextScale) {
                          return Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: GlSpace.sm,
                            runSpacing: GlSpace.sm,
                            children: <Widget>[addBtn, importBtn],
                          );
                        }
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(child: addBtn),
                            const SizedBox(width: GlSpace.sm),
                            Flexible(child: importBtn),
                          ],
                        );
                      }
                      return _SelectionActionRow(
                        selected: widget.selected,
                        thumbListenableFor: widget.thumbListenableFor,
                        onEnsureThumbnail: widget.onEnsureThumbnail,
                        emptyText: l10n.galleryPickerSelectedCount(0),
                        trayActionHint: l10n.galleryPickerPreviewPhoto,
                        importLabel: l10n.galleryPickerImportCount(
                          widget.selected.length,
                        ),
                        activeAssetId: current?.id,
                        dark: true,
                        onTapTrayItem: _jumpToAsset,
                        onImport: widget.selected.isEmpty
                            ? null
                            : () => Navigator.of(
                                context,
                              ).pop<List<GalleryAsset>>(
                                List<GalleryAsset>.unmodifiable(
                                  widget.selected,
                                ),
                              ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      ),
    );
  }
}

class _ZoomablePreviewPage extends StatefulWidget {
  const _ZoomablePreviewPage({
    super.key,
    required this.semanticLabel,
    required this.hiResListenable,
    required this.thumbListenable,
    this.motionTextureId,
    this.motionVideoSize,
    required this.onSingleTap,
    this.onLongPressStart,
    this.onLongPressEnd,
    required this.onZoomChanged,
  });

  final String semanticLabel;
  final ValueListenable<Uint8List?> hiResListenable;
  final ValueListenable<Uint8List?> thumbListenable;
  final int? motionTextureId;
  final Size? motionVideoSize;
  final VoidCallback onSingleTap;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePreviewPage> createState() => _ZoomablePreviewPageState();
}

class _ZoomablePreviewPageState extends State<_ZoomablePreviewPage> {
  final TransformationController _transform = TransformationController();
  Offset? _doubleTapLocalPos;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (_transform.value.getMaxScaleOnAxis() > 1.05) {
      _transform.value = Matrix4.identity();
      widget.onZoomChanged(false);
    } else {
      final Offset pos = _doubleTapLocalPos ?? Offset.zero;
      const double s = 2.5;
      _transform.value = Matrix4.identity()
        ..translateByDouble(-pos.dx * (s - 1), -pos.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
      widget.onZoomChanged(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? texId = widget.motionTextureId;
    final Size? vs = widget.motionVideoSize;
    final double? aspect =
        (vs != null && vs.width > 0 && vs.height > 0) ? vs.width / vs.height : null;

    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: widget.onSingleTap,
        onDoubleTapDown: (TapDownDetails d) => _doubleTapLocalPos = d.localPosition,
        onDoubleTap: _handleDoubleTap,
        onLongPressStart: widget.onLongPressStart == null
            ? null
            : (_) => widget.onLongPressStart!(),
        onLongPressEnd: widget.onLongPressEnd == null
            ? null
            : (_) => widget.onLongPressEnd!(),
        onLongPressCancel: widget.onLongPressEnd,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: 1.0,
          maxScale: 4.0,
          onInteractionEnd: (_) =>
              widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.05),
          child: Center(
            child: texId != null
                ? (aspect != null
                      ? AspectRatio(
                          aspectRatio: aspect,
                          child: Texture(textureId: texId),
                        )
                      : Texture(textureId: texId))
                : ValueListenableBuilder<Uint8List?>(
                    valueListenable: widget.hiResListenable,
                    builder: (_, Uint8List? hiRes, _) =>
                        ValueListenableBuilder<Uint8List?>(
                          valueListenable: widget.thumbListenable,
                          builder: (_, Uint8List? thumb, _) {
                            final Uint8List? bytes = hiRes ?? thumb;
                            if (bytes != null) {
                              return Image.memory(
                                bytes,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              );
                            }
                            return SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: GlPalette.dark.accent,
                              ),
                            );
                          },
                        ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _FilterIconButton extends StatelessWidget {
  const _FilterIconButton({
    required this.tooltip,
    required this.open,
    required this.hasActiveFilter,
    required this.onPressed,
  });

  final String tooltip;
  final bool open;
  final bool hasActiveFilter;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double tapTarget = context.density.tapTarget;
    return Semantics(
      button: true,
      selected: open || hasActiveFilter,
      label: tooltip,
      onTap: onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: SizedBox.square(
          dimension: tapTarget,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Material(
                color: open ? p.accentSoft : Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  customBorder: const CircleBorder(),
                  child: SizedBox.square(
                    dimension: tapTarget,
                    child: Center(
                      child: Icon(
                        Icons.tune_outlined,
                        size: GlIconSize.touch,
                        color: open ? p.accentText : p.ink2,
                      ),
                    ),
                  ),
                ),
              ),
              if (hasActiveFilter)
                Positioned(
                  top: GlSpace.sm,
                  right: GlSpace.sm,
                  child: IgnorePointer(
                    child: Container(
                      width: GlSpace.sm,
                      height: GlSpace.sm,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: open ? p.accentSoft : p.surface,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unified option row used for both the top-right filter menu and the album
/// picker bottom sheet.
class _GalleryOptionRow extends StatelessWidget {
  const _GalleryOptionRow._({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    required this.padding,
    required this.selectedWeight,
    this.icon,
    this.countText,
    this.rounded = false,
    this.checkbox = false,
    this.trailingChevron = false,
  });

  factory _GalleryOptionRow.menu({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    bool checkbox = false,
    bool trailingChevron = false,
  }) => _GalleryOptionRow._(
    label: label,
    semanticLabel: label,
    selected: selected,
    onTap: onTap,
    icon: icon,
    rounded: true,
    checkbox: checkbox,
    trailingChevron: trailingChevron,
    selectedWeight: FontWeight.w500,
    padding: const EdgeInsets.symmetric(
      horizontal: GlSpace.sm,
      vertical: GlSpace.xs,
    ),
  );

  factory _GalleryOptionRow.album({
    required String name,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) => _GalleryOptionRow._(
    label: name,
    semanticLabel: '$name $count',
    selected: selected,
    onTap: onTap,
    countText: '$count',
    selectedWeight: FontWeight.w600,
    padding: const EdgeInsets.symmetric(
      horizontal: GlSpace.lg,
      vertical: GlSpace.sm,
    ),
  );

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final FontWeight selectedWeight;
  final IconData? icon;
  final String? countText;
  final bool rounded;
  final bool checkbox;
  final bool trailingChevron;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: checkbox ? null : selected,
      checked: checkbox ? selected : null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.accentSoft : Colors.transparent,
        borderRadius: rounded ? BorderRadius.circular(GlRadius.md) : null,
        clipBehavior: rounded ? Clip.antiAlias : Clip.none,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.density.tapTarget),
            child: Padding(
              padding: padding,
              child: Row(
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: GlIconSize.md,
                      color: selected ? p.accent : p.ink2,
                    ),
                    const SizedBox(width: GlSpace.sm),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.body.copyWith(
                        color: selected ? p.accentText : p.ink,
                        fontWeight: selected ? selectedWeight : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (countText != null) ...<Widget>[
                    const SizedBox(width: GlSpace.sm),
                    Text(
                      countText!,
                      style: GlType.caption.copyWith(
                        color: selected ? p.accentText : p.ink3,
                        fontFeatures: const <FontFeature>[GlType.tabular],
                      ),
                    ),
                    if (selected) ...<Widget>[
                      const SizedBox(width: GlSpace.sm),
                      Icon(Icons.check, size: GlIconSize.lg, color: p.accent),
                    ],
                  ] else ...<Widget>[
                    const SizedBox(width: GlSpace.xs),
                    if (checkbox)
                      AnimatedContainer(
                        duration: context.glDuration(GlDuration.fast),
                        curve: GlCurve.standard,
                        width: GlIconSize.md,
                        height: GlIconSize.md,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? p.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(GlRadius.xs),
                          border: Border.all(
                            color: selected ? p.accent : p.lineStrong,
                            width: 1.5,
                          ),
                        ),
                        child: selected
                            ? Icon(
                                Icons.check,
                                size: GlIconSize.sm,
                                color: p.onAccent,
                              )
                            : null,
                      )
                    else if (selected)
                      Icon(Icons.check, size: GlIconSize.md, color: p.accent)
                    else if (trailingChevron)
                      Icon(
                        Icons.chevron_right,
                        size: GlIconSize.md,
                        color: p.ink3,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
