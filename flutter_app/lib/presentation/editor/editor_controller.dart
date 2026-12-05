import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show Color, Offset;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../app/app_preferences.dart';
import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/exif_metadata.dart';
import '../../domain/models.dart';
import '../../platform/app_platform.dart';
import 'export_service.dart';
import 'recent_cameras.dart';
import 'workspace_store.dart';

/// Snapshot of a photo removed via the UI so an Undo Snackbar can restore it
/// intact before its GPU textures and managed file are released.
class RemovedPhotoEntry {
  RemovedPhotoEntry({
    required this.photo,
    required this.index,
    required this.previousSelectedIndex,
    required this.cropAlign,
  });

  final PhotoItem photo;
  final int index;
  final int previousSelectedIndex;
  final Offset? cropAlign;
  bool _settled = false;
}

class GearLabController extends ChangeNotifier {
  GearLabController(this.platform)
    : _store = WorkspaceStore(platform),
      _exporter = ExportService(platform);

  final AppPlatform platform;
  final WorkspaceStore _store;
  final ExportService _exporter;

  final List<PhotoItem> photos = <PhotoItem>[];
  int selectedIndex = -1;
  bool syncAll = true;
  bool busy = false;

  /// Transient export progress updates isolated from full workspace persistence.
  final ValueNotifier<ExportProgress> exportProgress =
      ValueNotifier<ExportProgress>(const ExportProgress());

  /// Lightweight revision counter for high-frequency stage-only interactions
  /// (e.g. collage cell crop panning) that do not require rebuilding the
  /// library or inspector panes on every frame.
  final ValueNotifier<int> stageRevision = ValueNotifier<int>(0);

  ExportProgress get progress => exportProgress.value;
  set progress(ExportProgress value) => exportProgress.value = value;

  StyleSettings currentStyle = StyleSettings();
  String exportFolder = '';
  int exportWidth = 2160;
  int exportQuality = 90;
  ExportScope exportScope = ExportScope.all;

  static const Set<int> kValidExportWidths = <int>{1440, 2160, 4096};

  void saveExportSettings({
    required int width,
    required int quality,
    ExportScope? scope,
  }) {
    exportWidth = kValidExportWidths.contains(width) ? width : 2160;
    exportQuality = quality.clamp(60, 100);
    if (scope != null && scope != ExportScope.selected) {
      exportScope = scope;
    }
    notifyListeners();
  }

  final ValueNotifier<AppPreferences> preferences =
      ValueNotifier<AppPreferences>(const AppPreferences());

  /// Bodies that finished an export, newest first.
  final ValueNotifier<List<String>> recentCameras =
      ValueNotifier<List<String>>(const <String>[]);

  /// Bodies the user pinned for quick access.
  final ValueNotifier<List<String>> favoriteCameras =
      ValueNotifier<List<String>>(const <String>[]);

  Timer? _saveTimer;
  bool _restoring = false;
  bool _disposed = false;
  bool _exportCancelRequested = false;

  static const int _thumbMaxWidth = 320;
  int get _stageMaxWidth => platform.isAndroid ? 1280 : 1600;
  int get _stageCacheLimit => platform.isAndroid ? 6 : 12;

  /// Least-recently-used list of photos currently holding a stage-resolution
  /// GPU texture (`PhotoItem.hasStageImage == true`), oldest at index 0.
  final List<PhotoItem> _stageLru = <PhotoItem>[];
  final Set<PhotoItem> _stageLoading = <PhotoItem>{};
  final Set<RemovedPhotoEntry> _pendingRemoved = <RemovedPhotoEntry>{};

  @visibleForTesting
  int get residentStageImageCount =>
      photos.where((PhotoItem item) => item.hasStageImage).length;

  bool get exportCancelling => _exportCancelRequested;

  /// Signals an in-flight export batch to stop cleanly at the next checkpoint.
  void cancelExport() {
    if (!busy || _exportCancelRequested) return;
    _exportCancelRequested = true;
    _notifyTransient();
  }

  CameraTemplate get template => CameraCatalog.find(currentStyle.cameraId);

  PhotoItem? get selectedPhoto =>
      selectedIndex >= 0 && selectedIndex < photos.length
      ? photos[selectedIndex]
      : null;

  ui.Image? get currentPhotoImage => selectedPhoto?.image;

  Future<void> initialize({bool backgroundCameras = false}) async {
    final ({List<dynamic> rawPhotos, int savedIndex}) pending =
        await _restoreMetadata();
    CameraCatalog.pin(currentStyle.cameraId);
    await CameraCatalog.loadOne(currentStyle.cameraId);
    if (exportFolder.isEmpty) {
      try {
        exportFolder = await platform.defaultExportFolder();
      } catch (_) {
        exportFolder = await platform.appDataDirectory();
      }
    }
    await platform.listenForDrops(addPaths);
    notifyListeners();

    await _restorePhotos(
      rawPhotos: pending.rawPhotos,
      savedIndex: pending.savedIndex,
      progressive: backgroundCameras,
    );

    unawaited(platform.cleanupStaleCache());
  }

