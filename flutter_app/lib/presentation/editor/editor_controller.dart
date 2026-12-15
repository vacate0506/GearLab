import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../app/app_preferences.dart';
import '../../domain/app_update.dart';
import '../../domain/canvas_utils.dart';
import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/exif_metadata.dart';
import '../../domain/models.dart';
import '../../platform/app_platform.dart';
import 'export_service.dart';
import 'recent_cameras.dart';
import 'workspace_store.dart';

/// Phase of an active workspace photo import batch.
enum ImportPhase { reading, processing }

/// Outcome of picking a custom camera backdrop image.
enum CameraBgPickResult { picked, cancelled, invalidImage }

/// Immutable progress snapshot emitted during photo import so the UI can
/// present a single continuous darkroom progress card across MediaStore copy
/// and EXIF/thumbnail decoding.
@immutable
class ImportProgress {
  const ImportProgress({
    required this.phase,
    required this.done,
    required this.total,
    this.currentFile = '',
    this.previewThumb,
    this.hasMotion = false,
    this.cancelling = false,
  });

  final ImportPhase phase;
  final int done;
  final int total;
  final String currentFile;
  final Uint8List? previewThumb;
  final bool hasMotion;
  final bool cancelling;

  double? get value => (phase == ImportPhase.reading || total <= 0)
      ? null
      : (done / total).clamp(0.0, 1.0);

  ImportProgress copyWith({
    ImportPhase? phase,
    int? done,
    int? total,
    String? currentFile,
    Uint8List? previewThumb,
    bool? hasMotion,
    bool? cancelling,
  }) {
    return ImportProgress(
      phase: phase ?? this.phase,
      done: done ?? this.done,
      total: total ?? this.total,
      currentFile: currentFile ?? this.currentFile,
      previewThumb: previewThumb ?? this.previewThumb,
      hasMotion: hasMotion ?? this.hasMotion,
      cancelling: cancelling ?? this.cancelling,
    );
  }
}

/// Snapshot of a photo removed via the UI so an Undo Snackbar can restore it
/// intact before its GPU textures and managed file are released.
class RemovedPhotoEntry {
  RemovedPhotoEntry({
    required this.photo,
    required this.index,
    required this.previousSelectedIndex,
    required this.previousCollageStartIndex,
    required this.previousCollageManualSelection,
    required this.cropAlign,
  });

  final PhotoItem photo;
  final int index;
  final int previousSelectedIndex;
  final int previousCollageStartIndex;
  final bool previousCollageManualSelection;
  final Offset? cropAlign;
  bool _settled = false;
}

/// Result returned by [GearLabController.toggleCollagePhoto] so the UI can
/// announce slot limits instead of failing silently.
enum CollageToggleResult { toggled, slotLimitReached, minOneRequired }

/// Snapshot of workspace styles captured before a discrete style edit, scoped
/// Reset, or Sync All ON so Undo / Redo (`Ctrl+Z` / `Cmd+Z`) can restore the
/// exact prior state.
class StyleUndoSnapshot {
  StyleUndoSnapshot({
    required this.syncAll,
    required this.currentStyle,
    required this.photoStyles,
    Map<PhotoItem, PhotoExif>? photoExifs,
  }) : photoExifs = photoExifs ?? const <PhotoItem, PhotoExif>{};

  final bool syncAll;
  final StyleSettings currentStyle;
  final Map<PhotoItem, StyleSettings> photoStyles;
  final Map<PhotoItem, PhotoExif> photoExifs;
  bool _restored = false;
}

class GearLabController extends ChangeNotifier {
  GearLabController(
    this.platform, {
    Future<AppUpdateResult> Function()? updateChecker,
    DateTime Function()? clock,
  }) : _store = WorkspaceStore(platform),
       _exporter = ExportService(platform),
       _updateChecker = updateChecker ?? checkForAppUpdate,
       _clock = clock ?? DateTime.now {
    platform.setMotionPreviewCompletedListener(_handleMotionPreviewCompleted);
  }

  void _handleMotionPreviewCompleted() {
    if (_disposed || !isMotionPreviewPlaying) return;
    motionPreview.value = const MotionPreviewSession();
  }

  final AppPlatform platform;
  final WorkspaceStore _store;
  final ExportService _exporter;
  final Future<AppUpdateResult> Function() _updateChecker;
  final DateTime Function() _clock;

  final List<PhotoItem> photos = <PhotoItem>[];
  int selectedIndex = -1;
  int _collageStartIndex = 0;
  bool _collageManualSelection = false;
  bool syncAll = true;
  bool busy = false;

  /// Transient export progress updates isolated from full workspace persistence.
  final ValueNotifier<ExportProgress> exportProgress =
      ValueNotifier<ExportProgress>(const ExportProgress());

  /// Transient photo-import progress isolated from full workspace persistence.
  final ValueNotifier<ImportProgress?> importProgress =
      ValueNotifier<ImportProgress?>(null);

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
  bool exportPreserveMotion = true;
  bool exportKeepMotionAudio = false;

  /// Active native SurfaceTexture preview session for Android Collage Live
  /// Photos (empty when preview playback is stopped).
  final ValueNotifier<MotionPreviewSession> motionPreview =
      ValueNotifier<MotionPreviewSession>(const MotionPreviewSession());

  bool get isMotionPreviewPlaying => !motionPreview.value.isEmpty;

  /// True while live preview textures are actively playing OR while native
  /// preview priming is still in flight.
  bool get isMotionPreviewActive =>
      isMotionPreviewPlaying || _startingMotionPreview;

  static const Set<int> kValidExportWidths = <int>{1440, 2160, 4096};

