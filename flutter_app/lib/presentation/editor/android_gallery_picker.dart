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
  const GalleryPickSelection({
    required this.assets,
    this.previewThumb,
  });

  final List<GalleryAsset> assets;
  final Uint8List? previewThumb;

  bool get isEmpty => assets.isEmpty;
}

/// In-app Android gallery picker backed directly by [AppPlatform]'s MediaStore
/// bridge. Preserves full camera EXIF (bypassing OEM Photo Picker metadata
/// stripping), defaults to date-added descending order, uses a two-mode
/// Browse / Select workflow (clean grid tap-to-preview in Browse mode;
/// tap, horizontal swipe, or long-press range drag-select in Select mode),
/// and shares a bottom selected-thumbnail tray between grid and preview.
class AndroidGalleryPicker extends StatefulWidget {
  const AndroidGalleryPicker({
    super.key,
    required this.platform,
    required this.initialPermission,
    this.maxSelection = 50,
    this.returnSelectionImmediately = false,
  });

  final AppPlatform platform;
  final GalleryPermissionState initialPermission;
  final int maxSelection;
  final bool returnSelectionImmediately;

  // Session-level memory so reopening returns to the user's last album/filter.
  static String? _savedBucketId;
  static String? _savedBucketName;
  static bool _savedMotionOnly = false;
  static GallerySortBy _savedSortBy = GallerySortBy.dateAdded;

  /// Resets remembered album/filter/sort state (used by tests).
  @visibleForTesting
  static void resetSessionMemory() {
    _savedBucketId = null;
    _savedBucketName = null;
    _savedMotionOnly = false;
    _savedSortBy = GallerySortBy.dateAdded;
  }

  /// Requests permission and opens the in-app gallery picker, returning the
  /// selected [GalleryAsset]s and cached lead thumbnail immediately so the
  /// editor can run materialization + EXIF parsing behind one progress card.
  ///
  /// Returns `null` when permission was denied (caller falls back to system
  /// picker), or an empty [GalleryPickSelection] when cancelled.
  static Future<GalleryPickSelection?> pickSelection(
    BuildContext context, {
    required AppPlatform platform,
    int maxSelection = 50,
  }) async {
    final GalleryPermissionState perm =
        await platform.requestGalleryPermission();
    if (perm == GalleryPermissionState.denied) {
      return null;
    }
    if (!context.mounted) {
      return const GalleryPickSelection(assets: <GalleryAsset>[]);
    }
    final GalleryPickSelection? result = await Navigator.of(context)
        .push<GalleryPickSelection>(
          MaterialPageRoute<GalleryPickSelection>(
            fullscreenDialog: true,
            builder: (BuildContext routeContext) => AndroidGalleryPicker(
              platform: platform,
              initialPermission: perm,
              maxSelection: maxSelection,
              returnSelectionImmediately: true,
            ),
          ),
        );
    return result ?? const GalleryPickSelection(assets: <GalleryAsset>[]);
  }

  /// Requests permission and opens the in-app gallery picker.
  ///
  /// Returns:
  /// - `null` when permission was denied so the caller can gracefully fall back
  ///   to the system picker.
  /// - an empty list when the user cancelled the picker.
  /// - a list of materialized local file paths ready for `addPaths()`.
  static Future<List<String>?> pick(
    BuildContext context, {
    required AppPlatform platform,
    int maxSelection = 50,
  }) async {
    final GalleryPermissionState perm =
        await platform.requestGalleryPermission();
    if (perm == GalleryPermissionState.denied) {
      return null;
    }
    if (!context.mounted) return const <String>[];
    final List<String>? result = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute<List<String>>(
        fullscreenDialog: true,
        builder: (BuildContext routeContext) => AndroidGalleryPicker(
          platform: platform,
          initialPermission: perm,
          maxSelection: maxSelection,
        ),
      ),
    );
    return result ?? const <String>[];
  }

  @override
  State<AndroidGalleryPicker> createState() => _AndroidGalleryPickerState();
}

class _AndroidGalleryPickerState extends State<AndroidGalleryPicker> {
  static const int _pageSize = 90;
  static const int _maxThumbCacheEntries = 200;
  static const double _gridGap = GlSpace.xxs;
  static const Duration _snackDuration = Duration(milliseconds: 1800);

  final ScrollController _scrollController = ScrollController();
  final LinkedHashMap<String, Uint8List> _thumbCache =
      LinkedHashMap<String, Uint8List>();
  final Map<String, ValueNotifier<Uint8List?>> _thumbNotifiers =
      <String, ValueNotifier<Uint8List?>>{};
  final Set<String> _thumbInFlight = <String>{};
  final Set<String> _thumbFailed = <String>{};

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
  int? _loadingMoreGen;
  bool _hasMore = true;
  bool _importing = false;
  int _loadGeneration = 0;