  void _scheduleSave() {
    if (_restoring || _disposed) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 350), persistNow);
  }

  void _notifyTransient() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _scheduleSave();
  }

  Future<void> persistNow() async {
    _saveTimer?.cancel();
    if (_restoring || _disposed) return;
    await _store.writeState(_stateToJson);
  }

  /// Synchronously flushes workspace state when the OS is terminating the app.
  void flushStateSync() {
    _saveTimer?.cancel();
    if (_restoring || _disposed) return;
    _store.writeStateSync(_stateToJson());
  }

  Map<String, dynamic> _stateToJson() {
    return <String, dynamic>{
      'version': 2,
      'preferences': preferences.value.toJson(),
      'recentCameras': recentCameras.value,
      'favoriteCameras': favoriteCameras.value,
      'syncAll': syncAll,
      'selectedIndex': selectedIndex,
      'exportFolder': exportFolder,
      'exportWidth': exportWidth,
      'exportQuality': exportQuality,
      'exportScope': exportScope.name,
      'currentStyle': WorkspaceStore.styleToJson(currentStyle),
      'photos': photos
          .map(
            (PhotoItem photo) => <String, dynamic>{
              'path': photo.path,
              'name': photo.name,
              'managed': photo.managed,
              'exif': photo.exif.toJson(),
              'style': WorkspaceStore.styleToJson(photo.style),
            },
          )
          .toList(),
    };
  }

  void setThemePreference(GlThemePreference value) {
    preferences.value = preferences.value.copyWith(theme: value);
    notifyListeners();
  }

  void setLocaleCode(String? code) {
    preferences.value = preferences.value.copyWith(
      localeCode: code,
      clearLocale: code == null,
    );
    notifyListeners();
  }

  Future<({List<dynamic> rawPhotos, int savedIndex})> _restoreMetadata() async {
    _restoring = true;
    List<dynamic> rawPhotos = const <dynamic>[];
    int savedIndex = -1;
    try {
      final Map<String, dynamic>? state = await _store.readState();
      if (state == null) {
        return (rawPhotos: rawPhotos, savedIndex: savedIndex);
      }
      preferences.value = AppPreferences.fromJson(state['preferences']);
      recentCameras.value = WorkspaceStore.cameraIdsFrom(state['recentCameras'])
          .take(kRecentCameraLimit)
          .toList(growable: false);
      favoriteCameras.value = WorkspaceStore.cameraIdsFrom(
        state['favoriteCameras'],
      );
      syncAll = state['syncAll'] is bool ? state['syncAll'] as bool : true;
      final Object? savedFolder = state['exportFolder'];
      if (savedFolder is String &&
          savedFolder.isNotEmpty &&
          await platform.canWriteFolder(savedFolder)) {
        exportFolder = savedFolder;
      } else if (savedFolder is String && savedFolder.isNotEmpty) {
        debugPrint('GEARLAB: saved exportFolder not writable: $savedFolder');
      }
      if (state['exportWidth'] is num) {
        final int w = (state['exportWidth'] as num).toInt();
        if (kValidExportWidths.contains(w)) exportWidth = w;
      }
      if (state['exportQuality'] is num) {
        exportQuality = (state['exportQuality'] as num).toInt().clamp(60, 100);
      }
      if (state['exportScope'] is String) {
        final String s = state['exportScope'] as String;
        exportScope = s == ExportScope.current.name
            ? ExportScope.current
            : ExportScope.all;
      }
      currentStyle = WorkspaceStore.styleFromJson(state['currentStyle']);
      if (state['photos'] is List) {
        rawPhotos = state['photos'] as List<dynamic>;
      }
      if (state['selectedIndex'] is num) {
        savedIndex = (state['selectedIndex'] as num).toInt();
      }
    } catch (_) {
      // A corrupt state file should not prevent the app from starting.
    }
    return (rawPhotos: rawPhotos, savedIndex: savedIndex);
  }

  Future<void> _restorePhotos({
    required List<dynamic> rawPhotos,
    required int savedIndex,
    required bool progressive,
  }) async {
    bool restoreSucceeded = false;
    try {
      photos.clear();
      _stageLru.clear();
      _stageLoading.clear();
      selectedIndex = -1;
      for (int i = 0; i < rawPhotos.length; i++) {
        final dynamic rawPhoto = rawPhotos[i];
        if (rawPhoto is! Map) continue;
        final String? path = rawPhoto['path'] as String?;
        if (path == null || !await File(path).exists()) continue;
        try {
          final Uint8List rawBytes = await File(path).readAsBytes();
          final ({ui.Image image, int sourceWidth, int sourceHeight}) thumb =
              await decodeImageWithInfo(rawBytes, maxWidth: _thumbMaxWidth);
          final PhotoExif restoredExif = rawPhoto['exif'] is Map
              ? PhotoExif.fromJson(rawPhoto['exif'])
              : await extractPhotoExifAsync(rawBytes);
          final StyleSettings restoredStyle = syncAll
              ? currentStyle.clone()
              : WorkspaceStore.styleFromJson(rawPhoto['style']);
          final PhotoItem photo = PhotoItem(
            path: path,
            name: rawPhoto['name'] is String
                ? rawPhoto['name'] as String
                : p.basename(path),
            image: thumb.image,
            style: restoredStyle,
            exif: restoredExif,
            sourceWidth: thumb.sourceWidth,
            sourceHeight: thumb.sourceHeight,
          );
          photo.managed = rawPhoto['managed'] is bool
              ? rawPhoto['managed'] as bool
              : false;
          photos.add(photo);
          if (progressive) {
            // Paint the first restored photo immediately (and select savedIndex
            // once reached) so the user sees their workspace pop in progressively.
            if (photos.length == 1) {
              selectedIndex = 0;
              if (!syncAll) currentStyle = photo.style.clone();
              unawaited(_ensureStageImage(photo));
            } else if (photos.length - 1 == savedIndex) {
              selectedIndex = savedIndex;
              if (!syncAll) currentStyle = photo.style.clone();
              unawaited(_ensureStageImage(photo));
            }
            notifyListeners();
            await Future<void>.delayed(const Duration(milliseconds: 8));
          }
        } catch (_) {
          // Skip missing or corrupt image files.
        }
      }
      final Set<String> livePaths = photos
          .map((PhotoItem item) => item.path)
          .toSet();
      currentStyle.collage.cellCropAlign.removeWhere(
        (String path, Offset _) => !livePaths.contains(path),
      );
      for (final PhotoItem photo in photos) {
        photo.style.collage.cellCropAlign.removeWhere(
          (String path, Offset _) => !livePaths.contains(path),
        );
      }
      selectedIndex = photos.isEmpty
          ? -1
          : (savedIndex < 0 ? 0 : savedIndex.clamp(0, photos.length - 1).toInt());
      if (syncAll) {
        _copyStyleToAll();
      } else if (selectedPhoto != null) {
        currentStyle = selectedPhoto!.style.clone();
      }
      CameraCatalog.pin(currentStyle.cameraId);
      if (!CameraCatalog.images.containsKey(currentStyle.cameraId)) {
        unawaited(CameraCatalog.loadOne(currentStyle.cameraId));
      }
      if (selectedPhoto != null) {
        await _ensureStageImage(selectedPhoto!);
      }
      if (currentStyle.mode == ComposeMode.collage &&
          !currentStyle.collage.template.isSlice) {
        _prefetchCollageStageImages();
      }
      restoreSucceeded = true;
    } catch (_) {
      // Ignore unexpected restore errors so startup never stalls.
    } finally {
      _restoring = false;
      notifyListeners();
      if (restoreSucceeded) {
        unawaited(
          _store.cleanupOrphanPhotos(
            photos.map((PhotoItem item) => item.path).toSet(),
          ),
        );
      }
    }
  }

  Future<void> _ensureStageImage(PhotoItem photo) async {
    if (_disposed || !photos.contains(photo)) return;
    if (photo.hasStageImage) {
      _touchStageLru(photo);
      return;
    }
    if (photo.sourceWidth <= _thumbMaxWidth) return;
    if (_stageLoading.contains(photo)) return;
    _stageLoading.add(photo);
    try {
      final File file = File(photo.path);
      if (!await file.exists()) return;
      final Uint8List bytes = await file.readAsBytes();
      final ui.Image stageImg = await decodeBoundedImage(
        bytes,
        maxWidth: _stageMaxWidth,
      );
      if (_disposed || !photos.contains(photo)) {
        stageImg.dispose();
        return;
      }
      photo.attachStageImage(stageImg);
      _touchStageLru(photo);
      _evictOverflowStageImages();
      super.notifyListeners();
    } catch (_) {
      // Keep the lightweight thumbnail if high-res decode fails.
    } finally {
      _stageLoading.remove(photo);
    }
  }

  void _touchStageLru(PhotoItem photo) {
    _stageLru.remove(photo);
    _stageLru.add(photo);
  }

  void _evictOverflowStageImages() {
    final PhotoItem? active = selectedPhoto;
    final Set<PhotoItem> protected = currentStyle.mode == ComposeMode.collage
        ? collagePhotos.take(_stageCacheLimit).toSet()
        : <PhotoItem>{?active};
    while (_stageLru.length > _stageCacheLimit) {
      final int victimIdx = _stageLru.indexWhere(
        (PhotoItem item) => !protected.contains(item),
      );
      if (victimIdx < 0) break;
      final PhotoItem victim = _stageLru.removeAt(victimIdx);
      victim.evictStageImage();
    }
  }

  void _prefetchCollageStageImages() {
    final List<PhotoItem> targets = collagePhotos.take(_stageCacheLimit).toList();
    for (final PhotoItem item in targets) {
      unawaited(_ensureStageImage(item));
    }
  }

  Future<int> pickImages({String? dialogTitle}) async {
    final List<String> paths = await platform.pickImagePaths(
      dialogTitle: dialogTitle,
    );
    if (paths.isEmpty) return 0;
    return addPaths(paths);
  }

  Future<int> addPaths(List<String> paths) async {
    final List<String> expanded = <String>[];
    for (final String path in paths) {
      final Directory directory = Directory(path);
      if (await directory.exists()) {
        final List<File> found = <File>[];
        await for (final FileSystemEntity entity in directory.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File && _isSupportedImage(entity.path)) {
            found.add(entity);
          }
        }
        found.sort(
          (File a, File b) =>
              a.path.toLowerCase().compareTo(b.path.toLowerCase()),
        );
        expanded.addAll(found.map((File file) => file.path));
      } else {
        expanded.add(path);
      }
    }
    final List<PhotoItem> added = <PhotoItem>[];
    for (int i = 0; i < expanded.length; i++) {
      final String path = expanded[i];
      try {
        final Uint8List bytes = await File(path).readAsBytes();
        final ({ui.Image image, int sourceWidth, int sourceHeight}) thumb =
            await decodeImageWithInfo(bytes, maxWidth: _thumbMaxWidth);
        final PhotoExif exif = await extractPhotoExifAsync(bytes);
        final String? stored = await _store.writeToLibrary(path, bytes);
        ui.Image? initialStage;
        if (added.isEmpty && thumb.sourceWidth > _thumbMaxWidth) {
          initialStage = await decodeBoundedImage(
            bytes,
            maxWidth: _stageMaxWidth,
          );
        }
        final PhotoItem item = PhotoItem(
          path: stored ?? path,
          name: p.basename(path),
          image: initialStage ?? thumb.image,
          thumbnail: initialStage != null ? thumb.image : null,
          style: currentStyle.clone(),
          exif: exif,
          sourceWidth: thumb.sourceWidth,
          sourceHeight: thumb.sourceHeight,
        );
        item.managed = stored != null;
        added.add(item);
      } catch (_) {
        // Skip unreadable images; the UI reports the count that worked.
      }
      if (i % 2 == 1 && i + 1 < expanded.length) {
        await Future<void>.delayed(const Duration(milliseconds: 8));
      }
    }
    if (added.isEmpty) return 0;
    photos.addAll(added);
    selectedIndex = photos.length - added.length;
    if (added.first.hasStageImage) {
      _touchStageLru(added.first);
      _evictOverflowStageImages();
    }
    if (!syncAll) currentStyle.copyFrom(selectedPhoto!.style);
    if (currentStyle.mode == ComposeMode.collage) {
      _prefetchCollageStageImages();
    }
    notifyListeners();
    return added.length;
  }

  void selectPhoto(int index) {
    if (index < 0 || index >= photos.length) return;
    selectedIndex = index;
    if (!syncAll) {
      currentStyle.copyFrom(photos[index].style);
      CameraCatalog.pin(currentStyle.cameraId);
      if (!CameraCatalog.images.containsKey(currentStyle.cameraId)) {
        unawaited(CameraCatalog.loadOne(currentStyle.cameraId));
      }
    }
    unawaited(_ensureStageImage(photos[index]));
    notifyListeners();
  }

  void removePhoto(int index) {
    final RemovedPhotoEntry? entry = removePhotoUndoable(index);
    if (entry != null) finalizeRemovedPhoto(entry);
  }

  /// Removes the photo at [index] from the active library while keeping its
  /// textures and managed file alive until [finalizeRemovedPhoto] or
  /// [restoreRemovedPhoto] is invoked.
  RemovedPhotoEntry? removePhotoUndoable(int index) {
    if (index < 0 || index >= photos.length) return null;
    final int previousSelected = selectedIndex;
    final PhotoItem removed = photos.removeAt(index);
    _stageLru.remove(removed);
    _stageLoading.remove(removed);
    final Offset? savedCrop = currentStyle.collage.cellCropAlign.remove(
      removed.path,
    );
    for (final PhotoItem item in photos) {
      item.style.collage.cellCropAlign.remove(removed.path);
    }
    if (photos.isEmpty) {
      selectedIndex = -1;
    } else if (selectedIndex >= photos.length) {
      selectedIndex = photos.length - 1;
    } else if (index < selectedIndex) {
      selectedIndex -= 1;
    }
    if (!syncAll && selectedPhoto != null) {
      currentStyle.copyFrom(selectedPhoto!.style);
      CameraCatalog.pin(currentStyle.cameraId);
      if (!CameraCatalog.images.containsKey(currentStyle.cameraId)) {
        unawaited(CameraCatalog.loadOne(currentStyle.cameraId));
      }
    }
    if (selectedPhoto != null) {
      unawaited(_ensureStageImage(selectedPhoto!));
    }
    final RemovedPhotoEntry entry = RemovedPhotoEntry(
      photo: removed,
      index: index,
      previousSelectedIndex: previousSelected,
      cropAlign: savedCrop,
    );
    _pendingRemoved.add(entry);
    notifyListeners();
    return entry;
  }

  /// Restores a photo previously removed with [removePhotoUndoable].
  bool restoreRemovedPhoto(RemovedPhotoEntry entry) {
    if (_disposed || entry._settled || !_pendingRemoved.remove(entry)) {
      return false;
    }
    entry._settled = true;
    final int insertAt = entry.index.clamp(0, photos.length).toInt();
    photos.insert(insertAt, entry.photo);
    if (entry.cropAlign != null) {
      currentStyle.collage.cellCropAlign[entry.photo.path] = entry.cropAlign!;
      for (final PhotoItem item in photos) {
        item.style.collage.cellCropAlign[entry.photo.path] = entry.cropAlign!;
      }
    }
    if (syncAll) {
      entry.photo.style.copyFrom(currentStyle);
    }
    selectedIndex = entry.previousSelectedIndex.clamp(0, photos.length - 1).toInt();
    if (!syncAll && selectedPhoto != null) {
      currentStyle.copyFrom(selectedPhoto!.style);
    }
    if (entry.photo.hasStageImage) {
      _touchStageLru(entry.photo);
      _evictOverflowStageImages();
    } else if (selectedPhoto == entry.photo) {
      unawaited(_ensureStageImage(entry.photo));
    }
    notifyListeners();
    return true;
  }

  /// Permanently disposes textures and deletes the managed file for [entry].
  void finalizeRemovedPhoto(RemovedPhotoEntry entry) {
    if (entry._settled) return;
    entry._settled = true;
    _pendingRemoved.remove(entry);
    _store.deleteManagedFile(entry.photo);
    entry.photo.dispose();
  }

  void clearPhotos() {
    for (final RemovedPhotoEntry entry in _pendingRemoved.toList()) {
      finalizeRemovedPhoto(entry);
    }
    _stageLru.clear();
    _stageLoading.clear();
    currentStyle.collage.cellCropAlign.clear();
    for (final PhotoItem photo in photos) {
      _store.deleteManagedFile(photo);
      photo.dispose();
    }
    photos.clear();
    selectedIndex = -1;
    notifyListeners();
  }

  void setSyncAll(bool value) {
    if (syncAll == value) return;
    syncAll = value;
    if (value) {
      _copyStyleToAll();
    } else {
      _copyStyleToSelected();
    }
    notifyListeners();
  }

  void setCamera(String id) {
    final String resolved = CameraCatalog.find(id).id;
    currentStyle.cameraId = resolved;
    CameraCatalog.pin(resolved);
    if (!CameraCatalog.images.containsKey(resolved)) {
      unawaited(CameraCatalog.loadOne(resolved));
    }
    _commitStyle();
  }

  /// Records the bodies that actually made it onto disk, so 最近 only ever
  /// lists templates the user has produced a poster with.
  void _rememberExportedCameras(Iterable<String> ids) {
    final List<String> next = mergeRecentCameras(recentCameras.value, ids);
    if (next.length == recentCameras.value.length &&
        next.every((String id) => recentCameras.value.contains(id))) {
      return;
    }
    recentCameras.value = List<String>.unmodifiable(next);
  }

  void toggleFavoriteCamera(String id) {
    final String resolved = CameraCatalog.find(id).id;
    final List<String> next = favoriteCameras.value.toList();
    if (!next.remove(resolved)) next.insert(0, resolved);
    favoriteCameras.value = List<String>.unmodifiable(next);
    notifyListeners();
  }

  void setCameraScale(double value) {
    currentStyle.cameraScale = value;
    _commitStyle();
  }

  void setShowTitle(bool value) {
    currentStyle.showTitle = value;
    _commitStyle();
  }

  void setTitle(String value) {
    currentStyle.title = value;
    _commitStyle();
  }

  void setSubtitle(String value) {
    currentStyle.subtitle = value;
    _commitStyle();
  }

  void setTopColor(Color value) {
    currentStyle.topColor = value;
    _commitStyle();
  }

  void setScreenFit(ScreenFitMode value) {
    currentStyle.screenFit = value;
    _commitStyle();
  }

  void setScreenGlare(bool value) {
    currentStyle.screenGlare = value;
    _commitStyle();
  }

  void setComposeMode(ComposeMode value) {
    if (currentStyle.mode == value) return;
    currentStyle.mode = value;
    if (value == ComposeMode.collage) {
      _prefetchCollageStageImages();
    }
    _commitStyle();
  }

  void setWatermarkLayout(WatermarkLayout value) {
    if (currentStyle.watermark.layout == value) return;
    currentStyle.watermark.layout = value;
    _commitStyle();
  }

  void setWatermarkFont(WatermarkFont value) {
    if (currentStyle.watermark.font == value) return;
    currentStyle.watermark.font = value;
    _commitStyle();
  }

  void setWatermarkBgStyle(WatermarkBgStyle value) {
    currentStyle.watermark.bgStyle = value;
    _commitStyle();
  }

  void setWatermarkBgColor(Color value) {
    currentStyle.watermark.bgColor = value;
    _commitStyle();
  }

  void setWatermarkBgBlur(double value) {
    currentStyle.watermark.bgBlur = value;
    _commitStyle();
  }

  void setWatermarkAspect(WatermarkAspect value) {
    currentStyle.watermark.aspect = value;
    _commitStyle();
  }

  void setWatermarkPhotoWidthRatio(double value) {
    currentStyle.watermark.photoWidthRatio = value;
    _commitStyle();
  }

  void setWatermarkShowRadius(bool value) {
    currentStyle.watermark.showRadius = value;
    _commitStyle();
  }

  void setWatermarkCornerRadius(double value) {
    currentStyle.watermark.cornerRadius = value;
    _commitStyle();
  }

  void setWatermarkShowShadow(bool value) {
    currentStyle.watermark.showShadow = value;
    _commitStyle();
  }

  void setWatermarkShadowBlur(double value) {
    currentStyle.watermark.shadowBlur = value;
    _commitStyle();
  }

  void setWatermarkFieldEnabled(WatermarkField field, bool enabled) {
    if (enabled) {
      currentStyle.watermark.enabledFields.add(field);
    } else {
      currentStyle.watermark.enabledFields.remove(field);
    }
    _commitStyle();
  }

  void moveWatermarkField(WatermarkField field, int delta) {
    final List<WatermarkField> order = currentStyle.watermark.fieldOrder;
    final int idx = order.indexOf(field);
    if (idx < 0) return;
    final int target = idx + delta;
    if (target < 0 || target >= order.length) return;
    final WatermarkField item = order.removeAt(idx);
    order.insert(target, item);
    _commitStyle();
  }

  void setWatermarkCustomText(String value) {
    currentStyle.watermark.customText = value;
    _commitStyle();
  }

  /// Sets or clears a manual per-photo EXIF display override for [field] on
  /// [selectedPhoto]. Passing null or whitespace restores the auto-detected EXIF.
  void setSelectedPhotoExifOverride(WatermarkField field, String? value) {
    final PhotoItem? photo = selectedPhoto;
    if (photo == null || field == WatermarkField.custom) return;
    final String trimmed = (value ?? '').trim();
    final String? normalized = trimmed.isEmpty
        ? null
        : (trimmed.length > 120 ? trimmed.substring(0, 120) : trimmed);
    final PhotoExif next = switch (field) {
      WatermarkField.model => photo.exif.copyWith(
        customModel: normalized,
        clearCustomModel: normalized == null,
      ),
      WatermarkField.params => photo.exif.copyWith(
        customParams: normalized,
        clearCustomParams: normalized == null,
      ),
      WatermarkField.lens => photo.exif.copyWith(
        customLens: normalized,
        clearCustomLens: normalized == null,
      ),
      WatermarkField.date => photo.exif.copyWith(
        customDate: normalized,
        clearCustomDate: normalized == null,
      ),
      WatermarkField.custom => photo.exif,
    };
    if (next == photo.exif) return;
    photo.exif = next;
    notifyListeners();
  }

  void clearSelectedPhotoExifOverride(WatermarkField field) {
    setSelectedPhotoExifOverride(field, null);
  }

  void setWatermarkTextColor(Color? value) {
    currentStyle.watermark.textColor = value;
    _commitStyle();
  }

  void setWatermarkUse35mmFocal(bool value) {
    currentStyle.watermark.use35mmFocal = value;
    _commitStyle();
  }

  void setWatermarkTextScale(double value) {
    currentStyle.watermark.textScale = value;
    _commitStyle();
  }

  void setWatermarkBold(bool value) {
    currentStyle.watermark.bold = value;
    _commitStyle();
  }

  void setWatermarkItalic(bool value) {
    currentStyle.watermark.italic = value;
    _commitStyle();
  }

  List<PhotoItem> get collagePhotos {
    final List<PhotoItem> selected = photos
        .where((PhotoItem item) => item.exportSelected)
        .toList(growable: false);
    return selected.isNotEmpty ? selected : List<PhotoItem>.from(photos);
  }

  void toggleCollagePhoto(int index) {
    if (index < 0 || index >= photos.length) return;
    final PhotoItem target = photos[index];
    if (target.exportSelected) {
      final int activeCount = photos
          .where((PhotoItem p) => p.exportSelected)
          .length;
      if (activeCount <= 1) return;
      target.exportSelected = false;
    } else {
      target.exportSelected = true;
    }
    notifyListeners();
  }

  /// Reorders photos from a drag-and-drop list using Flutter's
  /// [ReorderableListView.onReorderItem] index convention (where [newIndex] is
  /// already adjusted for removing [oldIndex]).
  void reorderPhoto(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= photos.length) return;
    final int target = newIndex.clamp(0, photos.length - 1).toInt();
    if (target == oldIndex) return;
    final PhotoItem? active = selectedPhoto;
    final PhotoItem moved = photos.removeAt(oldIndex);
    photos.insert(target, moved);
    if (active != null) {
      selectedIndex = photos.indexOf(active);
    }
    notifyListeners();
  }

  void setCollageTemplate(CollageTemplate template) {
    applyCollageTemplateDefaults(currentStyle.collage, template);
    if (!template.isSlice) {
      _prefetchCollageStageImages();
    }
    _commitStyle();
  }

  void setCollageAspect(CollageAspect aspect) {
    currentStyle.collage.aspect = aspect;
    _commitStyle();
  }

  void setCollageBgColor(Color color) {
    currentStyle.collage.bgColor = color;
    _commitStyle();
  }

  void setCollageOuterPadding(double value) {
    currentStyle.collage.outerPadding = value;
    _commitStyle();
  }

  void setCollageSpacing(double value) {
    currentStyle.collage.spacing = value;
    _commitStyle();
  }

  void setCollageCornerRadius(double value) {
    currentStyle.collage.cornerRadius = value;
    _commitStyle();
  }

  void setCollageShowHeader(bool value) {
    currentStyle.collage.showHeader = value;
    _commitStyle();
  }

  void setCollageHeaderTitle(String value) {
    currentStyle.collage.headerTitle = value;
    _commitStyle();
  }

  void setCollageShowNumbers(bool value) {
    currentStyle.collage.showNumbers = value;
    _commitStyle();
  }

  void setCollageShowBeforeAfterLabels(bool value) {
    currentStyle.collage.showBeforeAfterLabels = value;
    _commitStyle();
  }

  void setCollageBeforeLabel(String value) {
    currentStyle.collage.beforeLabel = value;
    _commitStyle();
  }

  void setCollageAfterLabel(String value) {
    currentStyle.collage.afterLabel = value;
    _commitStyle();
  }

  void setCollageCellCropAlign(String photoPath, Offset align) {
    final bool hadCustomBefore = currentStyle.collage.hasCustomCropAlign;
    final double dx = align.dx.clamp(-1.0, 1.0).toDouble();
    final double dy = align.dy.clamp(-1.0, 1.0).toDouble();
    final bool cleared = dx.abs() <= 0.001 && dy.abs() <= 0.001;
    if (cleared) {
      if (currentStyle.collage.cellCropAlign.remove(photoPath) == null) return;
    } else {
      final Offset next = Offset(dx, dy);
      if (currentStyle.collage.cellCropAlign[photoPath] == next) return;
      currentStyle.collage.cellCropAlign[photoPath] = next;
    }
    // Lightweight in-place sync to avoid cloning full StyleSettings graphs on
    // every pointer-move tick while dragging crop focus.
    if (syncAll) {
      for (final PhotoItem photo in photos) {
        if (cleared) {
          photo.style.collage.cellCropAlign.remove(photoPath);
        } else {
          photo.style.collage.cellCropAlign[photoPath] = Offset(dx, dy);
        }
      }
    } else {
      final PhotoItem? active = selectedPhoto;
      if (active != null) {
        if (cleared) {
          active.style.collage.cellCropAlign.remove(photoPath);
        } else {
          active.style.collage.cellCropAlign[photoPath] = Offset(dx, dy);
        }
      }
    }
    stageRevision.value++;
    if (hadCustomBefore != currentStyle.collage.hasCustomCropAlign) {
      notifyListeners();
    } else {
      _scheduleSave();
    }
  }

  void resetCollageCropAligns() {
    if (currentStyle.collage.cellCropAlign.isEmpty) return;
    currentStyle.collage.cellCropAlign.clear();
    _commitStyle();
  }

  void resetStyle() {
    final ComposeMode activeMode = currentStyle.mode;
    currentStyle = StyleSettings(mode: activeMode);
    _commitStyle();
  }

  void _copyStyleToAll() {
    for (final PhotoItem photo in photos) {
      photo.style.copyFrom(currentStyle);
    }
  }

  void _copyStyleToSelected() {
    final PhotoItem? photo = selectedPhoto;
    if (photo != null) photo.style.copyFrom(currentStyle);
  }

  void _commitStyle() {
    currentStyle.clamp();
    if (syncAll) {
      _copyStyleToAll();
    } else {
      _copyStyleToSelected();
    }
    notifyListeners();
  }

  Future<String> defaultExportFolder() async {
    return platform.defaultExportFolder();
  }

  Future<ExportResult> export(ExportOptions options) async {
    if (busy) {
      return ExportResult(
        files: const <String>[],
        folder: options.folder,
        errors: const <String>['export already in progress'],
      );
    }
    if (currentStyle.mode == ComposeMode.collage) {
      return _exportCollage(options);
    }
    busy = true;
    _exportCancelRequested = false;
    progress = const ExportProgress(total: 0);
    _notifyTransient();

    try {
      final List<ExportJob> jobs = <ExportJob>[];
      if (options.scope == ExportScope.current) {
        final PhotoItem? photo = selectedPhoto;
        if (photo != null) {
          jobs.add(ExportJob(photo, currentStyle.clone()));
        }
      } else {
        for (final PhotoItem photo in photos) {
          if (options.scope == ExportScope.selected && !photo.exportSelected) {
            continue;
          }
          jobs.add(ExportJob(photo, photo.style.clone()));
        }
      }

      final ({ExportResult result, List<String> exportedCameras}) outcome =
          await _exporter.exportBatch(
            jobs: jobs,
            options: options,
            isCancelled: () => _exportCancelRequested,
            onProgress: (ExportProgress next) {
              progress = next;
              _notifyTransient();
            },
          );
      _rememberExportedCameras(outcome.exportedCameras);
      return outcome.result;
    } finally {
      busy = false;
      _exportCancelRequested = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<ExportResult> _exportCollage(ExportOptions options) async {
    final bool isSlice = currentStyle.collage.template.isSlice;
    final List<PhotoItem> items = isSlice
        ? <PhotoItem>[?selectedPhoto]
        : collagePhotos;
    busy = true;
    _exportCancelRequested = false;
    progress = ExportProgress(
      done: 0,
      total: isSlice ? currentStyle.collage.template.sliceCount : 1,
    );
    _notifyTransient();

    try {
      return await _exporter.exportCollage(
        items: items,
        settings: currentStyle.collage,
        options: options,
        isCancelled: () => _exportCancelRequested,
        onProgress: (ExportProgress next) {
          progress = next;
        },
      );
    } finally {
      busy = false;
      _exportCancelRequested = false;
      if (!_disposed) _notifyTransient();
    }
  }

  Future<void> shareFiles(List<String> files) async {
    if (!platform.supportsShare || files.isEmpty) return;
    await platform.shareFiles(
      files,
      subject: 'GearLab',
      text: 'GearLab',
    );
  }

  /// Lets the user choose a different export folder. Returns true when a new
  /// folder was selected. No-op on gallery platforms (Android).
  Future<bool> chooseExportFolder({String? dialogTitle}) async {
    if (platform.usesGallery) return false;
    final String? picked;
    try {
      picked = await platform.pickExportFolder(
        initialDirectory: exportFolder.isEmpty ? null : exportFolder,
        dialogTitle: dialogTitle,
      );
    } catch (_) {
      // A failed picker must not crash the export dialog.
      return false;
    }
    if (picked == null || picked.isEmpty) return false;
    exportFolder = picked;
    notifyListeners();
    return true;
  }

  /// Opens the folder a given export was written to.
  Future<bool> openExportFolder(String folder) {
    return platform.openFolder(folder);
  }

  /// Opens an external HTTP(S) URL in the OS default browser.
  Future<bool> openExternalUrl(String url) {
    return platform.openUrl(url);
  }

  static bool _isSupportedImage(String path) {
    final String ext = p.extension(path).toLowerCase();
    return const <String>{
      '.jpg',
      '.jpeg',
      '.png',
      '.webp',
      '.bmp',
      '.tif',
      '.tiff',
    }.contains(ext);
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _store.writeStateSync(_stateToJson());
    for (final RemovedPhotoEntry entry in _pendingRemoved.toList()) {
      finalizeRemovedPhoto(entry);
    }
    _stageLru.clear();
    _stageLoading.clear();
    for (final PhotoItem photo in photos) {
      photo.dispose();
    }
    exportProgress.dispose();
    stageRevision.dispose();
    preferences.dispose();
    recentCameras.dispose();
    favoriteCameras.dispose();
    super.dispose();
  }
}