  void saveExportSettings({
    required int width,
    required int quality,
    ExportScope? scope,
    bool? preserveMotionPhoto,
    bool? keepMotionAudio,
  }) {
    exportWidth = kValidExportWidths.contains(width) ? width : 2160;
    exportQuality = quality.clamp(60, 100);
    if (scope != null) exportScope = scope;
    if (preserveMotionPhoto != null) exportPreserveMotion = preserveMotionPhoto;
    if (keepMotionAudio != null) exportKeepMotionAudio = keepMotionAudio;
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

  /// User-imported local `.ttf` / `.otf` fonts persisted in managed storage.
  final ValueNotifier<List<CustomFontEntry>> customFonts =
      ValueNotifier<List<CustomFontEntry>>(const <CustomFontEntry>[]);
  final Set<String> _loadedCustomFontFamilies = <String>{};

  /// User-uploaded custom camera body templates persisted in managed storage.
  final ValueNotifier<List<CustomCameraTemplate>> customCameras =
      ValueNotifier<List<CustomCameraTemplate>>(const <CustomCameraTemplate>[]);
  int _customCameraSeq = 0;

  /// True while the stage photo eyedropper is active for sampling camera bg color.
  final ValueNotifier<bool> eyedropperActive = ValueNotifier<bool>(false);

  /// True when the post-install / post-upgrade release-notes & Star dialog
  /// should be presented once the UI is ready.
  final ValueNotifier<bool> pendingReleasePrompt = ValueNotifier<bool>(false);

  /// Non-null when the daily background update check discovers a newer
  /// GitHub Release that the user has not dismissed.
  final ValueNotifier<AppUpdateResult?> availableUpdate =
      ValueNotifier<AppUpdateResult?>(null);

  String? _lastSeenVersion;
  bool _releasePromptIsFirstLaunch = false;
  bool _hasClickedGitHubStar = false;
  int? _lastUpdateCheckMs;
  String? _dismissedUpdateVersion;
  Timer? _autoUpdateTimer;
  bool _startupPromptsScheduled = false;
  bool _silentUpdateCheckInFlight = false;
  bool _userPickedCamera = false;
  final Set<String> _dismissedExifSuggestions = <String>{};

  static const int _kMaxStyleUndoSteps = 20;
  static const int _kUndoCoalesceWindowMs = 1500;
  final List<StyleUndoSnapshot> _styleUndoStack = <StyleUndoSnapshot>[];
  final List<StyleUndoSnapshot> _styleRedoStack = <StyleUndoSnapshot>[];
  StyleUndoSnapshot? _preTransientSnapshot;
  Color? _transientTopColorOrigin;
  String? _lastUndoCoalesceKey;
  int _lastUndoEpochMs = 0;

  bool get hasClickedGitHubStar => _hasClickedGitHubStar;
  bool get isFirstLaunchReleasePrompt => _releasePromptIsFirstLaunch;
  @visibleForTesting
  String? get lastSeenVersion => _lastSeenVersion;
  @visibleForTesting
  String? get dismissedUpdateVersion => _dismissedUpdateVersion;
  bool get canUndoStyle => _styleUndoStack.isNotEmpty;
  bool get canRedoStyle => _styleRedoStack.isNotEmpty;
  bool isTopStyleUndo(Object token) =>
      _styleUndoStack.isNotEmpty && identical(_styleUndoStack.last, token);

  /// Looks up a persisted user-uploaded custom camera template by [id].
  CustomCameraTemplate? findCustomCamera(String id) {
    for (final CustomCameraTemplate entry in customCameras.value) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  ui.Image? _cameraBgImage;
  String _cameraBgLoadedPath = '';
  int _cameraBgLoadSeq = 0;

  ui.Image? get cameraBgImage =>
      currentStyle.cameraBgImagePath.isNotEmpty &&
          _cameraBgLoadedPath == currentStyle.cameraBgImagePath
      ? _cameraBgImage
      : null;

  Timer? _saveTimer;
  bool _restoring = false;
  bool _disposed = false;
  bool _exportCancelRequested = false;
  bool _importing = false;
  bool _importCancelRequested = false;
  bool _lastImportCancelled = false;
  bool _startingMotionPreview = false;
  int _motionPreviewSeq = 0;

  static const int _thumbMaxWidth = 320;
  int get _stageMaxWidth => platform.isAndroid ? 1280 : 1600;
  int get _stageCacheLimit => platform.isAndroid ? 6 : 12;

  /// Least-recently-used list of photos currently holding a stage-resolution
  /// GPU texture (`PhotoItem.hasStageImage == true`), oldest at index 0.
  final List<PhotoItem> _stageLru = <PhotoItem>[];
  final Set<PhotoItem> _stageLoading = <PhotoItem>{};
  final Set<PhotoItem> _motionProbing = <PhotoItem>{};
  final Set<RemovedPhotoEntry> _pendingRemoved = <RemovedPhotoEntry>{};

  @visibleForTesting
  int get residentStageImageCount =>
      photos.where((PhotoItem item) => item.hasStageImage).length;

  bool get exportCancelling => _exportCancelRequested;
  bool get importing => _importing;
  bool get lastImportCancelled => _lastImportCancelled;

  /// Signals an in-flight photo import batch to cancel cooperatively and roll
  /// back any uncommitted files cleanly.
  void cancelImport() {
    if (!_importing || _importCancelRequested) return;
    _importCancelRequested = true;
    final ImportProgress? current = importProgress.value;
    if (current != null && !_disposed) {
      importProgress.value = current.copyWith(cancelling: true);
    }
    if (platform.supportsInAppGallery) {
      unawaited(platform.cancelGalleryMaterialize());
    }
    _notifyTransient();
  }

  /// Signals an in-flight export batch to stop cleanly at the next checkpoint.
  void cancelExport() {
    if (!busy || _exportCancelRequested) return;
    _exportCancelRequested = true;
    if (platform.supportsMotionPhoto) {
      unawaited(platform.cancelMotionCompose());
    }
    _notifyTransient();
  }

  void _pinAndLoadCamera(String id) {
    CameraCatalog.pin(id);
    if (!CameraCatalog.images.containsKey(id)) {
      unawaited(CameraCatalog.loadOne(id, onlyIfPinned: true));
    }
  }

  Future<void> _deleteFileBestEffort(String path) async {
    try {
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best-effort temp/orphan cleanup.
    }
  }

  void _mutateStyle(
    void Function(StyleSettings s) fn, {
    bool cancelEyedropper = true,
  }) {
    _recordStyleUndo(cancelEyedropper: cancelEyedropper);
    fn(currentStyle);
    _commitStyle();
  }

  CameraTemplate get template => CameraCatalog.find(currentStyle.cameraId);

  PhotoItem? get selectedPhoto =>
      selectedIndex >= 0 && selectedIndex < photos.length
      ? photos[selectedIndex]
      : null;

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
    if (currentStyle.cameraBgStyle == CameraBgStyle.image &&
        currentStyle.cameraBgImagePath.isNotEmpty) {
      unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
    }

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
    _flushTransientStyleIfDirty(notify: false);
    await _store.writeState(_stateToJson);
  }

  /// Synchronously flushes workspace state when the OS is terminating the app.
  void flushStateSync() {
    _saveTimer?.cancel();
    if (_restoring || _disposed) return;
    _flushTransientStyleIfDirty(notify: false);
    _store.writeStateSync(_stateToJson());
  }

  Map<String, dynamic> _stateToJson() {
    StyleSettings persistedStyle = _transientFontOrigin == null
        ? currentStyle
        : _styleWithOriginFont(currentStyle.clone());
    if (_transientTopColorOrigin != null) {
      if (identical(persistedStyle, currentStyle)) {
        persistedStyle = currentStyle.clone();
      }
      persistedStyle.topColor = _transientTopColorOrigin!;
    }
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
      'exportPreserveMotion': exportPreserveMotion,
      'exportKeepMotionAudio': exportKeepMotionAudio,
      if (_lastSeenVersion != null && _lastSeenVersion!.isNotEmpty)
        'lastSeenVersion': _lastSeenVersion,
      if (_hasClickedGitHubStar) 'hasClickedGitHubStar': true,
      if (_lastUpdateCheckMs != null) 'lastUpdateCheckMs': _lastUpdateCheckMs,
      if (_dismissedUpdateVersion != null &&
          _dismissedUpdateVersion!.isNotEmpty)
        'dismissedUpdateVersion': _dismissedUpdateVersion,
      if (customFonts.value.isNotEmpty)
        'customFonts': WorkspaceStore.customFontsToJson(customFonts.value),
      if (customCameras.value.isNotEmpty)
        'customCameras': WorkspaceStore.customCamerasToJson(
          customCameras.value,
        ),
      'currentStyle': WorkspaceStore.styleToJson(persistedStyle),
      'photos': photos
          .map(
            (PhotoItem photo) => <String, dynamic>{
              'path': photo.path,
              'name': photo.name,
              'managed': photo.managed,
              'exif': photo.exif.toJson(),
              if (photo.motionPhoto != null)
                'motionPhoto': WorkspaceStore.motionPhotoToJson(
                  photo.motionPhoto!,
                ),
              if (photo.motionChecked) 'motionChecked': true,
              'style': WorkspaceStore.styleToJson(
                (!syncAll &&
                        identical(photo, selectedPhoto) &&
                        _transientTopColorOrigin != null)
                    ? (photo.style.clone()
                        ..topColor = _transientTopColorOrigin!)
                    : photo.style,
              ),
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

  static const Duration kStartupUpdateCheckDelay = Duration(seconds: 2);

  /// Triggers first-launch / post-upgrade release-notes prompt and schedules
  /// the once-per-day silent GitHub Releases update check on first app open.
  void scheduleStartupPrompts({
    Duration updateDelay = kStartupUpdateCheckDelay,
  }) {
    if (_disposed) return;
    _startupPromptsScheduled = true;
    if (shouldShowReleaseNotesPrompt(lastSeenVersion: _lastSeenVersion)) {
      _releasePromptIsFirstLaunch =
          _lastSeenVersion == null || _lastSeenVersion!.isEmpty;
      pendingReleasePrompt.value = true;
    }
    scheduleDailyUpdateCheck(updateDelay: updateDelay);
  }

  /// Schedules a silent update check if GearLab has not yet checked on today's
  /// local calendar date (covering both cold launches and next-day resumes).
  void scheduleDailyUpdateCheck({
    Duration updateDelay = kStartupUpdateCheckDelay,
  }) {
    if (_disposed || !_startupPromptsScheduled) return;
    if ((_autoUpdateTimer?.isActive ?? false) || _silentUpdateCheckInFlight) {
      return;
    }
    if (!shouldRunAutoUpdateCheck(
      lastCheckEpochMs: _lastUpdateCheckMs,
      now: _clock(),
    )) {
      return;
    }
    _autoUpdateTimer?.cancel();
    if (updateDelay <= Duration.zero) {
      unawaited(_runSilentUpdateCheck());
    } else {
      _autoUpdateTimer = Timer(updateDelay, () {
        unawaited(_runSilentUpdateCheck());
      });
    }
  }

  Future<void> _runSilentUpdateCheck() async {
    if (_disposed || _silentUpdateCheckInFlight) return;
    _silentUpdateCheckInFlight = true;
    try {
      _lastUpdateCheckMs = _clock().millisecondsSinceEpoch;
      _scheduleSave();
      final AppUpdateResult result = await _updateChecker();
      if (_disposed) return;
      if (shouldNotifyAvailableUpdate(
        result,
        dismissedVersion: _dismissedUpdateVersion,
      )) {
        availableUpdate.value = result;
      }
    } finally {
      _silentUpdateCheckInFlight = false;
    }
  }

  /// Records that the user saw (or acted on) the current version's release
  /// notes / GitHub Star prompt so it never shows twice for the same version.
  void markReleasePromptSeen({bool clickedStar = false}) {
    if (_disposed) return;
    _lastSeenVersion = kAppVersion;
    if (clickedStar) {
      _hasClickedGitHubStar = true;
    }
    pendingReleasePrompt.value = false;
    notifyListeners();
  }

  /// Dismisses the background update notification. When [ignoreVersion] is
  /// true, persists the version so the user is not reminded again until a newer
  /// version is released.
  void dismissAvailableUpdate({bool ignoreVersion = false}) {
    if (_disposed) return;
    final String? latest = availableUpdate.value?.latestVersion;
    if (ignoreVersion && latest != null && latest.isNotEmpty) {
      _dismissedUpdateVersion = latest;
      _scheduleSave();
    }
    availableUpdate.value = null;
  }

  /// Runs an explicit user-initiated update check from Settings, bypassing the
  /// daily automatic throttle and refreshing the saved check timestamp.
  Future<AppUpdateResult> checkUpdateManually() async {
    final AppUpdateResult result = await _updateChecker();
    if (!_disposed) {
      _lastUpdateCheckMs = _clock().millisecondsSinceEpoch;
      if (result.status == AppUpdateStatus.upToDate) {
        availableUpdate.value = null;
      }
      _scheduleSave();
    }
    return result;
  }

  Future<({List<dynamic> rawPhotos, int savedIndex})> _restoreMetadata() async {
    _restoring = true;
    List<dynamic> rawPhotos = const <dynamic>[];
    int savedIndex = -1;
    try {
      final Map<String, dynamic>? state = await _store.readState();
      if (state == null) {
        customCameras.value = const <CustomCameraTemplate>[];
        CameraCatalog.setCustomTemplates(const <CameraTemplate>[]);
        return (rawPhotos: rawPhotos, savedIndex: savedIndex);
      }
      preferences.value = AppPreferences.fromJson(state['preferences']);
      final List<CustomCameraTemplate> savedCustomCameras =
          WorkspaceStore.customCamerasFromJson(state['customCameras']);
      final List<CustomCameraTemplate> validCameras = <CustomCameraTemplate>[];
      for (final CustomCameraTemplate entry in savedCustomCameras) {
        if (await File(entry.filePath).exists()) {
          validCameras.add(entry);
        }
      }
      customCameras.value = List<CustomCameraTemplate>.unmodifiable(
        validCameras,
      );
      CameraCatalog.setCustomTemplates(
        validCameras
            .map((CustomCameraTemplate t) => t.toCameraTemplate())
            .toList(growable: false),
      );
      recentCameras.value = WorkspaceStore.cameraIdsFrom(state['recentCameras'])
          .take(kRecentCameraLimit)
          .toList(growable: false);
      favoriteCameras.value = WorkspaceStore.cameraIdsFrom(
        state['favoriteCameras'],
      );
      final List<CustomFontEntry> savedFonts =
          WorkspaceStore.customFontsFromJson(state['customFonts']);
      if (savedFonts.isNotEmpty) {
        final List<CustomFontEntry> validFonts = <CustomFontEntry>[];
        for (final CustomFontEntry entry in savedFonts) {
          if (await _registerCustomFont(entry)) {
            validFonts.add(entry);
          }
        }
        customFonts.value = List<CustomFontEntry>.unmodifiable(validFonts);
      }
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
      if (state['exportPreserveMotion'] is bool) {
        exportPreserveMotion = state['exportPreserveMotion'] as bool;
      }
      if (state['exportKeepMotionAudio'] is bool) {
        exportKeepMotionAudio = state['exportKeepMotionAudio'] as bool;
      }
      if (state['lastSeenVersion'] is String) {
        final String v = (state['lastSeenVersion'] as String).trim();
        if (v.isNotEmpty) _lastSeenVersion = v;
      }
      if (state['hasClickedGitHubStar'] is bool) {
        _hasClickedGitHubStar = state['hasClickedGitHubStar'] as bool;
      }
      if (state['lastUpdateCheckMs'] is num) {
        _lastUpdateCheckMs = (state['lastUpdateCheckMs'] as num).toInt();
      }
      if (state['dismissedUpdateVersion'] is String) {
        final String v = (state['dismissedUpdateVersion'] as String).trim();
        if (v.isNotEmpty) _dismissedUpdateVersion = v;
      }
      currentStyle = WorkspaceStore.styleFromJson(state['currentStyle']);
      _sanitizeStyleCustomFonts(currentStyle);
      if (currentStyle.cameraId != CameraCatalog.all.first.id) {
        _userPickedCamera = true;
      }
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
      _collageStartIndex = 0;
      _collageManualSelection = false;
      for (int i = 0; i < rawPhotos.length; i++) {
        final dynamic rawPhoto = rawPhotos[i];
        if (rawPhoto is! Map) continue;
        final String? path = rawPhoto['path'] as String?;
        if (path == null || !await File(path).exists()) continue;
        try {
          final ({ui.Image image, int sourceWidth, int sourceHeight}) thumb =
              await decodeImageFileWithInfo(path, maxWidth: _thumbMaxWidth);
          final PhotoExif restoredExif = rawPhoto['exif'] is Map
              ? PhotoExif.fromJson(rawPhoto['exif'])
              : await extractPhotoExifFromFile(path);
          final StyleSettings restoredStyle = syncAll
              ? currentStyle.clone()
              : (WorkspaceStore.styleFromJson(rawPhoto['style'])
                  ..mode = currentStyle.mode);
          _sanitizeStyleCustomFonts(restoredStyle);
          MotionPhotoData? restoredMotion = WorkspaceStore.motionPhotoFromJson(
            rawPhoto['motionPhoto'],
          );
          if (restoredMotion != null &&
              !await File(restoredMotion.videoPath).exists()) {
            restoredMotion = null;
          }
          final PhotoItem photo = PhotoItem(
            path: path,
            name: rawPhoto['name'] is String
                ? rawPhoto['name'] as String
                : p.basename(path),
            image: thumb.image,
            style: restoredStyle,
            exif: restoredExif,
            motionPhoto: restoredMotion,
            motionChecked:
                restoredMotion != null || rawPhoto['motionChecked'] == true,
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
            await Future<void>.delayed(Duration.zero);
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
      _pinAndLoadCamera(currentStyle.cameraId);
      if (selectedPhoto != null) await _ensureStageImage(selectedPhoto!);
      if (currentStyle.mode == ComposeMode.collage &&
          !currentStyle.collage.template.isSlice) {
        _prefetchCollageStageImages();
      }
      if (currentStyle.mode == ComposeMode.collage) {
        unawaited(_ensureCollageMotionExtracted());
      }
      restoreSucceeded = true;
    } catch (_) {
      // Ignore unexpected restore errors so startup never stalls.
    } finally {
      _restoring = false;
      notifyListeners();
      if (restoreSucceeded) {
        final Set<String> activeBackgroundPaths = <String>{
          if (currentStyle.cameraBgImagePath.isNotEmpty)
            currentStyle.cameraBgImagePath,
          for (final PhotoItem item in photos)
            if (item.style.cameraBgImagePath.isNotEmpty)
              item.style.cameraBgImagePath,
        };
        unawaited(
          _store.cleanupOrphanPhotos(
            photos.map((PhotoItem item) => item.path).toSet(),
            activeMotionPaths: photos
                .map((PhotoItem item) => item.motionPhoto?.videoPath)
                .whereType<String>()
                .toSet(),
            activeFontPaths: customFonts.value
                .map((CustomFontEntry entry) => entry.path)
                .toSet(),
            activeBackgroundPaths: activeBackgroundPaths,
            activeCustomCameraPaths: customCameras.value
                .map((CustomCameraTemplate entry) => entry.filePath)
                .toSet(),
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
      final ui.Image stageImg = await decodeBoundedImageFile(
        photo.path,
        maxWidth: _stageMaxWidth,
      );
      if (_disposed || !photos.contains(photo)) {
        stageImg.dispose();
        return;
      }
      photo.attachStageImage(stageImg);
      _touchStageLru(photo);
      if (!_disposed) {
        stageRevision.value++;
      }
      _evictOverflowStageImages();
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

  /// Materializes MediaStore [assets] and imports them into the workspace as a
  /// single continuous, cooperatively cancellable operation.
  Future<int> importGallerySelection(
    List<GalleryAsset> assets, {
    Uint8List? previewThumb,
  }) async {
    if (assets.isEmpty || _importing || busy) return 0;
    _importing = true;
    _importCancelRequested = false;
    _lastImportCancelled = false;
    final bool hasMotion = assets.any((GalleryAsset a) => a.isMotionPhoto);
    if (!_disposed) {
      importProgress.value = ImportProgress(
        phase: ImportPhase.reading,
        done: 0,
        total: assets.length,
        currentFile: assets.first.name,
        previewThumb: previewThumb,
        hasMotion: hasMotion,
      );
      _notifyTransient();
    }
    try {
      final List<String> paths = await platform.materializeGalleryAssets(
        List<GalleryAsset>.unmodifiable(assets),
      );
      if (_disposed || _importCancelRequested) {
        _lastImportCancelled = _importCancelRequested;
        unawaited(_cleanupTempFiles(paths));
        return 0;
      }
      if (paths.isEmpty) return 0;
      return await _addPathsInternal(
        paths,
        previewThumb: previewThumb,
        hasMotion: hasMotion,
        moveIfTemp: true,
      );
    } finally {
      _importing = false;
      _importCancelRequested = false;
      if (!_disposed) {
        importProgress.value = null;
        _notifyTransient();
      }
    }
  }

  Future<int> addPaths(List<String> paths, {Uint8List? previewThumb}) async {
    if (paths.isEmpty) return 0;
    final bool ownsImportScope = !_importing;
    if (ownsImportScope) {
      _importing = true;
      _importCancelRequested = false;
      _lastImportCancelled = false;
      if (!_disposed) _notifyTransient();
    }
    try {
      return await _addPathsInternal(paths, previewThumb: previewThumb);
    } finally {
      if (ownsImportScope) {
        _importing = false;
        _importCancelRequested = false;
        if (!_disposed) {
          importProgress.value = null;
          _notifyTransient();
        }
      }
    }
  }

  Future<int> _addPathsInternal(
    List<String> paths, {
    Uint8List? previewThumb,
    bool hasMotion = false,
    bool moveIfTemp = false,
  }) async {
    _deactivateEyedropper(notifyStage: false);
    final List<String> expanded = <String>[];
    for (final String path in paths) {
      if (_importCancelRequested || _disposed) {
        _lastImportCancelled = _importCancelRequested;
        return 0;
      }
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
    if (expanded.isEmpty) return 0;

    final int total = expanded.length;
    final List<PhotoItem?> ordered = List<PhotoItem?>.filled(total, null);
    int completedCount = 0;

    Future<PhotoItem?> importOne(int index) async {
      if (_importCancelRequested || _disposed) return null;
      final String path = expanded[index];
      final String fileName = p.basename(path);
      String? stored;
      ui.Image? thumbImage;
      ui.Image? initialStage;
      MotionPhotoData? motionData;
      try {
        stored = await _store.importFileToLibrary(
          path,
          moveIfTemp: moveIfTemp,
        );
        if (_importCancelRequested || _disposed) {
          if (stored != null) await _deleteFileBestEffort(stored);
          return null;
        }
        final String resolvedPath = stored ?? path;
        final Future<({ui.Image image, int sourceWidth, int sourceHeight})>
        thumbFuture = decodeImageFileWithInfo(
          resolvedPath,
          maxWidth: _thumbMaxWidth,
        );
        final Future<PhotoExif> exifFuture = extractPhotoExifFromFile(
          resolvedPath,
        );
        final ({ui.Image image, int sourceWidth, int sourceHeight}) thumb =
            await thumbFuture;
        thumbImage = thumb.image;
        final PhotoExif exif = await exifFuture;
        if (_importCancelRequested || _disposed) {
          thumbImage.dispose();
          if (stored != null) await _deleteFileBestEffort(stored);
          return null;
        }
        bool motionChecked = false;
        if (platform.supportsMotionPhoto &&
            currentStyle.mode == ComposeMode.collage &&
            !_importCancelRequested) {
          final String motionOut = await _store.allocateMotionVideoPath(path);
          motionData = await platform.extractMotionPhoto(
            sourcePath: resolvedPath,
            outVideoPath: motionOut,
          );
          motionChecked = true;
        }
        if (index == 0 &&
            thumb.sourceWidth > _thumbMaxWidth &&
            !_importCancelRequested) {
          initialStage = await decodeBoundedImageFile(
            resolvedPath,
            maxWidth: _stageMaxWidth,
          );
        }
        final PhotoItem item = PhotoItem(
          path: resolvedPath,
          name: fileName,
          image: initialStage ?? thumbImage,
          thumbnail: initialStage != null ? thumbImage : null,
          style: currentStyle.clone(),
          exif: exif,
          motionPhoto: motionData,
          motionChecked: motionChecked,
          sourceWidth: thumb.sourceWidth,
          sourceHeight: thumb.sourceHeight,
        );
        item.managed = stored != null;
        return item;
      } catch (_) {
        // Release any uncommitted textures or copied files on decode failure.
        initialStage?.dispose();
        thumbImage?.dispose();
        if (stored != null) await _deleteFileBestEffort(stored);
        if (motionData != null) {
          await _deleteFileBestEffort(motionData.videoPath);
        }
        return null;
      } finally {
        completedCount += 1;
        if (!_disposed) {
          importProgress.value = ImportProgress(
            phase: ImportPhase.processing,
            done: completedCount,
            total: total,
            currentFile: fileName,
            previewThumb: previewThumb,
            hasMotion: hasMotion,
            cancelling: _importCancelRequested,
          );
        }
      }
    }

    if (!_disposed) {
      importProgress.value = ImportProgress(
        phase: ImportPhase.processing,
        done: 0,
        total: total,
        currentFile: p.basename(expanded.first),
        previewThumb: previewThumb,
        hasMotion: hasMotion,
        cancelling: _importCancelRequested,
      );
    }

    const int concurrency = 3;
    int nextIndex = 0;
    Future<void> worker() async {
      while (true) {
        if (_importCancelRequested || _disposed) return;
        final int idx = nextIndex;
        if (idx >= total) return;
        nextIndex += 1;
        ordered[idx] = await importOne(idx);
      }
    }

    final int workerCount = math.min(concurrency, total);
    await Future.wait(<Future<void>>[
      for (int w = 0; w < workerCount; w++) worker(),
    ]);

    final List<PhotoItem> added = ordered.whereType<PhotoItem>().toList();
    if (_importCancelRequested || _disposed) {
      _lastImportCancelled = _importCancelRequested;
      await _rollbackImportedBatch(added);
      return 0;
    }
    if (added.isEmpty) return 0;
    _deactivateEyedropper(notifyStage: false);
    final bool wasEmpty = photos.isEmpty;
    if (wasEmpty &&
        !_userPickedCamera &&
        currentStyle.cameraId == CameraCatalog.all.first.id) {
      final CameraTemplate? firstMatch = CameraCatalog.matchExif(
        added.first.exif,
      );
      if (firstMatch != null && firstMatch.id != currentStyle.cameraId) {
        currentStyle.cameraId = firstMatch.id;
        _pinAndLoadCamera(firstMatch.id);
        for (final PhotoItem item in added) {
          if (syncAll) {
            item.style.cameraId = firstMatch.id;
          } else {
            final CameraTemplate? perPhotoMatch = CameraCatalog.matchExif(
              item.exif,
            );
            item.style.cameraId = perPhotoMatch?.id ?? firstMatch.id;
          }
        }
      }
    }
    photos.addAll(added);
    if (wasEmpty) {
      _collageStartIndex = 0;
      _collageManualSelection = false;
    }
    selectedIndex = photos.length - added.length;
    if (added.first.hasStageImage) {
      _touchStageLru(added.first);
      _evictOverflowStageImages();
    } else {
      unawaited(_ensureStageImage(added.first));
    }
    if (!syncAll) _loadPhotoStylePreservingMode(selectedPhoto!);
    if (currentStyle.mode == ComposeMode.collage) {
      _prefetchCollageStageImages();
    }
    notifyListeners();
    return added.length;
  }

  Future<void> _rollbackImportedBatch(List<PhotoItem> batch) async {
    for (final PhotoItem item in batch) {
      item.dispose();
      await _store.deleteManagedFile(item);
    }
    batch.clear();
  }

  Future<void> _cleanupTempFiles(List<String> paths) async {
    for (final String path in paths) {
      await _deleteFileBestEffort(path);
    }
  }

  /// Loads [photo]'s per-photo style without mutating the active top-level
  /// workspace [ComposeMode] tab.
  void _loadPhotoStylePreservingMode(PhotoItem photo) {
    final ComposeMode activeMode = currentStyle.mode;
    currentStyle.copyFrom(photo.style);
    currentStyle.mode = activeMode;
    photo.style.mode = activeMode;
  }

  void selectPhoto(int index) {
    if (index < 0 || index >= photos.length) return;
    _flushTransientStyleIfDirty(notify: false);
    _revertTransientFontPreview(notify: false);
    _deactivateEyedropper(notifyStage: false);
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    selectedIndex = index;
    if (!syncAll) {
      _loadPhotoStylePreservingMode(photos[index]);
      _pinAndLoadCamera(currentStyle.cameraId);
      if (currentStyle.cameraBgStyle == CameraBgStyle.image &&
          currentStyle.cameraBgImagePath.isNotEmpty) {
        unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
      }
    } else {
      // Keep per-photo film crop framing isolated when switching photos under syncAll.
      currentStyle.watermark.filmEdge.cropAlign =
          photos[index].style.watermark.filmEdge.cropAlign;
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
    _deactivateEyedropper(notifyStage: false);
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    final int previousSelected = selectedIndex;
    final int previousCollageStart = _collageStartIndex;
    final bool previousCollageManual = _collageManualSelection;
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
      _collageStartIndex = 0;
      _collageManualSelection = false;
    } else {
      if (selectedIndex >= photos.length) {
        selectedIndex = photos.length - 1;
      } else if (index < selectedIndex) {
        selectedIndex -= 1;
      }
      if (index < _collageStartIndex) {
        _collageStartIndex -= 1;
      } else if (_collageStartIndex >= photos.length) {
        _collageStartIndex = photos.length - 1;
      }
      if (_collageManualSelection &&
          photos.every((PhotoItem item) => !item.exportSelected)) {
        _collageManualSelection = false;
      }
    }
    if (!syncAll && selectedPhoto != null) {
      _loadPhotoStylePreservingMode(selectedPhoto!);
      _pinAndLoadCamera(currentStyle.cameraId);
      if (currentStyle.cameraBgStyle == CameraBgStyle.image &&
          currentStyle.cameraBgImagePath.isNotEmpty) {
        unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
      }
    }
    if (selectedPhoto != null) {
      unawaited(_ensureStageImage(selectedPhoto!));
    }
    if (currentStyle.mode == ComposeMode.collage &&
        !currentStyle.collage.template.isSlice) {
      _prefetchCollageStageImages();
    }
    final RemovedPhotoEntry entry = RemovedPhotoEntry(
      photo: removed,
      index: index,
      previousSelectedIndex: previousSelected,
      previousCollageStartIndex: previousCollageStart,
      previousCollageManualSelection: previousCollageManual,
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
    _flushTransientStyleIfDirty(notify: false);
    _revertTransientFontPreview(notify: false);
    _deactivateEyedropper(notifyStage: false);
    final int insertAt = entry.index.clamp(0, photos.length).toInt();
    photos.insert(insertAt, entry.photo);
    if (entry.cropAlign != null) {
      currentStyle.collage.cellCropAlign[entry.photo.path] = entry.cropAlign!;
      for (final PhotoItem item in photos) {
        item.style.collage.cellCropAlign[entry.photo.path] = entry.cropAlign!;
      }
    }
    if (syncAll) {
      final Offset savedCrop = entry.photo.style.watermark.filmEdge.cropAlign;
      entry.photo.style.copyFrom(currentStyle);
      entry.photo.style.watermark.filmEdge.cropAlign = savedCrop;
    } else {
      entry.photo.style.mode = currentStyle.mode;
    }
    _sanitizeStyleCustomFonts(entry.photo.style);
    entry.photo.style.cameraId = CameraCatalog.find(
      entry.photo.style.cameraId,
    ).id;
    selectedIndex = entry.previousSelectedIndex.clamp(0, photos.length - 1).toInt();
    _collageStartIndex = entry.previousCollageStartIndex
        .clamp(0, photos.length - 1)
        .toInt();
    _collageManualSelection = entry.previousCollageManualSelection;
    if (!syncAll && selectedPhoto != null) {
      _loadPhotoStylePreservingMode(selectedPhoto!);
      _pinAndLoadCamera(currentStyle.cameraId);
      if (currentStyle.cameraBgStyle == CameraBgStyle.image &&
          currentStyle.cameraBgImagePath.isNotEmpty) {
        unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
      }
    }
    if (entry.photo.hasStageImage) {
      _touchStageLru(entry.photo);
      _evictOverflowStageImages();
    } else if (selectedPhoto == entry.photo) {
      unawaited(_ensureStageImage(entry.photo));
    }
    if (currentStyle.mode == ComposeMode.collage &&
        !currentStyle.collage.template.isSlice) {
      _prefetchCollageStageImages();
    }
    notifyListeners();
    return true;
  }

  /// Permanently disposes textures and deletes the managed file for [entry].
  void finalizeRemovedPhoto(RemovedPhotoEntry entry) {
    if (entry._settled) return;
    entry._settled = true;
    _pendingRemoved.remove(entry);
    unawaited(_store.deleteManagedFile(entry.photo));
    entry.photo.dispose();
  }

  void clearPhotos() {
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    for (final RemovedPhotoEntry entry in _pendingRemoved.toList()) {
      finalizeRemovedPhoto(entry);
    }
    _stageLru.clear();
    _stageLoading.clear();
    _deactivateEyedropper(notifyStage: false);
    _motionProbing.clear();
    currentStyle.collage.cellCropAlign.clear();
    for (final PhotoItem photo in photos) {
      unawaited(_store.deleteManagedFile(photo));
      photo.dispose();
    }
    photos.clear();
    selectedIndex = -1;
    _collageStartIndex = 0;
    _collageManualSelection = false;
    _styleUndoStack.clear();
    _styleRedoStack.clear();
    _preTransientSnapshot = null;
    _lastUndoCoalesceKey = null;
    _dismissedExifSuggestions.clear();
    if (currentStyle.cameraId == CameraCatalog.all.first.id) {
      _userPickedCamera = false;
    }
    notifyListeners();
  }

  StyleUndoSnapshot _captureStyleSnapshot() {
    return StyleUndoSnapshot(
      syncAll: syncAll,
      currentStyle: currentStyle.clone(),
      photoStyles: <PhotoItem, StyleSettings>{
        for (final PhotoItem photo in photos) photo: photo.style.clone(),
      },
      photoExifs: <PhotoItem, PhotoExif>{
        for (final PhotoItem photo in photos) photo: photo.exif,
      },
    );
  }

  void _pushStyleUndoEntry(StyleUndoSnapshot snapshot) {
    _styleUndoStack.add(snapshot);
    if (_styleUndoStack.length > _kMaxStyleUndoSteps) {
      _styleUndoStack.removeAt(0);
    }
    _styleRedoStack.clear();
  }

  void _recordStyleUndo({
    String? coalesceKey,
    bool cancelEyedropper = true,
  }) {
    if (cancelEyedropper) {
      _deactivateEyedropper(notifyStage: false);
    }
    if (_restoring || _disposed) return;
    final int nowMs = _clock().millisecondsSinceEpoch;
    final StyleUndoSnapshot? preTransient = _preTransientSnapshot;
    if (preTransient != null) {
      _preTransientSnapshot = null;
      _lastUndoCoalesceKey = coalesceKey;
      _lastUndoEpochMs = nowMs;
      _pushStyleUndoEntry(preTransient);
      return;
    }
    if (coalesceKey != null &&
        _lastUndoCoalesceKey == coalesceKey &&
        _styleUndoStack.isNotEmpty &&
        (nowMs - _lastUndoEpochMs).abs() <= _kUndoCoalesceWindowMs) {
      _lastUndoEpochMs = nowMs;
      return;
    }
    _lastUndoCoalesceKey = coalesceKey;
    _lastUndoEpochMs = nowMs;
    _pushStyleUndoEntry(_captureStyleSnapshot());
  }

  void _applyStyleSnapshot(StyleUndoSnapshot snapshot) {
    _transientStyleDirty = false;
    _preTransientSnapshot = null;
    _transientTopColorOrigin = null;
    _lastUndoCoalesceKey = null;
    _revertTransientFontPreview(notify: false);
    if (eyedropperActive.value) eyedropperActive.value = false;
    syncAll = snapshot.syncAll;
    final ComposeMode restoredMode = snapshot.currentStyle.mode;
    for (final PhotoItem photo in photos) {
      final PhotoExif? savedExif = snapshot.photoExifs[photo];
      if (savedExif != null) {
        photo.exif = savedExif;
      }
      final StyleSettings? saved = snapshot.photoStyles[photo];
      if (saved != null) {
        photo.style.copyFrom(saved);
      } else if (syncAll) {
        final Offset keptCrop = photo.style.watermark.filmEdge.cropAlign;
        photo.style.copyFrom(snapshot.currentStyle);
        photo.style.watermark.filmEdge.cropAlign = keptCrop;
      }
      photo.style.mode = restoredMode;
      photo.style.clamp();
      _sanitizeStyleCustomFonts(photo.style);
      photo.style.cameraId = CameraCatalog.find(photo.style.cameraId).id;
    }
    if (!syncAll && selectedPhoto != null) {
      currentStyle = selectedPhoto!.style.clone();
      currentStyle.mode = restoredMode;
    } else {
      currentStyle = snapshot.currentStyle.clone();
    }
    currentStyle.clamp();
    _sanitizeStyleCustomFonts(currentStyle);
    currentStyle.cameraId = CameraCatalog.find(currentStyle.cameraId).id;
    _pinAndLoadCamera(currentStyle.cameraId);
    if (currentStyle.cameraBgStyle == CameraBgStyle.image &&
        currentStyle.cameraBgImagePath.isNotEmpty) {
      if (_cameraBgLoadedPath != currentStyle.cameraBgImagePath &&
          _cameraBgImage != null) {
        _cameraBgLoadSeq++;
        _cameraBgLoadedPath = '';
        deferDisposeImage(_cameraBgImage);
        _cameraBgImage = null;
      }
      unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
    } else if (_cameraBgImage != null) {
      _cameraBgLoadSeq++;
      _cameraBgLoadedPath = '';
      deferDisposeImage(_cameraBgImage);
      _cameraBgImage = null;
    }
    stageRevision.value++;
    notifyListeners();
  }

  /// Restores a style snapshot captured before a mode Reset or Sync All ON.
  bool restoreStyleSnapshot(StyleUndoSnapshot snapshot) {
    if (_disposed || snapshot._restored) return false;
    final int idx = _styleUndoStack.lastIndexWhere(
      (StyleUndoSnapshot s) => identical(s, snapshot),
    );
    if (idx < 0) {
      snapshot._restored = true;
      return false;
    }
    snapshot._restored = true;
    _flushTransientStyleIfDirty(notify: false);
    _deactivateEyedropper(notifyStage: false);
    _styleUndoStack.removeRange(idx, _styleUndoStack.length);
    _styleRedoStack.add(_captureStyleSnapshot());
    if (_styleRedoStack.length > _kMaxStyleUndoSteps) {
      _styleRedoStack.removeAt(0);
    }
    _applyStyleSnapshot(snapshot);
    return true;
  }

  /// Undoes the most recent style or EXIF override edit from the bounded
  /// workspace history stack.
  bool undoStyle() {
    if (_disposed || _styleUndoStack.isEmpty) return false;
    _flushTransientStyleIfDirty(notify: false);
    _deactivateEyedropper(notifyStage: false);
    final StyleUndoSnapshot current = _captureStyleSnapshot();
    final StyleUndoSnapshot target = _styleUndoStack.removeLast();
    target._restored = true;
    _styleRedoStack.add(current);
    if (_styleRedoStack.length > _kMaxStyleUndoSteps) {
      _styleRedoStack.removeAt(0);
    }
    _applyStyleSnapshot(target);
    return true;
  }

  /// Re-applies the most recently undone style or EXIF override edit.
  bool redoStyle() {
    if (_disposed || _styleRedoStack.isEmpty) return false;
    _flushTransientStyleIfDirty(notify: false);
    _deactivateEyedropper(notifyStage: false);
    final StyleUndoSnapshot current = _captureStyleSnapshot();
    final StyleUndoSnapshot target = _styleRedoStack.removeLast();
    _styleUndoStack.add(current);
    if (_styleUndoStack.length > _kMaxStyleUndoSteps) {
      _styleUndoStack.removeAt(0);
    }
    _applyStyleSnapshot(target);
    return true;
  }

  /// Toggles Sync All. When turning ON with multiple photos in the library,
  /// returns a [StyleUndoSnapshot] so the UI can offer an Undo Snackbar / Ctrl+Z
  /// that restores per-photo styles and turns Sync All back OFF.
  StyleUndoSnapshot? setSyncAll(bool value) {
    if (syncAll == value) return null;
    _flushTransientStyleIfDirty(notify: false);
    _deactivateEyedropper(notifyStage: false);
    final StyleUndoSnapshot before = _captureStyleSnapshot();
    _pushStyleUndoEntry(before);
    _lastUndoCoalesceKey = null;
    final StyleUndoSnapshot? snapshot = (value && photos.length >= 2)
        ? before
        : null;
    syncAll = value;
    if (value) {
      _copyStyleToAll();
    } else {
      _copyStyleToSelected();
    }
    notifyListeners();
    return snapshot;
  }

  void setCamera(String id) {
    _deactivateEyedropper(notifyStage: false);
    final String resolved = CameraCatalog.find(id).id;
    _userPickedCamera = true;
    if (currentStyle.cameraId != resolved) {
      _recordStyleUndo();
    }
    currentStyle.cameraId = resolved;
    _pinAndLoadCamera(resolved);
    _commitStyle();
  }

  String _exifSuggestionDismissKey(PhotoItem photo, CameraTemplate match) =>
      '${photo.path}::${match.id}';

  /// Built-in camera body matching [selectedPhoto]'s EXIF when it differs from
  /// the active body (and same-model finish variants), or `null` if none /
  /// dismissed for this photo.
  CameraTemplate? get suggestedExifCamera {
    final PhotoItem? photo = selectedPhoto;
    if (photo == null || currentStyle.mode != ComposeMode.camera) return null;
    final CameraTemplate? matched = CameraCatalog.matchExif(photo.exif);
    if (matched == null) return null;
    final CameraTemplate current = template;
    if (current.id == matched.id ||
        CameraCatalog.isSameModelFamily(current, matched)) {
      return null;
    }
    if (_dismissedExifSuggestions.contains(
      _exifSuggestionDismissKey(photo, matched),
    )) {
      return null;
    }
    return matched;
  }

  /// Switches to the EXIF-matched camera body suggestion (recording an undo
  /// step via [setCamera]).
  void applySuggestedExifCamera() {
    final CameraTemplate? match = suggestedExifCamera;
    if (match == null) return;
    setCamera(match.id);
  }

  /// Dismisses the EXIF camera suggestion for the active photo during this
  /// session.
  void dismissSuggestedExifCamera() {
    final PhotoItem? photo = selectedPhoto;
    final CameraTemplate? match = suggestedExifCamera;
    if (photo == null || match == null) return;
    _dismissedExifSuggestions.add(_exifSuggestionDismissKey(photo, match));
    _notifyTransient();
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

  void setCameraScale(double v) => _mutateStyle((StyleSettings s) => s.cameraScale = v);
  void setCameraFieldEnabled(CameraTextField field, bool enabled) =>
      _mutateStyle((StyleSettings s) => s.setCameraFieldEnabled(field, enabled));
  void moveCameraField(CameraTextField field, int delta) {
    final List<CameraTextField> order = currentStyle.cameraFieldOrder;
    final int idx = order.indexOf(field);
    final int target = idx + delta;
    if (idx < 0 || target < 0 || target >= order.length) return;
    _recordStyleUndo();
    order.insert(target, order.removeAt(idx));
    _commitStyle();
  }

  void reorderCameraField(int oldIndex, int newIndex) {
    final List<CameraTextField> order = currentStyle.cameraFieldOrder;
    if (oldIndex < 0 || oldIndex >= order.length) return;
    final int target = newIndex.clamp(0, order.length - 1).toInt();
    if (target == oldIndex) return;
    _recordStyleUndo();
    order.insert(target, order.removeAt(oldIndex));
    _commitStyle();
  }

  void setTitle(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.title = v,
    coalesceKey: 'camera.title',
  );
  void setSubtitle(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.subtitle = v,
    coalesceKey: 'camera.subtitle',
  );
  void setCameraLocation(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.cameraLocation = v,
    coalesceKey: 'camera.location',
  );
  void setTitleScale(double v) =>
      _mutateStyle((StyleSettings s) => s.titleScale = v);
  void setSubtitleScale(double v) =>
      _mutateStyle((StyleSettings s) => s.subtitleScale = v);
  void setCameraBold(bool v) =>
      _mutateStyle((StyleSettings s) => s.cameraBold = v);
  void setCameraItalic(bool v) =>
      _mutateStyle((StyleSettings s) => s.cameraItalic = v);
  void setCameraOnly(bool v) {
    if (v) {
      _deactivateEyedropper(notifyStage: false);
    }
    final bool enteringSolo = v && !currentStyle.cameraOnly;
    final PhotoItem? active = selectedPhoto;
    final bool activeIsPortrait = active != null && active.aspect < 0.99;
    _mutateStyle((StyleSettings s) {
      s.cameraOnly = v;
      if (enteringSolo) {
        s.soloCameraOrientation = activeIsPortrait
            ? s.portraitCameraOrientation
            : PortraitCameraOrientation.horizontal;
      }
    });
  }

  void setSoloCameraAspect(SoloCameraAspect v) =>
      _mutateStyle((StyleSettings s) => s.soloCameraAspect = v);
  void setSoloCameraOrientation(PortraitCameraOrientation v) =>
      _mutateStyle((StyleSettings s) => s.soloCameraOrientation = v);

  void _deactivateEyedropper({bool notifyStage = true}) {
    final Color? restore = _transientTopColorOrigin;
    _transientTopColorOrigin = null;
    if (restore != null) {
      _preTransientSnapshot = null;
      if (currentStyle.topColor != restore) {
        currentStyle.topColor = restore;
        if (!syncAll && selectedPhoto != null) {
          selectedPhoto!.style.topColor = restore;
        }
        if (notifyStage) stageRevision.value++;
      }
    }
    if (eyedropperActive.value) {
      eyedropperActive.value = false;
    }
  }

  void setEyedropperActive(bool active) {
    final bool next =
        active &&
        currentStyle.mode == ComposeMode.camera &&
        !currentStyle.cameraOnly &&
        selectedPhoto != null;
    if (!next) {
      _deactivateEyedropper();
      return;
    }
    if (eyedropperActive.value) return;
    if (currentStyle.cameraBgStyle != CameraBgStyle.solid) {
      _mutateStyle((StyleSettings s) => s.cameraBgStyle = CameraBgStyle.solid);
    }
    eyedropperActive.value = true;
  }

  void setCameraBgStyle(CameraBgStyle v) {
    if (v != CameraBgStyle.solid) {
      _deactivateEyedropper(notifyStage: false);
    }
    _mutateStyle((StyleSettings s) => s.cameraBgStyle = v);
    if (v == CameraBgStyle.image && currentStyle.cameraBgImagePath.isNotEmpty) {
      unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
    }
  }

  void setCameraBgBlur(double v) =>
      _mutateStyle((StyleSettings s) => s.cameraBgBlur = v);

  void setLandscapeLayout(LandscapePosterLayout v) =>
      _mutateStyle((StyleSettings s) => s.landscapeLayout = v);

  void setPortraitLayout(PortraitPosterLayout v) =>
      _mutateStyle((StyleSettings s) => s.portraitLayout = v);

  Future<
    ({
      int width,
      int height,
      bool hasTransparency,
      bool hasWhiteCorners,
    })?
  >
  probeCustomCameraImage(String sourcePath) =>
      WorkspaceStore.probeCustomCameraImage(sourcePath);

  Future<({Uint8List pngBytes, int width, int height, Rect cropRect})?>
  previewCustomCameraCutout(String sourcePath) =>
      WorkspaceStore.previewCustomCameraCutout(sourcePath);

  /// Creates or updates a user-uploaded custom camera template, copying and
  /// normalizing [sourceImagePath] into managed storage when provided (or
  /// keeping [existing]'s stored file when only editing metadata / screen rect).
  Future<CustomCameraTemplate?> saveCustomCamera({
    CustomCameraTemplate? existing,
    String? sourceImagePath,
    bool removeWhiteBackground = false,
    ({Uint8List pngBytes, int width, int height})? preProcessedCutout,
    required String brand,
    required String model,
    required Rect screen,
  }) async {
    final String cleanModel = model.trim();
    if (cleanModel.isEmpty || _disposed) return null;
    final String cleanBrand = brand.trim();

    String filePath = existing?.filePath ?? '';
    double aspect = existing?.aspect ?? 1.5;
    Rect resolvedScreen = screen;
    String? replacedOldPath;

    if (preProcessedCutout != null &&
        sourceImagePath != null &&
        sourceImagePath.isNotEmpty) {
      final String? savedPath = await _store.savePreprocessedCustomCameraBytes(
        preProcessedCutout.pngBytes,
        sourceImagePath,
      );
      if (savedPath == null || _disposed) return null;
      if (existing != null && existing.filePath != savedPath) {
        replacedOldPath = existing.filePath;
      }
      filePath = savedPath;
      aspect = preProcessedCutout.width / math.max(1, preProcessedCutout.height);
    } else if (sourceImagePath != null && sourceImagePath.isNotEmpty) {
      final ({String filePath, int width, int height, Rect cropRect})? imported =
          await _store.importCustomCameraImage(
            sourceImagePath,
            removeWhiteBackground: removeWhiteBackground,
          );
      if (imported == null || _disposed) return null;
      if (existing != null && existing.filePath != imported.filePath) {
        replacedOldPath = existing.filePath;
      }
      filePath = imported.filePath;
      aspect = imported.width / math.max(1, imported.height);
      if (!resolvedScreen.isEmpty) {
        resolvedScreen = _remapScreenToCrop(resolvedScreen, imported.cropRect);
      }
    }
    if (filePath.isEmpty) return null;

    final String id =
        existing?.id ??
        'custom-cam-${DateTime.now().microsecondsSinceEpoch}-${_customCameraSeq++}';
    final CustomCameraTemplate saved = CustomCameraTemplate(
      id: id,
      brand: cleanBrand,
      model: cleanModel,
      filePath: filePath,
      aspect: aspect,
      screen: resolvedScreen,
    );

    final List<CustomCameraTemplate> next = customCameras.value.toList();
    final int idx = next.indexWhere((CustomCameraTemplate t) => t.id == id);
    if (idx >= 0) {
      next[idx] = saved;
    } else {
      next.insert(0, saved);
    }
    CameraCatalog.setCustomTemplates(
      next
          .map((CustomCameraTemplate t) => t.toCameraTemplate())
          .toList(growable: false),
    );
    customCameras.value = List<CustomCameraTemplate>.unmodifiable(next);
    if (replacedOldPath != null) {
      unawaited(_store.deleteManagedCustomCamera(replacedOldPath));
    }
    setCamera(saved.id);
    return saved;
  }

  /// Remaps a screen rect framed against the raw uncropped image into the
  /// coordinate space of the tight-cropped cutout described by [crop].
  static Rect _remapScreenToCrop(Rect screen, Rect crop) {
    if (screen.isEmpty || crop.width <= 0.001 || crop.height <= 0.001) {
      return screen;
    }
    final double rawL = ((screen.left - crop.left) / crop.width).clamp(0.0, 1.0);
    final double rawT = ((screen.top - crop.top) / crop.height).clamp(0.0, 1.0);
    final double rawR = ((screen.right - crop.left) / crop.width).clamp(0.0, 1.0);
    final double rawB = ((screen.bottom - crop.top) / crop.height).clamp(0.0, 1.0);
    final double w = (rawR - rawL).clamp(0.08, 1.0);
    final double h = (rawB - rawT).clamp(0.08, 1.0);
    final double l = rawL.clamp(0.0, 1.0 - w);
    final double t = rawT.clamp(0.0, 1.0 - h);
    return Rect.fromLTWH(l, t, w, h);
  }

  /// Removes a user custom camera template, cleaning up its managed file and
  /// falling back any styles pointing to it to the default camera body.
  void removeCustomCamera(String id) {
    final List<CustomCameraTemplate> current = customCameras.value;
    final int idx = current.indexWhere((CustomCameraTemplate t) => t.id == id);
    if (idx < 0) return;
    final CustomCameraTemplate removed = current[idx];
    final List<CustomCameraTemplate> next = List<CustomCameraTemplate>.of(
      current,
    )..removeAt(idx);
    CameraCatalog.setCustomTemplates(
      next
          .map((CustomCameraTemplate t) => t.toCameraTemplate())
          .toList(growable: false),
    );
    customCameras.value = List<CustomCameraTemplate>.unmodifiable(next);
    final String fallbackId = CameraCatalog.all.first.id;
    if (currentStyle.cameraId == id) {
      currentStyle.cameraId = fallbackId;
      _pinAndLoadCamera(fallbackId);
    }
    for (final PhotoItem item in photos) {
      if (item.style.cameraId == id) {
        item.style.cameraId = fallbackId;
      }
    }
    if (recentCameras.value.contains(id)) {
      recentCameras.value = List<String>.unmodifiable(
        recentCameras.value.where((String cid) => cid != id),
      );
    }
    if (favoriteCameras.value.contains(id)) {
      favoriteCameras.value = List<String>.unmodifiable(
        favoriteCameras.value.where((String cid) => cid != id),
      );
    }
    unawaited(_store.deleteManagedCustomCamera(removed.filePath));
    notifyListeners();
  }

  void setPortraitOrder(PortraitSplitOrder v) =>
      _mutateStyle((StyleSettings s) => s.portraitOrder = v);

  void setPortraitCameraOrientation(PortraitCameraOrientation v) =>
      _mutateStyle((StyleSettings s) => s.portraitCameraOrientation = v);

  Future<CameraBgPickResult> pickCameraBgImage({String? dialogTitle}) async {
    _deactivateEyedropper();
    final List<String> paths = await platform.pickImagePaths(
      dialogTitle: dialogTitle,
    );
    if (paths.isEmpty || _disposed) return CameraBgPickResult.cancelled;
    final String sourcePath = paths.first;
    final ui.Image decoded;
    try {
      decoded = await decodeBoundedImageFile(
        sourcePath,
        maxWidth: _stageMaxWidth,
      );
    } catch (_) {
      return CameraBgPickResult.invalidImage;
    }
    if (_disposed) {
      decoded.dispose();
      return CameraBgPickResult.cancelled;
    }
    final String previousPath = currentStyle.cameraBgImagePath;
    final String persistedPath = await _store.importBackgroundImage(sourcePath);
    if (_disposed) {
      decoded.dispose();
      return CameraBgPickResult.cancelled;
    }
    _cameraBgLoadSeq++;
    final ui.Image? previousImage = _cameraBgImage;
    _cameraBgImage = decoded;
    _cameraBgLoadedPath = persistedPath;
    _mutateStyle((StyleSettings s) {
      s.cameraBgImagePath = persistedPath;
      s.cameraBgStyle = CameraBgStyle.image;
    });
    deferDisposeImage(previousImage);
    if (previousPath.isNotEmpty &&
        previousPath != persistedPath &&
        !_isBackgroundPathReferenced(previousPath)) {
      unawaited(_store.deleteManagedBackground(previousPath));
    }
    return CameraBgPickResult.picked;
  }

  bool _isBackgroundPathReferenced(String path) =>
      currentStyle.cameraBgImagePath == path ||
      photos.any((PhotoItem p) => p.style.cameraBgImagePath == path);

  void clearCameraBgImage() {
    final String previousPath = currentStyle.cameraBgImagePath;
    _cameraBgLoadSeq++;
    _cameraBgLoadedPath = '';
    deferDisposeImage(_cameraBgImage);
    _cameraBgImage = null;
    _mutateStyle((StyleSettings s) => s.cameraBgImagePath = '');
    if (previousPath.isNotEmpty && !_isBackgroundPathReferenced(previousPath)) {
      unawaited(_store.deleteManagedBackground(previousPath));
    }
  }

  Future<void> _ensureCameraBgImageLoaded(String path) async {
    if (path.isEmpty) return;
    if (_cameraBgLoadedPath == path && _cameraBgImage != null) return;
    final int seq = ++_cameraBgLoadSeq;
    try {
      final File file = File(path);
      if (!await file.exists()) {
        if (!_disposed && seq == _cameraBgLoadSeq && _cameraBgImage != null) {
          deferDisposeImage(_cameraBgImage);
          _cameraBgImage = null;
          _cameraBgLoadedPath = '';
          stageRevision.value++;
          _notifyTransient();
        }
        return;
      }
      final ui.Image decoded = await decodeBoundedImageFile(
        path,
        maxWidth: _stageMaxWidth,
      );
      if (_disposed || seq != _cameraBgLoadSeq) {
        decoded.dispose();
        return;
      }
      final ui.Image? previous = _cameraBgImage;
      _cameraBgImage = decoded;
      _cameraBgLoadedPath = path;
      stageRevision.value++;
      _notifyTransient();
      deferDisposeImage(previous);
    } catch (_) {
      // Missing or unreadable background file falls back to topColor.
    }
  }

  /// High-frequency transient preview update for eyedropper drag: updates the
  /// active stage color without deep-cloning every photo's style or writing
  /// `state.json`. Commit once on release via [setTopColor].
  void previewTopColor(Color v) {
    if (currentStyle.topColor == v) return;
    _transientTopColorOrigin ??= currentStyle.topColor;
    _preTransientSnapshot ??= _captureStyleSnapshot();
    currentStyle.topColor = v;
    if (!syncAll && selectedPhoto != null) {
      selectedPhoto!.style.topColor = v;
    }
    stageRevision.value++;
  }

  /// Restores [origin] (or the recorded pre-preview color) after a cancelled
  /// eyedropper gesture and clears any pending transient undo snapshot without
  /// pushing an undo entry.
  void cancelTopColorPreview([Color? origin]) {
    final Color? restore = origin ?? _transientTopColorOrigin;
    _transientTopColorOrigin = null;
    _preTransientSnapshot = null;
    if (restore == null || currentStyle.topColor == restore) return;
    currentStyle.topColor = restore;
    if (!syncAll && selectedPhoto != null) {
      selectedPhoto!.style.topColor = restore;
    }
    stageRevision.value++;
  }

  void setTopColor(Color v) {
    final Color? origin = _transientTopColorOrigin;
    _transientTopColorOrigin = null;
    if (origin != null && origin == v) {
      _preTransientSnapshot = null;
      if (currentStyle.topColor != v) {
        currentStyle.topColor = v;
        if (!syncAll && selectedPhoto != null) {
          selectedPhoto!.style.topColor = v;
        }
        stageRevision.value++;
      }
      if (eyedropperActive.value) eyedropperActive.value = false;
      return;
    }
    if (origin == null &&
        _preTransientSnapshot == null &&
        currentStyle.topColor == v) {
      if (eyedropperActive.value) eyedropperActive.value = false;
      return;
    }
    _mutateStyle((StyleSettings s) => s.topColor = v, cancelEyedropper: false);
    if (eyedropperActive.value) eyedropperActive.value = false;
  }
  void setScreenFit(ScreenFitMode v) => _mutateStyle((StyleSettings s) => s.screenFit = v);
  void setScreenGlare(bool v) => _mutateStyle((StyleSettings s) => s.screenGlare = v);

  void setComposeMode(ComposeMode value) {
    if (currentStyle.mode == value) return;
    _flushTransientStyleIfDirty(notify: false);
    _revertTransientFontPreview(notify: false);
    _deactivateEyedropper(notifyStage: false);
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    currentStyle.mode = value;
    for (final PhotoItem photo in photos) {
      photo.style.mode = value;
    }
    if (value == ComposeMode.camera &&
        currentStyle.cameraBgStyle == CameraBgStyle.image &&
        currentStyle.cameraBgImagePath.isNotEmpty) {
      unawaited(_ensureCameraBgImageLoaded(currentStyle.cameraBgImagePath));
    }
    if (value == ComposeMode.collage) {
      _prefetchCollageStageImages();
      unawaited(_ensureCollageMotionExtracted());
    }
    _commitStyle();
  }

  /// Lazily probes unchecked library photos for embedded Motion Photo videos
  /// once the user enters Collage mode. Prioritizes active collage items first
  /// and marks checked photos so repeated mode switches incur zero I/O.
  Future<void> _ensureCollageMotionExtracted({bool activeOnly = false}) async {
    if (!platform.supportsMotionPhoto ||
        _disposed ||
        currentStyle.mode != ComposeMode.collage) {
      return;
    }
    final List<PhotoItem> ordered = <PhotoItem>[
      ...activeCollageItems,
      if (!activeOnly)
        for (final PhotoItem item in photos)
          if (!activeCollageItems.contains(item)) item,
    ];
    bool changed = false;
    for (final PhotoItem item in ordered) {
      if (_disposed || currentStyle.mode != ComposeMode.collage) break;
      if (item.motionChecked ||
          item.motionPhoto != null ||
          _motionProbing.contains(item) ||
          !photos.contains(item)) {
        continue;
      }
      _motionProbing.add(item);
      try {
        final String outPath = await _store.allocateMotionVideoPath(item.name);
        final MotionPhotoData? extracted = await platform.extractMotionPhoto(
          sourcePath: item.path,
          outVideoPath: outPath,
        );
        if (_disposed || !photos.contains(item)) {
          if (extracted != null) await _deleteFileBestEffort(extracted.videoPath);
          continue;
        }
        item.motionChecked = true;
        if (extracted != null) {
          item.motionPhoto = extracted;
          changed = true;
          notifyListeners();
        } else {
          changed = true;
        }
      } catch (_) {
        item.motionChecked = true;
      } finally {
        _motionProbing.remove(item);
      }
    }
    if (changed && !_disposed) {
      _scheduleSave();
    }
  }

  void setWatermarkLayout(WatermarkLayout v) {
    if (currentStyle.watermark.layout == v) return;
    _mutateStyle((StyleSettings s) => s.watermark.layout = v);
  }

  Future<bool> _registerCustomFont(CustomFontEntry entry) async {
    if (_loadedCustomFontFamilies.contains(entry.family)) return true;
    try {
      final File file = File(entry.path);
      if (!await file.exists()) return false;
      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty) return false;
      final FontLoader loader = FontLoader(entry.family);
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
      _loadedCustomFontFamilies.add(entry.family);
      return true;
    } catch (_) {
      return false;
    }
  }

  ({
    ComposeMode mode,
    WatermarkFont font,
    String customFontFamily,
  })?
  _transientFontOrigin;

  void _sanitizeStyleCustomFonts(StyleSettings style) {
    final Set<String> validFamilies = customFonts.value
        .map((CustomFontEntry e) => e.family)
        .toSet();
    if (style.watermark.customFontFamily.isNotEmpty &&
        !validFamilies.contains(style.watermark.customFontFamily)) {
      style.watermark.customFontFamily = '';
    }
    if (style.cameraCustomFontFamily.isNotEmpty &&
        !validFamilies.contains(style.cameraCustomFontFamily)) {
      style.cameraCustomFontFamily = '';
    }
    if (style.collage.customFontFamily.isNotEmpty &&
        !validFamilies.contains(style.collage.customFontFamily)) {
      style.collage.customFontFamily = '';
    }
  }

  ({WatermarkFont font, String customFontFamily}) _readFontForMode(
    StyleSettings style,
    ComposeMode mode,
  ) {
    switch (mode) {
      case ComposeMode.camera:
        return (
          font: style.cameraFont,
          customFontFamily: style.cameraCustomFontFamily,
        );
      case ComposeMode.collage:
        return (
          font: style.collage.font,
          customFontFamily: style.collage.customFontFamily,
        );
      case ComposeMode.watermark:
      case ComposeMode.film:
        return (
          font: style.watermark.font,
          customFontFamily: style.watermark.customFontFamily,
        );
    }
  }

  void _writeFontForMode(
    StyleSettings style,
    ComposeMode mode,
    WatermarkFont font,
    String customFontFamily,
  ) {
    switch (mode) {
      case ComposeMode.camera:
        style.cameraFont = font;
        style.cameraCustomFontFamily = customFontFamily;
      case ComposeMode.collage:
        style.collage.font = font;
        style.collage.customFontFamily = customFontFamily;
      case ComposeMode.watermark:
      case ComposeMode.film:
        style.watermark.font = font;
        style.watermark.customFontFamily = customFontFamily;
    }
  }

  StyleSettings _styleWithOriginFont(StyleSettings target) {
    final origin = _transientFontOrigin;
    if (origin == null) return target;
    final String restoredCustom =
        origin.customFontFamily.isEmpty ||
            customFonts.value.any(
              (CustomFontEntry f) => f.family == origin.customFontFamily,
            )
        ? origin.customFontFamily
        : '';
    _writeFontForMode(target, origin.mode, origin.font, restoredCustom);
    return target;
  }

  void _revertTransientFontPreview({bool notify = true}) {
    final origin = _transientFontOrigin;
    if (origin == null) return;
    _styleWithOriginFont(currentStyle);
    _transientFontOrigin = null;
    if (notify && !_disposed) {
      stageRevision.value++;
    }
  }

  /// Temporarily previews a font on the active canvas without syncing all
  /// photos, rebuilding the whole editor tree, or writing `state.json`.
  /// Call [clearTransientFontPreview] to restore or a normal `set*Font`
  /// setter to commit.
  void previewFontTransient({
    required ComposeMode mode,
    required WatermarkFont font,
    required String customFontFamily,
  }) {
    if (_disposed) return;
    if (_transientFontOrigin != null && _transientFontOrigin!.mode != mode) {
      _revertTransientFontPreview(notify: false);
    }
    if (_transientFontOrigin == null) {
      final current = _readFontForMode(currentStyle, mode);
      _transientFontOrigin = (
        mode: mode,
        font: current.font,
        customFontFamily: current.customFontFamily,
      );
    }
    _writeFontForMode(currentStyle, mode, font, customFontFamily);
    stageRevision.value++;
  }

  /// Restores the previously committed font after cancelling a hover/keyboard
  /// preview in the desktop font popover. Pass [notify] = false when called
  /// from a widget's `dispose()` so no listener runs mid-teardown.
  void clearTransientFontPreview({
    ComposeMode? mode,
    WatermarkFont? font,
    String? customFontFamily,
    bool notify = true,
  }) {
    if (_disposed || _transientFontOrigin == null) return;
    if (mode != null && font != null && customFontFamily != null) {
      final String safeCustom =
          customFontFamily.isEmpty ||
              customFonts.value.any(
                (CustomFontEntry f) => f.family == customFontFamily,
              )
          ? customFontFamily
          : '';
      _transientFontOrigin = (
        mode: mode,
        font: font,
        customFontFamily: safeCustom,
      );
    }
    _revertTransientFontPreview(notify: notify);
  }

  void setWatermarkFont(WatermarkFont v) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.watermark.font == v &&
        currentStyle.watermark.customFontFamily.isEmpty) {
      return;
    }
    _mutateStyle((StyleSettings s) {
      s.watermark.font = v;
      s.watermark.customFontFamily = '';
    });
  }

  void setWatermarkCustomFont(String family) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.watermark.customFontFamily == family) {
      return;
    }
    _mutateStyle((StyleSettings s) => s.watermark.customFontFamily = family);
  }

  void setCameraFont(WatermarkFont v) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.cameraFont == v &&
        currentStyle.cameraCustomFontFamily.isEmpty) {
      return;
    }
    _mutateStyle((StyleSettings s) {
      s.cameraFont = v;
      s.cameraCustomFontFamily = '';
    });
  }

  void setCameraCustomFont(String family) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.cameraCustomFontFamily == family) {
      return;
    }
    _mutateStyle((StyleSettings s) => s.cameraCustomFontFamily = family);
  }

  void setCollageFont(WatermarkFont v) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.collage.font == v &&
        currentStyle.collage.customFontFamily.isEmpty) {
      return;
    }
    _mutateStyle((StyleSettings s) {
      s.collage.font = v;
      s.collage.customFontFamily = '';
    });
  }

  void setCollageCustomFont(String family) {
    _revertTransientFontPreview(notify: false);
    if (currentStyle.collage.customFontFamily == family) {
      return;
    }
    _mutateStyle((StyleSettings s) => s.collage.customFontFamily = family);
  }

  bool lastFontImportFailed = false;

  Future<bool> importCustomFont({
    String? dialogTitle,
    ComposeMode? applyToMode,
  }) async {
    lastFontImportFailed = false;
    final String? pickedPath = await platform.pickFontPath(
      dialogTitle: dialogTitle,
    );
    if (pickedPath == null || pickedPath.isEmpty || _disposed) return false;
    final CustomFontEntry? entry = await _store.importFontFile(pickedPath);
    if (entry == null || _disposed) {
      lastFontImportFailed = !_disposed;
      return false;
    }
    final bool loaded = await _registerCustomFont(entry);
    if (!loaded || _disposed) {
      unawaited(_store.deleteManagedFont(entry.path));
      lastFontImportFailed = !_disposed;
      return false;
    }
    customFonts.value = List<CustomFontEntry>.unmodifiable(<CustomFontEntry>[
      ...customFonts.value,
      entry,
    ]);
    _revertTransientFontPreview(notify: false);
    final ComposeMode targetMode = applyToMode ?? ComposeMode.watermark;
    _mutateStyle((StyleSettings s) {
      switch (targetMode) {
        case ComposeMode.camera:
          s.cameraCustomFontFamily = entry.family;
        case ComposeMode.collage:
          s.collage.customFontFamily = entry.family;
        case ComposeMode.watermark:
        case ComposeMode.film:
          s.watermark.customFontFamily = entry.family;
      }
    });
    return true;
  }

  void removeCustomFont(String id) {
    final List<CustomFontEntry> list = customFonts.value;
    final int idx = list.indexWhere((CustomFontEntry f) => f.id == id);
    if (idx < 0) return;
    final CustomFontEntry removed = list[idx];
    final List<CustomFontEntry> next = List<CustomFontEntry>.of(list)
      ..removeAt(idx);
    customFonts.value = List<CustomFontEntry>.unmodifiable(next);
    void clearFamily(StyleSettings s) {
      if (s.watermark.customFontFamily == removed.family) {
        s.watermark.customFontFamily = '';
      }
      if (s.cameraCustomFontFamily == removed.family) {
        s.cameraCustomFontFamily = '';
      }
      if (s.collage.customFontFamily == removed.family) {
        s.collage.customFontFamily = '';
      }
    }

    clearFamily(currentStyle);
    if (_transientFontOrigin?.customFontFamily == removed.family) {
      _transientFontOrigin = (
        mode: _transientFontOrigin!.mode,
        font: _transientFontOrigin!.font,
        customFontFamily: '',
      );
    }
    for (final PhotoItem photo in photos) {
      clearFamily(photo.style);
    }
    unawaited(_store.deleteManagedFont(removed.path));
    notifyListeners();
  }

  void setWatermarkBgStyle(WatermarkBgStyle v) =>
      _mutateStyle((StyleSettings s) => s.watermark.bgStyle = v);
  void setWatermarkBgColor(Color v) =>
      _mutateStyle((StyleSettings s) => s.watermark.bgColor = v);
  void setWatermarkBgBlur(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.bgBlur = v);
  void setWatermarkAspect(WatermarkAspect v) =>
      _mutateStyle((StyleSettings s) => s.watermark.aspect = v);
  void setWatermarkPhotoWidthRatio(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.photoWidthRatio = v);
  void setWatermarkShowRadius(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.showRadius = v);
  void setWatermarkCornerRadius(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.cornerRadius = v);
  void setWatermarkShowShadow(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.showShadow = v);
  void setWatermarkShadowBlur(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.shadowBlur = v);

  void setWatermarkFieldEnabled(WatermarkField field, bool enabled) =>
      _mutateStyle((StyleSettings s) {
        if (enabled) {
          s.watermark.enabledFields.add(field);
        } else {
          s.watermark.enabledFields.remove(field);
        }
      });

  void moveWatermarkField(WatermarkField field, int delta) {
    final List<WatermarkField> order = currentStyle.watermark.fieldOrder;
    final int idx = order.indexOf(field);
    final int target = idx + delta;
    if (idx < 0 || target < 0 || target >= order.length) return;
    _recordStyleUndo();
    order.insert(target, order.removeAt(idx));
    _commitStyle();
  }

  void reorderWatermarkField(int oldIndex, int newIndex) {
    final List<WatermarkField> order = currentStyle.watermark.fieldOrder;
    if (oldIndex < 0 || oldIndex >= order.length) return;
    final int target = newIndex.clamp(0, order.length - 1).toInt();
    if (target == oldIndex) return;
    _recordStyleUndo();
    order.insert(target, order.removeAt(oldIndex));
    _commitStyle();
  }

  void setWatermarkCustomText(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.watermark.customText = v,
    coalesceKey: 'watermark.customText',
  );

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
    _recordStyleUndo(coalesceKey: 'exif.${photo.path}.${field.name}');
    photo.exif = next;
    notifyListeners();
  }

  void clearSelectedPhotoExifOverride(WatermarkField field) {
    setSelectedPhotoExifOverride(field, null);
  }

  void setWatermarkTextColor(Color? v) =>
      _mutateStyle((StyleSettings s) => s.watermark.textColor = v);
  void setWatermarkUse35mmFocal(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.use35mmFocal = v);
  void setWatermarkTextScale(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.textScale = v);
  void setWatermarkBold(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.bold = v);
  void setWatermarkItalic(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.italic = v);

  // Film Edge & Date Back setters
  void setFilmStock(FilmStockId v) =>
      _mutateStyle((StyleSettings s) => s.watermark.filmEdge.stock = v);
  void setFilmFormat(FilmFormat v) {
    if (currentStyle.watermark.filmEdge.format == v) return;
    _mutateStyle((StyleSettings s) {
      s.watermark.filmEdge.format = v;
      s.watermark.filmEdge.cropAlign = Offset.zero;
    });
  }
  void setFilmViewMode(FilmViewMode v) =>
      _mutateStyle((StyleSettings s) => s.watermark.filmEdge.viewMode = v);
  void setFilmSprocketBg(FilmSprocketBg v) =>
      _mutateStyle((StyleSettings s) => s.watermark.filmEdge.sprocketBg = v);
  void setFilmFrameNumber(int v) => _mutateStyle((StyleSettings s) {
    final FilmEdgeSettings film = s.watermark.filmEdge;
    film.frameNumber = v;
    if (v == 0) {
      // Returning to Auto resets the manual roll-advance offset back to #1.
      film.frameSeed = 1;
    }
  });
  void setFilmEdgeFog(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.filmEdge.edgeFog = v);
  void setFilmLightLeak(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.filmEdge.lightLeak = v);
  void randomizeFilmCameraSeed() => _mutateStyle((StyleSettings s) {
    final int next = (s.watermark.filmEdge.cameraSeed * 1664525 + 1013904223) & 0x7FFFFFFF;
    s.watermark.filmEdge.cameraSeed = next == s.watermark.filmEdge.cameraSeed
        ? next + 1
        : next;
  });
  void advanceFilmFrameSeed() => _mutateStyle((StyleSettings s) {
    final FilmEdgeSettings film = s.watermark.filmEdge;
    final int maxFrame = film.format.maxFrameNumber;
    film.frameSeed = (film.frameSeed + 1) & 0x7FFFFFFF;
    if (film.frameNumber > 0) {
      film.frameNumber = (film.frameNumber % maxFrame) + 1;
    }
  });
  void setFilmCustomEdgeText(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.watermark.filmEdge.customEdgeText = v,
    coalesceKey: 'film.customEdgeText',
  );

  void setFilmCropAlign(Offset align) {
    final FilmEdgeSettings film = currentStyle.watermark.filmEdge;
    final bool hadCustomBefore = film.hasCustomCropAlign;
    final double dx = align.dx.isFinite
        ? align.dx.clamp(-1.0, 1.0).toDouble()
        : 0.0;
    final double dy = align.dy.isFinite
        ? align.dy.clamp(-1.0, 1.0).toDouble()
        : 0.0;
    final Offset next = (dx.abs() <= 0.001 && dy.abs() <= 0.001)
        ? Offset.zero
        : Offset(dx, dy);
    if (film.cropAlign == next) return;
    film.cropAlign = next;
    final PhotoItem? photo = selectedPhoto;
    if (photo != null) {
      photo.style.watermark.filmEdge.cropAlign = next;
    }
    stageRevision.value++;
    if (hadCustomBefore != film.hasCustomCropAlign) {
      notifyListeners();
    } else {
      _scheduleSave();
    }
  }

  void resetFilmCropAlign() => setFilmCropAlign(Offset.zero);

  void setDateBackEnabled(bool v) =>
      _mutateStyle((StyleSettings s) => s.watermark.dateBack.enabled = v);
  void setDateBackStyle(DateBackStyle v) =>
      _mutateStyle((StyleSettings s) => s.watermark.dateBack.style = v);
  void setDateBackOrder(DateBackOrder v) =>
      _mutateStyle((StyleSettings s) => s.watermark.dateBack.dateOrder = v);
  void setDateBackPlacement(
    DateBackPosition position, {
    DateBackCorner? corner,
  }) => _mutateStyle((StyleSettings s) {
    s.watermark.dateBack.position = position;
    if (corner != null) {
      s.watermark.dateBack.corner = corner;
    }
  });
  void setDateBackShowShootingData(bool v) => _mutateStyle(
    (StyleSettings s) => s.watermark.dateBack.showShootingData = v,
  );
  void setDateBackScale(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.dateBack.scale = v);
  void setDateBackIntensity(double v) =>
      _mutateStyle((StyleSettings s) => s.watermark.dateBack.intensity = v);
  void setDateBackCustomText(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.watermark.dateBack.customText = v,
    coalesceKey: 'film.dateBackCustomText',
  );

  int? get collageMaxSlots => currentStyle.collage.template.maxSlots;

  /// Whether the active multi-photo collage template has a fixed slot limit
  /// smaller than the photo library, enabling click-to-set-start window mode.
  bool get hasCollageWindowMode {
    final int? maxSlots = collageMaxSlots;
    return !currentStyle.collage.template.isSlice &&
        maxSlots != null &&
        photos.length > maxSlots;
  }

  /// Index of the starting photo when contiguous window mode is active, or
  /// null when the library fits in the template or manual selection is active.
  int? get collageStartPhotoIndex {
    if (!hasCollageWindowMode || _collageManualSelection || photos.isEmpty) {
      return null;
    }
    return _collageStartIndex.clamp(0, photos.length - 1).toInt();
  }

  List<PhotoItem> get collagePhotos {
    if (photos.isEmpty) return const <PhotoItem>[];
    final int? maxSlots = collageMaxSlots;
    if (hasCollageWindowMode && !_collageManualSelection) {
      final int start = _collageStartIndex.clamp(0, photos.length - 1).toInt();
      final int end = math.min(photos.length, start + maxSlots!);
      return List<PhotoItem>.unmodifiable(photos.sublist(start, end));
    }
    final List<PhotoItem> selected = photos
        .where((PhotoItem item) => item.exportSelected)
        .toList(growable: false);
    final List<PhotoItem> base = selected.isNotEmpty
        ? selected
        : List<PhotoItem>.from(photos);
    if (!currentStyle.collage.template.isSlice &&
        maxSlots != null &&
        base.length > maxSlots) {
      return List<PhotoItem>.unmodifiable(base.sublist(0, maxSlots));
    }
    return base;
  }

  /// Sets [index] as the starting photo of the collage window, taking up to
  /// [collageMaxSlots] consecutive photos forward without wrapping.
  void setCollageStartIndex(int index) {
    if (index < 0 || index >= photos.length) return;
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    if (hasCollageWindowMode) {
      _collageManualSelection = false;
      _collageStartIndex = index;
      selectedIndex = index;
      _prefetchCollageStageImages();
      notifyListeners();
      return;
    }
    selectPhoto(index);
  }

  CollageToggleResult toggleCollagePhoto(int index) {
    if (index < 0 || index >= photos.length) {
      return CollageToggleResult.toggled;
    }
    final PhotoItem target = photos[index];
    final int? maxSlots = collageMaxSlots;
    final bool boundedMulti =
        !currentStyle.collage.template.isSlice && maxSlots != null;
    final bool needsMaterialize =
        (hasCollageWindowMode && !_collageManualSelection) ||
        photos.every((PhotoItem item) => !item.exportSelected);
    if (needsMaterialize) {
      final Set<PhotoItem> activeWindow = collagePhotos.toSet();
      final bool willRemove = activeWindow.contains(target);
      if (willRemove && activeWindow.length <= 1) {
        return CollageToggleResult.minOneRequired;
      }
      if (!willRemove && boundedMulti && activeWindow.length >= maxSlots) {
        return CollageToggleResult.slotLimitReached;
      }
      for (final PhotoItem item in photos) {
        item.exportSelected = activeWindow.contains(item);
      }
      if (hasCollageWindowMode) {
        _collageManualSelection = true;
      }
    }
    if (target.exportSelected) {
      final int activeCount = photos
          .where((PhotoItem p) => p.exportSelected)
          .length;
      if (activeCount <= 1) return CollageToggleResult.minOneRequired;
      target.exportSelected = false;
    } else {
      if (boundedMulti) {
        final int activeCount = photos
            .where((PhotoItem p) => p.exportSelected)
            .length;
        if (activeCount >= maxSlots) {
          return CollageToggleResult.slotLimitReached;
        }
      }
      target.exportSelected = true;
      unawaited(_ensureStageImage(target));
    }
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    notifyListeners();
    return CollageToggleResult.toggled;
  }

  /// Reorders photos from a drag-and-drop list using Flutter's
  /// [ReorderableListView.onReorderItem] index convention (where [newIndex] is
  /// already adjusted for removing [oldIndex]).
  void reorderPhoto(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= photos.length) return;
    final int target = newIndex.clamp(0, photos.length - 1).toInt();
    if (target == oldIndex) return;
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    final PhotoItem? active = selectedPhoto;
    final PhotoItem moved = photos.removeAt(oldIndex);
    photos.insert(target, moved);
    if (active != null) {
      selectedIndex = photos.indexOf(active);
    }
    if (photos.isNotEmpty) {
      _collageStartIndex = _collageStartIndex
          .clamp(0, photos.length - 1)
          .toInt();
    }
    if (currentStyle.mode == ComposeMode.collage &&
        !currentStyle.collage.template.isSlice) {
      _prefetchCollageStageImages();
    }
    notifyListeners();
  }

  void setCollageTemplate(CollageTemplate template) {
    if (currentStyle.collage.template != template) {
      _recordStyleUndo();
    }
    if (isMotionPreviewActive) unawaited(stopMotionPreview());
    applyCollageTemplateDefaults(
      currentStyle.collage,
      template,
      preserveUserStyle: true,
    );
    if (photos.isNotEmpty) {
      _collageStartIndex = _collageStartIndex
          .clamp(0, photos.length - 1)
          .toInt();
    }
    final int? maxSlots = template.maxSlots;
    if (_collageManualSelection && !template.isSlice && maxSlots != null) {
      int kept = 0;
      for (final PhotoItem item in photos) {
        if (!item.exportSelected) continue;
        if (kept < maxSlots) {
          kept += 1;
        } else {
          item.exportSelected = false;
        }
      }
    }
    if (!template.isSlice) {
      _prefetchCollageStageImages();
    }
    _commitStyle();
  }

  void setCollageAspect(CollageAspect v) =>
      _mutateStyle((StyleSettings s) => s.collage.aspect = v);
  void setCollageBgColor(Color v) => _mutateStyle(
    (StyleSettings s) => s.collage
      ..bgColor = v
      ..preferredBgColor = v,
  );
  void setCollageOuterPadding(double v) => _mutateStyle(
    (StyleSettings s) => s.collage
      ..outerPadding = v
      ..preferredOuterPadding = v,
  );
  void setCollageSpacing(double v) => _mutateStyle(
    (StyleSettings s) => s.collage
      ..spacing = v
      ..preferredSpacing = v,
  );
  void setCollageCornerRadius(double v) => _mutateStyle(
    (StyleSettings s) => s.collage
      ..cornerRadius = v
      ..preferredCornerRadius = v,
  );

  bool get hasCustomCollageLayout =>
      hasCustomCollageLayoutSettings(currentStyle.collage);

  void resetCollageLayoutToDefaults() {
    _recordStyleUndo();
    final CollageSettings col = currentStyle.collage;
    final CollageSettings defaults = collageDefaultsFor(col.template);
    col
      ..aspect = defaults.aspect
      ..outerPadding = defaults.outerPadding
      ..spacing = defaults.spacing
      ..cornerRadius = defaults.cornerRadius
      ..preferredOuterPadding = null
      ..preferredSpacing = null
      ..preferredCornerRadius = null;
    _commitStyle();
  }

  void setCollageShowHeader(bool v) =>
      _mutateStyle((StyleSettings s) => s.collage.showHeader = v);
  void setCollageHeaderTitle(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.collage.headerTitle = v,
    coalesceKey: 'collage.headerTitle',
  );
  void setCollageShowNumbers(bool v) =>
      _mutateStyle((StyleSettings s) => s.collage.showNumbers = v);
  void setCollageShowBeforeAfterLabels(bool v) =>
      _mutateStyle((StyleSettings s) => s.collage.showBeforeAfterLabels = v);
  void setCollageBeforeLabel(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.collage.beforeLabel = v,
    coalesceKey: 'collage.beforeLabel',
  );
  void setCollageAfterLabel(String v) => _mutateScalarStyle(
    (StyleSettings s) => s.collage.afterLabel = v,
    coalesceKey: 'collage.afterLabel',
  );

  void setCollageCellCropAlign(String photoPath, Offset align) {
    final bool hadCustomBefore = currentStyle.collage.hasCustomCropAlign;
    final double dx = align.dx.clamp(-1.0, 1.0).toDouble();
    final double dy = align.dy.clamp(-1.0, 1.0).toDouble();
    final bool cleared = dx.abs() <= 0.001 && dy.abs() <= 0.001;
    final Offset next = Offset(dx, dy);
    if (cleared) {
      if (currentStyle.collage.cellCropAlign.remove(photoPath) == null) return;
    } else {
      if (currentStyle.collage.cellCropAlign[photoPath] == next) return;
      currentStyle.collage.cellCropAlign[photoPath] = next;
    }
    // Lightweight in-place sync to avoid cloning full StyleSettings graphs on
    // every pointer-move tick while dragging crop focus.
    final Iterable<PhotoItem> targets = syncAll ? photos : <PhotoItem>[?selectedPhoto];
    for (final PhotoItem photo in targets) {
      if (cleared) {
        photo.style.collage.cellCropAlign.remove(photoPath);
      } else {
        photo.style.collage.cellCropAlign[photoPath] = next;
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
    _recordStyleUndo();
    currentStyle.collage.cellCropAlign.clear();
    _commitStyle();
  }

  static void _resetModeFields(StyleSettings target, ComposeMode mode) {
    final StyleSettings defaults = StyleSettings(mode: mode);
    switch (mode) {
      case ComposeMode.camera:
        target
          ..cameraId = defaults.cameraId
          ..cameraScale = defaults.cameraScale
          ..showTitle = defaults.showTitle
          ..showSubtitle = defaults.showSubtitle
          ..showCameraLens = defaults.showCameraLens
          ..showCameraDate = defaults.showCameraDate
          ..showCameraLocation = defaults.showCameraLocation
          ..cameraFieldOrder = List<CameraTextField>.of(
            defaults.cameraFieldOrder,
          )
          ..title = defaults.title
          ..subtitle = defaults.subtitle
          ..cameraLocation = defaults.cameraLocation
          ..titleScale = defaults.titleScale
          ..subtitleScale = defaults.subtitleScale
          ..cameraFont = defaults.cameraFont
          ..cameraCustomFontFamily = defaults.cameraCustomFontFamily
          ..cameraBold = defaults.cameraBold
          ..cameraItalic = defaults.cameraItalic
          ..screenFit = defaults.screenFit
          ..screenGlare = defaults.screenGlare
          ..topColor = defaults.topColor
          ..cameraBgStyle = defaults.cameraBgStyle
          ..cameraBgBlur = defaults.cameraBgBlur
          ..cameraBgImagePath = defaults.cameraBgImagePath
          ..landscapeLayout = defaults.landscapeLayout
          ..portraitLayout = defaults.portraitLayout
          ..portraitOrder = defaults.portraitOrder
          ..portraitCameraOrientation = defaults.portraitCameraOrientation
          ..cameraOnly = defaults.cameraOnly
          ..soloCameraAspect = defaults.soloCameraAspect
          ..soloCameraOrientation = defaults.soloCameraOrientation;
      case ComposeMode.watermark:
        final FilmEdgeSettings keptFilm = target.watermark.filmEdge;
        final DateBackSettings keptDate = target.watermark.dateBack;
        final WatermarkSettings fresh = WatermarkSettings(
          filmEdge: keptFilm,
          dateBack: keptDate,
        );
        target.watermark.copyFrom(fresh);
      case ComposeMode.film:
        target.watermark.filmEdge.copyFrom(FilmEdgeSettings());
        target.watermark.dateBack.copyFrom(DateBackSettings());
      case ComposeMode.collage:
        target.collage.copyFrom(CollageSettings());
    }
    target.clamp();
  }

  /// Resets ONLY the active [ComposeMode]'s settings (preserving other modes)
  /// and returns a [StyleUndoSnapshot] so the caller can offer Undo.
  StyleUndoSnapshot resetStyle() {
    _flushTransientStyleIfDirty(notify: false);
    _revertTransientFontPreview(notify: false);
    _deactivateEyedropper(notifyStage: false);
    final StyleUndoSnapshot snapshot = _captureStyleSnapshot();
    _pushStyleUndoEntry(snapshot);
    _lastUndoCoalesceKey = null;
    final ComposeMode activeMode = currentStyle.mode;
    if (activeMode == ComposeMode.camera) {
      _cameraBgLoadSeq++;
      _cameraBgLoadedPath = '';
      deferDisposeImage(_cameraBgImage);
      _cameraBgImage = null;
    }
    _resetModeFields(currentStyle, activeMode);
    if (activeMode == ComposeMode.camera) {
      _pinAndLoadCamera(currentStyle.cameraId);
    }
    if (syncAll || activeMode == ComposeMode.collage) {
      for (final PhotoItem photo in photos) {
        _resetModeFields(photo.style, activeMode);
      }
    } else {
      final PhotoItem? photo = selectedPhoto;
      if (photo != null) {
        _resetModeFields(photo.style, activeMode);
      }
    }
    stageRevision.value++;
    notifyListeners();
    return snapshot;
  }

  void _copyStyleToAll({bool preservePerPhotoFilmCrop = true}) {
    final PhotoItem? active = selectedPhoto;
    for (final PhotoItem photo in photos) {
      final Offset savedCrop = photo.style.watermark.filmEdge.cropAlign;
      photo.style.copyFrom(currentStyle);
      if (preservePerPhotoFilmCrop && !identical(photo, active)) {
        photo.style.watermark.filmEdge.cropAlign = savedCrop;
      }
    }
  }

  void _copyStyleToSelected() {
    final PhotoItem? photo = selectedPhoto;
    if (photo != null) photo.style.copyFrom(currentStyle);
  }

  bool _transientStyleDirty = false;

  /// Updates [currentStyle] and bumps [stageRevision] during continuous slider
  /// drags without cloning styles across every photo or rebuilding the full
  /// editor tree. Commit via the matching `set*` setter on `onChangeEnd`.
  void previewStyleTransient(void Function(StyleSettings style) mutate) {
    _deactivateEyedropper(notifyStage: false);
    if (!_transientStyleDirty) {
      _preTransientSnapshot ??= _captureStyleSnapshot();
    }
    mutate(currentStyle);
    currentStyle.clamp();
    _transientStyleDirty = true;
    stageRevision.value++;
  }

  void _flushTransientStyleIfDirty({bool notify = true}) {
    if (!_transientStyleDirty) return;
    _transientStyleDirty = false;
    final StyleUndoSnapshot? preTransient = _preTransientSnapshot;
    if (preTransient != null) {
      _preTransientSnapshot = null;
      _pushStyleUndoEntry(preTransient);
    }
    currentStyle.clamp();
    if (syncAll) {
      _copyStyleToAll();
    } else {
      _copyStyleToSelected();
    }
    if (notify) notifyListeners();
  }

  void _mutateScalarStyle(
    void Function(StyleSettings style) apply, {
    String? coalesceKey,
  }) {
    _recordStyleUndo(coalesceKey: coalesceKey);
    _transientStyleDirty = false;
    apply(currentStyle);
    if (syncAll) {
      for (final PhotoItem photo in photos) {
        apply(photo.style);
      }
    } else {
      final PhotoItem? photo = selectedPhoto;
      if (photo != null) apply(photo.style);
    }
    stageRevision.value++;
    notifyListeners();
  }

  void _commitStyle() {
    _transientStyleDirty = false;
    currentStyle.clamp();
    if (syncAll) {
      _copyStyleToAll();
    } else {
      _copyStyleToSelected();
    }
    notifyListeners();
  }

  /// Active collage items participating in export or preview.
  List<PhotoItem> get activeCollageItems =>
      currentStyle.collage.template.isSlice
      ? <PhotoItem>[?selectedPhoto]
      : collagePhotos;

  /// True on Android when the active collage or slice includes at least one
  /// Motion Photo (Live Photo).
  bool get activeCollageHasMotionPhoto =>
      platform.supportsMotionPhoto &&
      currentStyle.mode == ComposeMode.collage &&
      activeCollageItems.any((PhotoItem item) => item.isMotionPhoto);

  /// Count of Motion Photos inside the currently active collage or slice.
  int get activeCollageLiveCount => activeCollageHasMotionPhoto
      ? activeCollageItems.where((PhotoItem item) => item.isMotionPhoto).length
      : 0;

  /// True when the active collage template supports Motion Photo export
  /// (all 7 grid/comparison templates + all 3 single-photo social slices;
  /// extreme aspect-ratio long strips stay static).
  bool get activeCollageSupportsMotionExport =>
      activeCollageHasMotionPhoto && !currentStyle.collage.template.isLongStrip;

  /// True when at least one active Motion Photo carries an audio track.
  bool get activeCollageHasMotionAudio =>
      activeCollageHasMotionPhoto &&
      activeCollageItems.any((PhotoItem item) => item.motionPhoto?.hasAudio == true);

  Future<void> toggleMotionPreview() async {
    if (isMotionPreviewPlaying || _startingMotionPreview) {
      await stopMotionPreview();
      return;
    }
    if (busy || !activeCollageHasMotionPhoto) return;
    final List<String> videoPaths = activeCollageItems
        .map((PhotoItem item) => item.motionPhoto?.videoPath)
        .whereType<String>()
        .toList(growable: false);
    if (videoPaths.isEmpty) return;
    final int seq = ++_motionPreviewSeq;
    _startingMotionPreview = true;
    try {
      final MotionPreviewSession session = await platform.startMotionPreview(
        videoPaths: videoPaths,
        muted: !exportKeepMotionAudio,
      );
      if (_disposed ||
          seq != _motionPreviewSeq ||
          busy ||
          currentStyle.mode != ComposeMode.collage) {
        await platform.stopMotionPreview();
        return;
      }
      motionPreview.value = session;
    } finally {
      if (seq == _motionPreviewSeq) {
        _startingMotionPreview = false;
      }
    }
  }

  Future<void> stopMotionPreview() async {
    final bool hadActive = isMotionPreviewPlaying || _startingMotionPreview;
    _motionPreviewSeq++;
    _startingMotionPreview = false;
    if (!hadActive) return;
    if (isMotionPreviewPlaying) {
      motionPreview.value = const MotionPreviewSession();
    }
    await platform.stopMotionPreview();
  }

  Future<ExportResult> export(
    ExportOptions options, {
    Set<String>? onlyPhotoPaths,
  }) async {
    _revertTransientFontPreview(notify: false);
    _deactivateEyedropper(notifyStage: false);
    if (isMotionPreviewPlaying || _startingMotionPreview) {
      await stopMotionPreview();
    }
    if (busy) {
      return ExportResult(
        files: const <String>[],
        folder: options.folder,
        errors: const <String>['export already in progress'],
      );
    }
    _flushTransientStyleIfDirty(notify: false);
    if (currentStyle.mode == ComposeMode.collage) {
      return _exportCollage(options);
    }
    busy = true;
    _exportCancelRequested = false;
    progress = const ExportProgress(total: 0);
    _notifyTransient();

    try {
      final List<ExportJob> jobs = <ExportJob>[];
      if (onlyPhotoPaths != null && onlyPhotoPaths.isNotEmpty) {
        for (int i = 0; i < photos.length; i++) {
          if (onlyPhotoPaths.contains(photos[i].path)) {
            jobs.add(
              ExportJob(photos[i], photos[i].style.clone(), frameIndex: i),
            );
          }
        }
      }
      if (jobs.isEmpty) {
        if (options.scope == ExportScope.current) {
          final PhotoItem? photo = selectedPhoto;
          if (photo != null) {
            jobs.add(
              ExportJob(photo, currentStyle.clone(), frameIndex: selectedIndex),
            );
          }
        } else {
          for (int i = 0; i < photos.length; i++) {
            jobs.add(
              ExportJob(photos[i], photos[i].style.clone(), frameIndex: i),
            );
          }
        }
      }

      final ({ExportResult result, List<String> exportedCameras}) outcome =
          await _exporter.exportBatch(
            jobs: jobs,
            options: options,
            isCancelled: () => _exportCancelRequested,
            onProgress: (ExportProgress next) {
              progress = next;
            },
          );
      _rememberExportedCameras(outcome.exportedCameras);
      return outcome.result;
    } finally {
      busy = false;
      _exportCancelRequested = false;
      if (!_disposed) {
        _pinAndLoadCamera(currentStyle.cameraId);
        notifyListeners();
      }
    }
  }

  Future<ExportResult> _exportCollage(ExportOptions options) async {
    await _ensureCollageMotionExtracted(activeOnly: true);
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
    if (_disposed) return;
    _disposed = true;
    _saveTimer?.cancel();
    _autoUpdateTimer?.cancel();
    _flushTransientStyleIfDirty(notify: false);
    _store.writeStateSync(_stateToJson());
    for (final RemovedPhotoEntry entry in _pendingRemoved.toList()) {
      finalizeRemovedPhoto(entry);
    }
    _stageLru.clear();
    _stageLoading.clear();
    deferDisposeImage(_cameraBgImage);
    _cameraBgImage = null;
    eyedropperActive.dispose();
    pendingReleasePrompt.dispose();
    availableUpdate.dispose();
    _motionProbing.clear();
    for (final PhotoItem photo in photos) {
      photo.dispose();
    }
    platform.setMotionPreviewCompletedListener(null);
    if (isMotionPreviewActive) {
      _motionPreviewSeq++;
      unawaited(platform.stopMotionPreview());
    }
    exportProgress.dispose();
    importProgress.dispose();
    stageRevision.dispose();
    motionPreview.dispose();
    preferences.dispose();
    recentCameras.dispose();
    favoriteCameras.dispose();
    customFonts.dispose();
    customCameras.dispose();
    super.dispose();
  }
}