  // Range drag-to-select state (supports both circle pan and long-press drag).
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
    for (final ValueNotifier<Uint8List?> notifier in _thumbNotifiers.values) {
      notifier.dispose();
    }
    _thumbNotifiers.clear();
    super.dispose();
  }

  Uint8List? _readThumbLru(String assetId) {
    final Uint8List? bytes = _thumbCache.remove(assetId);
    if (bytes != null) {
      _thumbCache[assetId] = bytes;
    }
    return bytes;
  }

  ValueListenable<Uint8List?> _thumbListenable(String assetId) {
    final ValueNotifier<Uint8List?> existing = _thumbNotifiers.putIfAbsent(
      assetId,
      () => ValueNotifier<Uint8List?>(_readThumbLru(assetId)),
    );
    final Uint8List? cached = _readThumbLru(assetId);
    if (cached != null && existing.value == null) {
      existing.value = cached;
    }
    return existing;
  }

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
      setState(() {
        _albums = albums;
      });
      await _loadNextPage(generation: gen);
    } catch (_) {
      if (mounted && gen == _loadGeneration) {
        setState(() {
          _loadingInitial = false;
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
      _assets.clear();
      _hasMore = true;
    });
    _assetsVersion.value += 1;
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    await _loadNextPage(generation: gen);
  }

  Future<void> _selectAlbum(GalleryAlbum? album) async {
    final String? nextId = album?.id;
    if (nextId == _selectedBucketId) return;
    _selectedBucketId = nextId;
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
      });
      _assetsVersion.value += 1;
    } catch (_) {
      if (mounted && gen == _loadGeneration) {
        setState(() {
          _loadingInitial = false;
          _hasMore = false;
        });
      }
    } finally {
      if (_loadingMoreGen == gen) {
        _loadingMoreGen = null;
      }
    }
  }

  int _selectionIndexOf(String assetId) {
    for (int i = 0; i < _selected.length; i++) {
      if (_selected[i].id == assetId) return i;
    }
    return -1;
  }

  void _showLimitSnack() {
    if (!mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: _snackDuration,
          content: Text(l10n.galleryPickerLimitReached(widget.maxSelection)),
        ),
      );
  }

  bool _setSelected(GalleryAsset asset, bool wantSelected) {
    if (_importing) return false;
    final int idx = _selectionIndexOf(asset.id);
    if (wantSelected) {
      if (idx >= 0) return true;
      if (_selected.length >= widget.maxSelection) {
        _showLimitSnack();
        return false;
      }
      setState(() {
        _selected.add(asset);
      });
      _selectionVersion.value += 1;
      return true;
    } else {
      if (idx < 0) return true;
      setState(() {
        _selected.removeAt(idx);
      });
      _selectionVersion.value += 1;
      return true;
    }
  }

  void _toggleSelect(GalleryAsset asset) {
    final bool currentlySelected = _selectionIndexOf(asset.id) >= 0;
    _setSelected(asset, !currentlySelected);
  }

  Future<void> _requestMoreAccess() async {
    final GalleryPermissionState next = await widget.platform
        .requestGalleryPermission(forcePrompt: true);
    if (!mounted) return;
    setState(() {
      _permission = next;
    });
    await _loadAlbumsAndReset();
  }

  void _enterSelectionMode() {
    if (_importing || _selectionMode) return;
    setState(() => _selectionMode = true);
  }

  void _exitSelectionMode() {
    if (_importing || !_selectionMode) return;
    _handleRangeDragEnd();
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _selectionVersion.value += 1;
  }

  Future<void> _confirmImportAssets(List<GalleryAsset> toImport) async {
    if (toImport.isEmpty || _importing) return;
    if (widget.returnSelectionImmediately) {
      final Uint8List? thumb = _readThumbLru(toImport.first.id);
      Navigator.of(context).pop<GalleryPickSelection>(
        GalleryPickSelection(
          assets: List<GalleryAsset>.unmodifiable(toImport),
          previewThumb: thumb,
        ),
      );
      return;
    }
    setState(() => _importing = true);
    List<String> paths = const <String>[];
    bool failed = false;
    try {
      paths = await widget.platform.materializeGalleryAssets(
        List<GalleryAsset>.unmodifiable(toImport),
      );
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    if (failed || paths.isEmpty) {
      setState(() => _importing = false);
      final AppLocalizations l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: _snackDuration,
            content: Text(l10n.importFailed),
          ),
        );
      return;
    }
    Navigator.of(context).pop<List<String>>(paths);
  }

  Future<void> _confirmImport() => _confirmImportAssets(_selected);

  void _ensureThumbnail(String assetId) {
    if (_thumbCache.containsKey(assetId)) {
      _readThumbLru(assetId);
      return;
    }
    if (_thumbInFlight.contains(assetId) || _thumbFailed.contains(assetId)) {
      return;
    }
    _thumbInFlight.add(assetId);
    unawaited(
      widget.platform.loadGalleryThumbnail(assetId).then((Uint8List? bytes) {
        _thumbInFlight.remove(assetId);
        if (!mounted) return;
        if (bytes == null || bytes.isEmpty) {
          _thumbFailed.add(assetId);
          return;
        }
        _thumbCache.remove(assetId);
        _thumbCache[assetId] = bytes;
        if (_thumbCache.length > _maxThumbCacheEntries) {
          final Set<String> pinnedIds = _selected
              .map((GalleryAsset a) => a.id)
              .toSet();
          final List<String> candidates = _thumbCache.keys.toList();
          for (final String key in candidates) {
            if (_thumbCache.length <= _maxThumbCacheEntries) break;
            if (pinnedIds.contains(key) || key == assetId) continue;
            _thumbCache.remove(key);
          }
        }
        final ValueNotifier<Uint8List?>? notifier = _thumbNotifiers[assetId];
        if (notifier != null) {
          notifier.value = bytes;
        }
      }, onError: (Object _, StackTrace _) {
        _thumbInFlight.remove(assetId);
        _thumbFailed.add(assetId);
      }),
    );
  }

  Offset? _gridLocalOffset(Offset globalPosition) {
    final BuildContext? gridCtx = _gridKey.currentContext;
    if (gridCtx == null) return null;
    final RenderObject? ro = gridCtx.findRenderObject();
    if (ro is! RenderBox) return null;
    return ro.globalToLocal(globalPosition);
  }

  int _assetIndexAtGlobalOffset(Offset globalPosition) {
    if (_lastGridWidth <= 0 || _assets.isEmpty) return -1;
    final Offset? localPosition = _gridLocalOffset(globalPosition);
    if (localPosition == null) return -1;
    final int cols = _lastGridCols;
    final double innerWidth = _lastGridWidth - (_gridGap * 2);
    if (innerWidth <= 0) return -1;
    final double cellExtent = (innerWidth - _gridGap * (cols - 1)) / cols;
    if (cellExtent <= 0) return -1;
    final double x = (localPosition.dx - _gridGap).clamp(0.0, innerWidth - 1.0);
    final double y =
        localPosition.dy +
        (_scrollController.hasClients ? _scrollController.offset : 0.0) -
        _gridGap;
    if (y < 0) return 0;
    final int col = (x / (cellExtent + _gridGap)).floor().clamp(0, cols - 1);
    final int row = (y / (cellExtent + _gridGap)).floor();
    final int idx = row * cols + col;
    return idx.clamp(0, _assets.length - 1);
  }

  void _applyRangeSelection(int hoverIndex) {
    final int? anchor = _dragAnchorIndex;
    final bool? target = _dragSelectTarget;
    if (anchor == null || target == null) return;
    final int lo = math.min(anchor, hoverIndex);
    final int hi = math.max(anchor, hoverIndex);
    final List<GalleryAsset> next = List<GalleryAsset>.from(_dragPreSnapshot);

    if (target) {
      final Set<String> existingIds = next
          .map((GalleryAsset a) => a.id)
          .toSet();
      final bool forward = hoverIndex >= anchor;
      final int step = forward ? 1 : -1;
      bool hitLimit = false;
      for (int i = anchor; forward ? i <= hoverIndex : i >= hoverIndex; i += step) {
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
    const double maxStepPerTick = 14.0;
    double velocity = 0;
    if (local.dy < edgeZone) {
      final double factor = ((edgeZone - local.dy) / edgeZone).clamp(0.0, 1.0);
      velocity = -maxStepPerTick * factor;
    } else if (local.dy > _lastGridHeight - edgeZone) {
      final double factor =
          ((local.dy - (_lastGridHeight - edgeZone)) / edgeZone).clamp(
            0.0,
            1.0,
          );
      velocity = maxStepPerTick * factor;
    }
    _autoScrollVelocity = velocity;
    if (velocity == 0) {
      _stopAutoScroll();
      return;
    }
    _autoScrollTimer ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) {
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
      },
    );
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollVelocity = 0;
    _lastDragGlobalPos = null;
  }

  void _handleRangeDragStart(int startIndex) {
    if (_importing || startIndex < 0 || startIndex >= _assets.length) return;
    final GalleryAsset startAsset = _assets[startIndex];
    final bool target = _selectionIndexOf(startAsset.id) < 0;
    _dragAnchorIndex = startIndex;
    _dragLastHoverIndex = startIndex;
    _dragPreSnapshot = List<GalleryAsset>.from(_selected);
    _dragLimitNotified = false;
    setState(() {
      _dragSelectTarget = target;
    });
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
    setState(() {
      _dragSelectTarget = null;
    });
    _dragAnchorIndex = null;
    _dragLastHoverIndex = null;
    _dragPreSnapshot = const <GalleryAsset>[];
    _dragLimitNotified = false;
  }

  Future<void> _openPreview(int initialIndex) async {
    if (_importing || initialIndex < 0 || initialIndex >= _assets.length) {
      return;
    }
    final List<GalleryAsset>? toImport = await Navigator.of(context)
        .push<List<GalleryAsset>>(
          MaterialPageRoute<List<GalleryAsset>>(
            builder: (BuildContext routeContext) => _GalleryFullscreenPreview(
              platform: widget.platform,
              assets: _assets,
              selected: _selected,
              thumbListenableFor: _thumbListenable,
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
      await _confirmImportAssets(toImport);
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
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(GlRadius.xl)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.62,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    GlSpace.lg,
                    GlSpace.md,
                    GlSpace.lg,
                    GlSpace.sm,
                  ),
                  child: Text(
                    l10n.galleryPickerSelectAlbum,
                    style: GlType.paneTitle.copyWith(color: p.ink),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: p.lineSoft),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: <Widget>[
                      _AlbumOptionRow(
                        name: l10n.galleryPickerAllPhotos,
                        count: totalCount,
                        selected: _selectedBucketId == null,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(_selectAlbum(null));
                        },
                      ),
                      for (final GalleryAlbum album in _albums)
                        _AlbumOptionRow(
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
        );
      },
    );
  }

  bool get _hasActiveFilter =>
      _motionOnly || _sortBy != GallerySortBy.dateAdded;

  Future<void> _showFilterMenu() async {
    if (_importing) return;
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
        pageBuilder: (
          BuildContext dialogContext,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) {
          void setSort(GallerySortBy next) {
            Navigator.of(dialogContext).pop();
            if (_sortBy == next) return;
            _sortBy = next;
            unawaited(_reloadAssets());
          }

          void toggleMotion() {
            Navigator.of(dialogContext).pop();
            _motionOnly = !_motionOnly;
            unawaited(_reloadAssets());
          }

          return Stack(
            children: <Widget>[
              PositionedDirectional(
                top: topOffset,
                end: endOffset,
                child: Material(
                  color: p.raised,
                  elevation: 8,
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
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  GlSpace.sm,
                                  GlSpace.xs,
                                  GlSpace.sm,
                                  GlSpace.xxs,
                                ),
                                child: Text(
                                  l10n.galleryPickerSortSection,
                                  style: GlType.micro.copyWith(
                                    color: p.ink3,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              _FilterMenuOptionRow(
                                icon: Icons.schedule_rounded,
                                label: l10n.galleryPickerSortAdded,
                                selected: _sortBy == GallerySortBy.dateAdded,
                                checkbox: false,
                                onTap: () => setSort(GallerySortBy.dateAdded),
                              ),
                              _FilterMenuOptionRow(
                                icon: Icons.calendar_today_outlined,
                                label: l10n.galleryPickerSortTaken,
                                selected: _sortBy == GallerySortBy.dateTaken,
                                checkbox: false,
                                onTap: () => setSort(GallerySortBy.dateTaken),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: GlSpace.xs,
                                  vertical: GlSpace.xxs,
                                ),
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: p.lineSoft,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  GlSpace.sm,
                                  GlSpace.xxs,
                                  GlSpace.sm,
                                  GlSpace.xxs,
                                ),
                                child: Text(
                                  l10n.galleryPickerFilter,
                                  style: GlType.micro.copyWith(
                                    color: p.ink3,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              _FilterMenuOptionRow(
                                icon: Icons.motion_photos_on_rounded,
                                label: l10n.galleryPickerMotionOnly,
                                selected: _motionOnly,
                                checkbox: true,
                                onTap: toggleMotion,
                              ),
                              if (_permission ==
                                  GalleryPermissionState.limited) ...<Widget>[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: GlSpace.xs,
                                    vertical: GlSpace.xxs,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: p.lineSoft,
                                  ),
                                ),
                                _FilterMenuOptionRow(
                                  icon: Icons.lock_outline_rounded,
                                  label: l10n.galleryPickerAddMore,
                                  selected: false,
                                  checkbox: false,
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
        transitionBuilder: (
          BuildContext ctx,
          Animation<double> anim,
          Animation<double> _,
          Widget child,
        ) {
          final Animation<double> curved = CurvedAnimation(
            parent: anim,
            curve: GlCurve.standard,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      );
    } finally {
      if (mounted) {
        setState(() => _filterMenuOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String albumTitle =
        _selectedBucketName ?? l10n.galleryPickerAllPhotos;

    return PopScope(
      canPop: !_importing && !_selectionMode,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && _selectionMode && !_importing) {
          _exitSelectionMode();
        }
      },
      child: Scaffold(
        backgroundColor: p.surface,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              // Header: Browse mode (Close · Album · Select · Filter)
              //         Select mode (Cancel · Selected N · Filter)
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
                        onPressed: _importing ? null : _exitSelectionMode,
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
                        icon: Icons.close_rounded,
                        tooltip: l10n.cancel,
                        onPressed: _importing
                            ? null
                            : () => Navigator.of(context).pop(),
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
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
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
                      onPressed: _importing ? null : _showFilterMenu,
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
                        Icons.lock_outline_rounded,
                        size: 16,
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
                        onTap: () {
                          if (!_importing) {
                            unawaited(_requestMoreAccess());
                          }
                        },
                      ),
                    ],
                  ),
                ),
              // Continuous grid body
              Expanded(
                child: _loadingInitial
                    ? Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.accent,
                          ),
                        ),
                      )
                    : _assets.isEmpty
                    ? Center(
                        child: GlEmptyState(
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
                                final int selIdx = _selectionIndexOf(asset.id);
                                return _GalleryAssetTile(
                                  key: ValueKey<String>(asset.id),
                                  asset: asset,
                                  thumbListenable: _thumbListenable(asset.id),
                                  selectionIndex: selIdx,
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
              // Bottom action bar (visible only in selection mode)
              if (_selectionMode)
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    GlSpace.md,
                    GlSpace.sm,
                    GlSpace.md,
                    GlSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border(top: BorderSide(color: p.lineSoft)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _selected.isEmpty
                            ? Text(
                                l10n.galleryPickerSelectHint,
                                style: GlType.caption.copyWith(color: p.ink3),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : _SelectedThumbnailTray(
                                selected: _selected,
                                thumbListenableFor: _thumbListenable,
                                onEnsureThumbnail: _ensureThumbnail,
                                actionHint: l10n.galleryPickerRemoveFromSelection,
                                onTapItem: (GalleryAsset asset) =>
                                    _setSelected(asset, false),
                              ),
                      ),
                      const SizedBox(width: GlSpace.md),
                      GlButton(
                        label: l10n.galleryPickerImportCount(_selected.length),
                        variant: GlButtonVariant.primary,
                        busy: _importing,
                        onPressed: _selected.isEmpty || _importing
                            ? null
                            : _confirmImport,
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
    final StringBuffer semanticLabel = StringBuffer();
    if (selectionMode) {
      semanticLabel.write('$selectLabel ${asset.name}');
      if (selected) {
        semanticLabel.write(' #${selectionIndex + 1}');
      }
    } else {
      semanticLabel.write('${asset.name} $previewLabel');
    }
    if (asset.isMotionPhoto) {
      semanticLabel.write(' $motionBadgeLabel');
    }

    return Semantics(
      button: true,
      selected: selectionMode ? selected : null,
      label: semanticLabel.toString(),
      onTap: onTap,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlSpace.xxs),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: p.sunken),
            ValueListenableBuilder<Uint8List?>(
              valueListenable: thumbListenable,
              builder: (BuildContext context, Uint8List? bytes, Widget? _) {
                if (bytes == null) return const SizedBox.shrink();
                return Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.low,
                );
              },
            ),
            if (selected)
              ColoredBox(color: p.accent.withValues(alpha: 0.14)),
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
            // Motion Photo badge (bottom-left)
            if (asset.isMotionPhoto)
              Positioned(
                left: GlSpace.xs,
                bottom: GlSpace.xs,
                child: IgnorePointer(
                  child: GlMotionBadge(semanticLabel: motionBadgeLabel),
                ),
              ),
            // Selection order badge (shown ONLY when selected, no empty circles)
            if (selected)
              Positioned(
                top: GlSpace.xs,
                right: GlSpace.xs,
                child: IgnorePointer(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.25,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 22,
                        minHeight: 22,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.xs,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(GlRadius.pill),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: p.shadow,
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        '${selectionIndex + 1}',
                        style: GlType.micro.copyWith(
                          color: p.onAccent,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const <FontFeature>[GlType.tabular],
                        ),
                      ),
                    ),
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
                child: SizedBox(
                  width: tapTarget,
                  height: tapTarget,
                  child: Center(
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  GlRadius.sm,
                                ),
                                border: isActive
                                    ? Border.all(color: p.accent, width: 2)
                                    : Border.all(
                                        color: p.line.withValues(alpha: 0.7),
                                        width: 1,
                                      ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  isActive ? GlRadius.sm - 2 : GlRadius.sm - 1,
                                ),
                                child: ValueListenableBuilder<Uint8List?>(
                                  valueListenable: thumbListenableFor(asset.id),
                                  builder: (
                                    BuildContext context,
                                    Uint8List? bytes,
                                    Widget? _,
                                  ) {
                                    if (bytes == null) {
                                      return ColoredBox(color: p.sunken);
                                    }
                                    return Image.memory(
                                      bytes,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                      filterQuality: FilterQuality.low,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -2,
                            right: -2,
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.2,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: GlSpace.xxs,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  borderRadius: BorderRadius.circular(
                                    GlRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: GlType.micro.copyWith(
                                    color: p.onAccent,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const <FontFeature>[
                                      GlType.tabular,
                                    ],
                                  ),
                                ),
                              ),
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

/// Pure dark fullscreen viewer without EXIF clutter. Supports horizontal swipe,
/// pinch-to-zoom, double-tap zoom, tap-to-hide chrome, progressive 2048px
/// decode, and synced bottom selection tray.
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
  static const int _maxPreviewCacheEntries = 18;
  static final Color _viewerBg = GlPalette.dark.stage;

  late final PageController _pageController;
  final LinkedHashMap<String, Uint8List> _previewCache =
      LinkedHashMap<String, Uint8List>();
  final Map<String, ValueNotifier<Uint8List?>> _previewNotifiers =
      <String, ValueNotifier<Uint8List?>>{};
  final Set<String> _previewInFlight = <String>{};

  late int _currentIndex;
  late bool _selectionMode;
  bool _chromeVisible = true;
  bool _isZoomed = false;

  // Live Motion Photo playback state.
  String? _playingAssetId;
  int? _playingTextureId;
  Size? _playingVideoSize;
  bool _startingMotion = false;
  int _motionSeq = 0;

  @override
  void initState() {
    super.initState();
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
    for (final ValueNotifier<Uint8List?> notifier in _previewNotifiers.values) {
      notifier.dispose();
    }
    _previewNotifiers.clear();
    _pageController.dispose();
    super.dispose();
  }

  ValueListenable<Uint8List?> _previewListenable(String assetId) {
    return _previewNotifiers.putIfAbsent(
      assetId,
      () => ValueNotifier<Uint8List?>(_previewCache[assetId]),
    );
  }

  void _handleMotionPreviewCompleted() {
    if (!mounted) return;
    if (_playingAssetId == null && !_startingMotion) return;
    setState(() {
      _playingAssetId = null;
      _playingTextureId = null;
      _playingVideoSize = null;
      _startingMotion = false;
    });
  }

  Future<void> _stopMotionPlayback() async {
    _motionSeq += 1;
    final bool wasActive = _playingAssetId != null || _startingMotion;
    if (mounted) {
      setState(() {
        _playingAssetId = null;
        _playingTextureId = null;
        _playingVideoSize = null;
        _startingMotion = false;
      });
    }
    if (wasActive) {
      await widget.platform.stopMotionPreview();
    }
  }

  Future<void> _startMotionPlayback(GalleryAsset asset) async {
    if (!asset.isMotionPhoto) return;
    final int seq = ++_motionSeq;
    setState(() {
      _playingAssetId = asset.id;
      _playingTextureId = null;
      _playingVideoSize = null;
      _startingMotion = true;
    });
    final String? videoPath = await widget.platform.extractGalleryMotionVideo(
      asset.id,
    );
    if (!mounted || seq != _motionSeq) return;
    if (videoPath == null || videoPath.isEmpty) {
      setState(() {
        _playingAssetId = null;
        _startingMotion = false;
      });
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
    final Size? size = session.sizes[videoPath];
    if (texId == null) {
      setState(() {
        _playingAssetId = null;
        _startingMotion = false;
      });
      return;
    }
    setState(() {
      _playingAssetId = asset.id;
      _playingTextureId = texId;
      _playingVideoSize = size;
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
    for (int offset in const <int>[0, 1, -1]) {
      final int i = index + offset;
      if (i < 0 || i >= widget.assets.length) continue;
      final String id = widget.assets[i].id;
      widget.onEnsureThumbnail(id);
      _ensurePreview(id);
    }
    if (index >= widget.assets.length - 8) {
      widget.onLoadMore();
    }
  }

  void _ensurePreview(String assetId) {
    if (_previewCache.containsKey(assetId) ||
        _previewInFlight.contains(assetId)) {
      return;
    }
    _previewInFlight.add(assetId);
    unawaited(
      widget.platform.loadGalleryPreview(assetId).then((Uint8List? bytes) {
        _previewInFlight.remove(assetId);
        if (!mounted || bytes == null || bytes.isEmpty) return;
        _previewCache.remove(assetId);
        _previewCache[assetId] = bytes;
        while (_previewCache.length > _maxPreviewCacheEntries) {
          _previewCache.remove(_previewCache.keys.first);
        }
        final ValueNotifier<Uint8List?>? notifier = _previewNotifiers[assetId];
        if (notifier != null) {
          notifier.value = bytes;
        }
      }, onError: (Object _, StackTrace _) {
        _previewInFlight.remove(assetId);
      }),
    );
  }

  int _selectionIndexOf(String assetId) {
    for (int i = 0; i < widget.selected.length; i++) {
      if (widget.selected[i].id == assetId) return i;
    }
    return -1;
  }

  void _jumpToAsset(GalleryAsset asset) {
    final int idx = widget.assets.indexWhere(
      (GalleryAsset a) => a.id == asset.id,
    );
    if (idx < 0 || idx == _currentIndex) return;
    _pageController.jumpToPage(idx);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    const GlPalette dark = GlPalette.dark;
    final Duration anim = context.glDuration(GlDuration.fast);

    return Theme(
      data: GlTheme.build(
        brightness: Brightness.dark,
        touch: context.density.touch,
      ),
      child: Scaffold(
        backgroundColor: _viewerBg,
      body: ValueListenableBuilder<int>(
        valueListenable: widget.assetsVersion,
        builder: (BuildContext context, int _, Widget? _) {
          final int total = widget.assets.length;
          final int safeIndex = total == 0 ? 0 : _currentIndex.clamp(0, total - 1);
          final GalleryAsset? current =
              total == 0 ? null : widget.assets[safeIndex];

          return Stack(
            children: <Widget>[
              // Swipeable zoomable image canvas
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
                  itemBuilder: (BuildContext context, int index) {
                    final GalleryAsset asset = widget.assets[index];
                    final bool isThisPlaying =
                        _playingAssetId == asset.id &&
                        _playingTextureId != null;
                    return _ZoomablePreviewPage(
                      key: ValueKey<String>(asset.id),
                      semanticLabel: asset.name,
                      hiResListenable: _previewListenable(asset.id),
                      thumbListenable: widget.thumbListenableFor(asset.id),
                      motionTextureId: isThisPlaying ? _playingTextureId : null,
                      motionVideoSize: isThisPlaying ? _playingVideoSize : null,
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
              // Top bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  excluding: !_chromeVisible,
                  child: IgnorePointer(
                    ignoring: !_chromeVisible,
                    child: AnimatedOpacity(
                      duration: anim,
                      opacity: _chromeVisible ? 1.0 : 0.0,
                      child: Container(
                        color: _viewerBg.withValues(alpha: 0.84),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GlSpace.sm,
                              vertical: GlSpace.xs,
                            ),
                            child: ValueListenableBuilder<int>(
                              valueListenable: widget.selectionVersion,
                              builder: (BuildContext context, int _, Widget? _) {
                                final int selIdx = current == null
                                    ? -1
                                    : _selectionIndexOf(current.id);
                                final bool selected = selIdx >= 0;
                                return Row(
                                  children: <Widget>[
                                    GlIconButton(
                                      icon: Icons.arrow_back_rounded,
                                      tooltip: MaterialLocalizations.of(
                                        context,
                                      ).backButtonTooltip,
                                      onPressed: () => Navigator.of(
                                        context,
                                      ).pop<List<GalleryAsset>>(),
                                    ),
                                    const SizedBox(width: GlSpace.xs),
                                    Text(
                                      total == 0
                                          ? ''
                                          : '${safeIndex + 1} / $total',
                                      style: GlType.body.copyWith(
                                        color: dark.ink2,
                                        fontFeatures: const <FontFeature>[
                                          GlType.tabular,
                                        ],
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
                                            ? Icons.stop_rounded
                                            : Icons.motion_photos_on_rounded,
                                        selected: _playingAssetId == current.id,
                                        solidAccent: true,
                                        outlined: _playingAssetId != current.id,
                                        onTap: () =>
                                            _toggleMotionPlayback(current),
                                      ),
                                      const SizedBox(width: GlSpace.xs),
                                    ],
                                    if (current != null && _selectionMode)
                                      Semantics(
                                        button: true,
                                        selected: selected,
                                        label:
                                            '${l10n.galleryPickerSelectPhoto} ${current.name}${selected ? ' #${selIdx + 1}' : ''}',
                                        onTap: () =>
                                            widget.onToggleSelect(current),
                                        excludeSemantics: true,
                                        child: Material(
                                          type: MaterialType.transparency,
                                          child: InkWell(
                                            customBorder: const CircleBorder(),
                                            onTap: () =>
                                                widget.onToggleSelect(current),
                                            child: SizedBox(
                                              width: context.density.tapTarget,
                                              height: context.density.tapTarget,
                                              child: Center(
                                                child: MediaQuery.withClampedTextScaling(
                                                  maxScaleFactor: 1.25,
                                                  child: AnimatedContainer(
                                                    duration: anim,
                                                    constraints:
                                                        const BoxConstraints(
                                                          minWidth: 26,
                                                          minHeight: 26,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal:
                                                              GlSpace.xs,
                                                        ),
                                                    alignment: Alignment.center,
                                                    decoration: BoxDecoration(
                                                      color: selected
                                                          ? dark.accent
                                                          : Colors.transparent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            GlRadius.pill,
                                                          ),
                                                      border: Border.all(
                                                        color: selected
                                                            ? dark.accent
                                                            : dark.ink
                                                                  .withValues(
                                                                    alpha: 0.88,
                                                                  ),
                                                        width: 1.6,
                                                      ),
                                                    ),
                                                    child: selected
                                                        ? Text(
                                                            '${selIdx + 1}',
                                                            style: GlType
                                                                .caption
                                                                .copyWith(
                                                                  color: dark
                                                                      .onAccent,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  fontFeatures:
                                                                      const <
                                                                        FontFeature
                                                                      >[
                                                                        GlType
                                                                            .tabular,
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
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Bottom tray & Import button
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  excluding: !_chromeVisible,
                  child: IgnorePointer(
                    ignoring: !_chromeVisible,
                    child: AnimatedOpacity(
                      duration: anim,
                      opacity: _chromeVisible ? 1.0 : 0.0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _viewerBg.withValues(alpha: 0.90),
                          border: Border(
                            top: BorderSide(
                              color: dark.ink.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              GlSpace.md,
                              GlSpace.sm,
                              GlSpace.md,
                              GlSpace.sm,
                            ),
                            child: ValueListenableBuilder<int>(
                              valueListenable: widget.selectionVersion,
                              builder: (BuildContext context, int _, Widget? _) {
                                if (!_selectionMode) {
                                  return Row(
                                    children: <Widget>[
                                      if (current != null)
                                        GlButton(
                                          label:
                                              l10n.galleryPickerAddToSelection,
                                          variant: GlButtonVariant.secondary,
                                          onPressed: () {
                                            widget.onEnterSelectionMode();
                                            widget.onToggleSelect(current);
                                            setState(
                                              () => _selectionMode = true,
                                            );
                                          },
                                        ),
                                      const Spacer(),
                                      if (current != null)
                                        GlButton(
                                          label: l10n.galleryPickerImportSingle,
                                          variant: GlButtonVariant.primary,
                                          onPressed: () => Navigator.of(context)
                                              .pop<List<GalleryAsset>>(
                                                <GalleryAsset>[current],
                                              ),
                                        ),
                                    ],
                                  );
                                }
                                return Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: widget.selected.isEmpty
                                          ? Text(
                                              l10n.galleryPickerSelectedCount(
                                                0,
                                              ),
                                              style: GlType.caption.copyWith(
                                                color: dark.ink3,
                                                fontFeatures:
                                                    const <FontFeature>[
                                                      GlType.tabular,
                                                    ],
                                              ),
                                            )
                                          : _SelectedThumbnailTray(
                                              selected: widget.selected,
                                              thumbListenableFor:
                                                  widget.thumbListenableFor,
                                              onEnsureThumbnail:
                                                  widget.onEnsureThumbnail,
                                              actionHint:
                                                  l10n.galleryPickerPreviewPhoto,
                                              activeAssetId: current?.id,
                                              dark: true,
                                              onTapItem: _jumpToAsset,
                                            ),
                                    ),
                                    const SizedBox(width: GlSpace.md),
                                    GlButton(
                                      label: l10n.galleryPickerImportCount(
                                        widget.selected.length,
                                      ),
                                      variant: GlButtonVariant.primary,
                                      onPressed: widget.selected.isEmpty
                                          ? null
                                          : () => Navigator.of(context)
                                              .pop<List<GalleryAsset>>(
                                                List<GalleryAsset>.unmodifiable(
                                                  widget.selected,
                                                ),
                                              ),
                                    ),
                                  ],
                                );
                              },
                            ),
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
    final double currentScale = _transform.value.getMaxScaleOnAxis();
    if (currentScale > 1.05) {
      _transform.value = Matrix4.identity();
      widget.onZoomChanged(false);
    } else {
      final Offset pos = _doubleTapLocalPos ?? Offset.zero;
      const double targetScale = 2.5;
      _transform.value = Matrix4.identity()
        ..translateByDouble(
          -pos.dx * (targetScale - 1),
          -pos.dy * (targetScale - 1),
          0,
          1,
        )
        ..scaleByDouble(targetScale, targetScale, 1, 1);
      widget.onZoomChanged(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? texId = widget.motionTextureId;
    final Size? videoSize = widget.motionVideoSize;
    final double? videoAspect =
        (videoSize != null && videoSize.width > 0 && videoSize.height > 0)
        ? videoSize.width / videoSize.height
        : null;

    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: widget.onSingleTap,
        onDoubleTapDown: (TapDownDetails d) =>
            _doubleTapLocalPos = d.localPosition,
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
          onInteractionEnd: (_) {
            widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.05);
          },
          child: Center(
            child: texId != null
                ? (videoAspect != null
                      ? AspectRatio(
                          aspectRatio: videoAspect,
                          child: Texture(textureId: texId),
                        )
                      : Texture(textureId: texId))
                : ValueListenableBuilder<Uint8List?>(
                    valueListenable: widget.hiResListenable,
                    builder: (BuildContext context, Uint8List? hiRes, Widget? _) {
                      return ValueListenableBuilder<Uint8List?>(
                        valueListenable: widget.thumbListenable,
                        builder: (
                          BuildContext context,
                          Uint8List? thumb,
                          Widget? _,
                        ) {
                          final Uint8List? bytes = hiRes ?? thumb;
                          if (bytes != null) {
                            return Image.memory(
                              bytes,
                              fit: BoxFit.contain,
                              gaplessPlayback: true,
                            );
                          }
                          return SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: GlPalette.dark.accent,
                            ),
                          );
                        },
                      );
                    },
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
        child: SizedBox(
          width: tapTarget,
          height: tapTarget,
          child: Center(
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
                    child: SizedBox(
                      width: tapTarget,
                      height: tapTarget,
                      child: Center(
                        child: Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: open ? p.accentText : p.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasActiveFilter)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: IgnorePointer(
                      child: Container(
                        width: 7,
                        height: 7,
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
      ),
    );
  }
}

class _FilterMenuOptionRow extends StatelessWidget {
  const _FilterMenuOptionRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.checkbox,
    this.trailingChevron = false,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool checkbox;
  final bool trailingChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: checkbox ? null : selected,
      checked: checkbox ? selected : null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(GlRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.density.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.sm,
                vertical: GlSpace.xs,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: 17,
                    color: selected ? p.accent : p.ink2,
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.body.copyWith(
                        color: selected ? p.accentText : p.ink,
                        fontWeight: selected
                            ? FontWeight.w500
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: GlSpace.xs),
                  if (checkbox)
                    AnimatedContainer(
                      duration: context.glDuration(GlDuration.fast),
                      width: 17,
                      height: 17,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? p.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(GlRadius.xs),
                        border: Border.all(
                          color: selected ? p.accent : p.lineStrong,
                          width: 1.4,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: p.onAccent,
                            )
                          : null,
                    )
                  else if (selected)
                    Icon(Icons.check_rounded, size: 17, color: p.accent)
                  else if (trailingChevron)
                    Icon(Icons.chevron_right_rounded, size: 17, color: p.ink3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumOptionRow extends StatelessWidget {
  const _AlbumOptionRow({
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name $count',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.accentSoft : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.density.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.lg,
                vertical: GlSpace.sm,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      name,
                      style: GlType.body.copyWith(
                        color: selected ? p.accentText : p.ink,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Text(
                    '$count',
                    style: GlType.caption.copyWith(
                      color: selected ? p.accentText : p.ink3,
                      fontFeatures: const <FontFeature>[GlType.tabular],
                    ),
                  ),
                  if (selected) ...<Widget>[
                    const SizedBox(width: GlSpace.sm),
                    Icon(Icons.check_rounded, size: 18, color: p.accent),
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
