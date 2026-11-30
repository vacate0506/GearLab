import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../app/app_preferences.dart';
import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/exif_metadata.dart';
import '../../domain/export_naming.dart';
import '../../domain/models.dart';
import '../../domain/poster_renderer.dart';
import '../../domain/watermark_renderer.dart';
import '../../platform/app_platform.dart';
import 'recent_cameras.dart';

class GearLabController extends ChangeNotifier {
  GearLabController(this.platform);

  final AppPlatform platform;

  final List<PhotoItem> photos = <PhotoItem>[];
  int selectedIndex = -1;
  bool syncAll = true;
  bool busy = false;
  ExportProgress progress = const ExportProgress();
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
  File? _stateFile;
  Directory? _libraryDir;
  bool _restoring = false;
  bool _writingState = false;
  bool _stateDirty = false;
  bool _exportCancelRequested = false;

  bool get exportCancelling => _exportCancelRequested;

  /// Signals an in-flight export batch to stop cleanly at the next checkpoint.
  void cancelExport() {
    if (!busy || _exportCancelRequested) return;
    _exportCancelRequested = true;
    notifyListeners();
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

    if (backgroundCameras) {
      unawaited(
        CameraCatalog.loadRemaining(
          priorityId: currentStyle.cameraId,
          batchSize: 3,
        ),
      );
    } else {
      await CameraCatalog.load();
    }
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (_restoring) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 350), persistNow);
  }

  Future<void> persistNow() async {
    _saveTimer?.cancel();
    if (_stateFile == null) return;
    if (_writingState) {
      _stateDirty = true;
      return;
    }
    _writingState = true;
    try {
      final String json = jsonEncode(_stateToJson());
      await _stateFile!.parent.create(recursive: true);
      final File temp = File('${_stateFile!.path}.tmp');
      await temp.writeAsString(json, flush: true);
      if (await _stateFile!.exists()) {
        await _stateFile!.delete();
      }
      await temp.rename(_stateFile!.path);
    } catch (e) {
      debugPrint('GEARLAB state save error: $e');
    } finally {
      _writingState = false;
      if (_stateDirty) {
        _stateDirty = false;
        unawaited(persistNow());
      }
    }
  }

  void _persistStateSync() {
    if (_stateFile == null) return;
    try {
      _stateFile!.parent.createSync(recursive: true);
      _stateFile!.writeAsStringSync(jsonEncode(_stateToJson()), flush: true);
    } catch (_) {
      // Ignore shutdown persistence failures.
    }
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
      'currentStyle': _styleToJson(currentStyle),
      'photos': photos
          .map(
            (PhotoItem photo) => <String, dynamic>{
              'path': photo.path,
              'name': photo.name,
              'managed': photo.managed,
              'exif': photo.exif.toJson(),
              'style': _styleToJson(photo.style),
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

  Map<String, dynamic> _styleToJson(StyleSettings style) {
    final WatermarkSettings wm = style.watermark;
    return <String, dynamic>{
      'mode': style.mode.name,
      'cameraId': style.cameraId,
      'cameraScale': style.cameraScale,
      'showTitle': style.showTitle,
      'title': style.title,
      'subtitle': style.subtitle,
      'screenFit': style.screenFit == ScreenFitMode.fit ? 'fit' : 'fill',
      'screenGlare': style.screenGlare,
      'topColor': style.topColor.toARGB32(),
      'watermark': <String, dynamic>{
        'bgStyle': wm.bgStyle.name,
        'bgColor': wm.bgColor.toARGB32(),
        'bgBlur': wm.bgBlur,
        'aspect': wm.aspect.name,
        'photoWidthRatio': wm.photoWidthRatio,
        'showRadius': wm.showRadius,
        'cornerRadius': wm.cornerRadius,
        'showShadow': wm.showShadow,
        'shadowBlur': wm.shadowBlur,
        'fieldOrder': wm.fieldOrder.map((WatermarkField f) => f.name).toList(),
        'enabledFields': wm.enabledFields
            .map((WatermarkField f) => f.name)
            .toList(),
        'customText': wm.customText,
        'textColor': ?wm.textColor?.toARGB32(),
        'use35mmFocal': wm.use35mmFocal,
        'textScale': wm.textScale,
        'bold': wm.bold,
        'italic': wm.italic,
      },
      'collage': <String, dynamic>{
        'template': style.collage.template.name,
        'aspect': style.collage.aspect.name,
        'bgColor': style.collage.bgColor.toARGB32(),
        'outerPadding': style.collage.outerPadding,
        'spacing': style.collage.spacing,
        'cornerRadius': style.collage.cornerRadius,
        'showHeader': style.collage.showHeader,
        'headerTitle': style.collage.headerTitle,
        'showNumbers': style.collage.showNumbers,
        'showBeforeAfterLabels': style.collage.showBeforeAfterLabels,
      },
    };
  }

  StyleSettings _styleFromJson(dynamic raw) {
    final StyleSettings style = StyleSettings();
    if (raw is! Map) return style;
    final Map map = raw;
    if (map['mode'] is String) {
      style.mode = ComposeMode.values.firstWhere(
        (ComposeMode m) => m.name == map['mode'],
        orElse: () => ComposeMode.camera,
      );
    }
    if (map['cameraId'] is String) {
      style.cameraId = CameraCatalog.find(map['cameraId'] as String).id;
    }
    if (map['cameraScale'] is num) {
      style.cameraScale = (map['cameraScale'] as num).toDouble();
    }
    if (map['showTitle'] is bool) style.showTitle = map['showTitle'] as bool;
    if (map['title'] is String) style.title = map['title'] as String;
    if (map['subtitle'] is String) style.subtitle = map['subtitle'] as String;
    if (map['screenFit'] == 'fit') style.screenFit = ScreenFitMode.fit;
    if (map['screenGlare'] is bool) {
      style.screenGlare = map['screenGlare'] as bool;
    }
    if (map['topColor'] is num) {
      style.topColor = Color((map['topColor'] as num).toInt());
    }
    final dynamic rawWm = map['watermark'];
    if (rawWm is Map) {
      final WatermarkSettings wm = style.watermark;
      if (rawWm['bgStyle'] == WatermarkBgStyle.solid.name) {
        wm.bgStyle = WatermarkBgStyle.solid;
      }
      if (rawWm['bgColor'] is num) {
        wm.bgColor = Color((rawWm['bgColor'] as num).toInt());
      }
      if (rawWm['bgBlur'] is num) {
        wm.bgBlur = (rawWm['bgBlur'] as num).toDouble();
      }
      if (rawWm['aspect'] is String) {
        wm.aspect = WatermarkAspect.values.firstWhere(
          (WatermarkAspect value) => value.name == rawWm['aspect'],
          orElse: () => WatermarkAspect.original,
        );
      }
      if (rawWm['photoWidthRatio'] is num) {
        wm.photoWidthRatio = (rawWm['photoWidthRatio'] as num).toDouble();
      }
      if (rawWm['showRadius'] is bool) {
        wm.showRadius = rawWm['showRadius'] as bool;
      }
      if (rawWm['cornerRadius'] is num) {
        wm.cornerRadius = (rawWm['cornerRadius'] as num).toDouble();
      }
      if (rawWm['showShadow'] is bool) {
        wm.showShadow = rawWm['showShadow'] as bool;
      }
      if (rawWm['shadowBlur'] is num) {
        wm.shadowBlur = (rawWm['shadowBlur'] as num).toDouble();
      }
      if (rawWm['fieldOrder'] is List) {
        final List<WatermarkField> parsedOrder = <WatermarkField>[];
        for (final dynamic rawField in rawWm['fieldOrder'] as List) {
          if (rawField is! String) continue;
          for (final WatermarkField f in WatermarkField.values) {
            if (f.name == rawField && !parsedOrder.contains(f)) {
              parsedOrder.add(f);
            }
          }
        }
        wm.fieldOrder = parsedOrder;
      }
      if (rawWm['enabledFields'] is List) {
        final Set<WatermarkField> parsedEnabled = <WatermarkField>{};
        for (final dynamic rawField in rawWm['enabledFields'] as List) {
          if (rawField is! String) continue;
          for (final WatermarkField f in WatermarkField.values) {
            if (f.name == rawField) parsedEnabled.add(f);
          }
        }
        wm.enabledFields = parsedEnabled;
      }
      if (rawWm['customText'] is String) {
        wm.customText = rawWm['customText'] as String;
      }
      if (rawWm['textColor'] is num) {
        wm.textColor = Color((rawWm['textColor'] as num).toInt());
      } else {
        wm.textColor = null;
      }
      if (rawWm['use35mmFocal'] is bool) {
        wm.use35mmFocal = rawWm['use35mmFocal'] as bool;
      }
      if (rawWm['textScale'] is num) {
        wm.textScale = (rawWm['textScale'] as num).toDouble();
      }
      if (rawWm['bold'] is bool) wm.bold = rawWm['bold'] as bool;
      if (rawWm['italic'] is bool) wm.italic = rawWm['italic'] as bool;
    }
    final dynamic rawCol = map['collage'];
    if (rawCol is Map) {
      final CollageSettings col = style.collage;
      if (rawCol['template'] is String) {
        final String rawTpl = rawCol['template'] as String;
        col.template = rawTpl == 'grid9Dark'
            ? CollageTemplate.grid9
            : CollageTemplate.values.firstWhere(
                (CollageTemplate v) => v.name == rawTpl,
                orElse: () => CollageTemplate.grid9,
              );
      }
      if (rawCol['aspect'] is String) {
        col.aspect = CollageAspect.values.firstWhere(
          (CollageAspect v) => v.name == rawCol['aspect'],
          orElse: () => CollageAspect.r1x1,
        );
      }
      if (rawCol['bgColor'] is num) {
        col.bgColor = Color((rawCol['bgColor'] as num).toInt());
      }
      if (rawCol['outerPadding'] is num) {
        col.outerPadding = (rawCol['outerPadding'] as num).toDouble();
      }
      if (rawCol['spacing'] is num) {
        col.spacing = (rawCol['spacing'] as num).toDouble();
      }
      if (rawCol['cornerRadius'] is num) {
        col.cornerRadius = (rawCol['cornerRadius'] as num).toDouble();
      }
      if (rawCol['showHeader'] is bool) {
        col.showHeader = rawCol['showHeader'] as bool;
      }
      if (rawCol['headerTitle'] is String) {
        col.headerTitle = rawCol['headerTitle'] as String;
      }
      if (rawCol['showNumbers'] is bool) {
        col.showNumbers = rawCol['showNumbers'] as bool;
      }
      if (rawCol['showBeforeAfterLabels'] is bool) {
        col.showBeforeAfterLabels = rawCol['showBeforeAfterLabels'] as bool;
      }
    }
    style.clamp();
    return style;
  }

  Future<Directory> _appDataDirectory() async {
    return Directory(await platform.appDataDirectory());
  }

  Future<({List<dynamic> rawPhotos, int savedIndex})> _restoreMetadata() async {
    _restoring = true;
    List<dynamic> rawPhotos = const <dynamic>[];
    int savedIndex = -1;
    try {
      final Directory support = await _appDataDirectory();
      _stateFile = File(p.join(support.path, 'state.json'));
      _libraryDir = Directory(p.join(support.path, 'photos'));
      debugPrint('GEARLAB state file: ${_stateFile!.path}');
      if (!await _stateFile!.exists()) {
        return (rawPhotos: rawPhotos, savedIndex: savedIndex);
      }
      final dynamic decoded = jsonDecode(await _stateFile!.readAsString());
      if (decoded is! Map) {
        return (rawPhotos: rawPhotos, savedIndex: savedIndex);
      }
      final Map state = decoded;
      preferences.value = AppPreferences.fromJson(state['preferences']);
      recentCameras.value = _cameraIdsFrom(state['recentCameras'])
          .take(kRecentCameraLimit)
          .toList(growable: false);
      favoriteCameras.value = _cameraIdsFrom(state['favoriteCameras']);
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
      currentStyle = _styleFromJson(state['currentStyle']);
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
    try {
      photos.clear();
      selectedIndex = -1;
      for (int i = 0; i < rawPhotos.length; i++) {
        final dynamic rawPhoto = rawPhotos[i];
        if (rawPhoto is! Map) continue;
        final String? path = rawPhoto['path'] as String?;
        if (path == null || !await File(path).exists()) continue;
        try {
          final Uint8List rawBytes = await File(path).readAsBytes();
          final ui.Image image = await _decode(rawBytes);
          final PhotoExif restoredExif = rawPhoto['exif'] is Map
              ? PhotoExif.fromJson(rawPhoto['exif'])
              : extractPhotoExif(rawBytes);
          final StyleSettings restoredStyle = syncAll
              ? currentStyle.clone()
              : _styleFromJson(rawPhoto['style']);
          final PhotoItem photo = PhotoItem(
            path: path,
            name: rawPhoto['name'] is String
                ? rawPhoto['name'] as String
                : p.basename(path),
            image: image,
            style: restoredStyle,
            exif: restoredExif,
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
            } else if (photos.length - 1 == savedIndex) {
              selectedIndex = savedIndex;
              if (!syncAll) currentStyle = photo.style.clone();
            }
            notifyListeners();
            await Future<void>.delayed(const Duration(milliseconds: 8));
          }
        } catch (_) {
          // Skip missing or corrupt image files.
        }
      }
      selectedIndex = photos.isEmpty
          ? -1
          : (savedIndex < 0 ? 0 : savedIndex.clamp(0, photos.length - 1).toInt());
      if (syncAll) {
        _copyStyleToAll();
      } else if (selectedPhoto != null) {
        currentStyle = selectedPhoto!.style.clone();
      }
    } catch (_) {
      // Ignore unexpected restore errors so startup never stalls.
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<int> pickImages() async {
    final List<String> paths = await platform.pickImagePaths();
    if (paths.isEmpty) return 0;
    return addPaths(paths);
  }

  Future<Directory> _libraryDirectory() async {
    final Directory? cached = _libraryDir;
    if (cached != null) {
      await cached.create(recursive: true);
      return cached;
    }
    final Directory support = await _appDataDirectory();
    final Directory directory = Directory(p.join(support.path, 'photos'));
    await directory.create(recursive: true);
    _libraryDir = directory;
    return directory;
  }

  Future<String?> _copyToLibrary(String source) async {
    try {
      final Directory library = await _libraryDirectory();
      final String extension = p.extension(source);
      final String base = safeFilePart(p.basenameWithoutExtension(source));
      final String name =
          '${DateTime.now().microsecondsSinceEpoch}_${base.length > 48 ? base.substring(0, 48) : base}$extension';
      final File destination = File(p.join(library.path, name));
      await File(source).copy(destination.path);
      return destination.path;
    } catch (_) {
      return null;
    }
  }

  Future<int> addPaths(List<String> paths) async {
    final List<String> expanded = <String>[];
    for (final String path in paths) {
      final Directory directory = Directory(path);
      if (directory.existsSync()) {
        final List<File> found =
            directory
                .listSync(recursive: true, followLinks: false)
                .whereType<File>()
                .where((File file) => _isSupportedImage(file.path))
                .toList()
              ..sort(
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
        final ui.Image image = await _decode(bytes);
        final PhotoExif exif = extractPhotoExif(bytes);
        final String? stored = await _copyToLibrary(path);
        final PhotoItem item = PhotoItem(
          path: stored ?? path,
          name: p.basename(path),
          image: image,
          style: currentStyle.clone(),
          exif: exif,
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
    if (!syncAll) currentStyle.copyFrom(selectedPhoto!.style);
    notifyListeners();
    return added.length;
  }

  Future<ui.Image> _decode(Uint8List bytes, {int maxWidth = 1600}) async {
    final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
      bytes,
    );
    final ui.ImageDescriptor descriptor = await ui.ImageDescriptor.encoded(
      buffer,
    );
    final int? targetWidth = descriptor.width > maxWidth ? maxWidth : null;
    final ui.Codec codec = await descriptor.instantiateCodec(
      targetWidth: targetWidth,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return frame.image;
  }

  Future<({ui.Image image, bool owned})> _loadExportSource(
    PhotoItem photo, {
    required int maxEdge,
  }) async {
    try {
      final File file = File(photo.path);
      if (await file.exists()) {
        final Uint8List raw = await file.readAsBytes();
        final ui.Image full = await _decode(raw, maxWidth: maxEdge);
        return (image: full, owned: true);
      }
    } catch (_) {
      // Fall back to the already-decoded library image.
    }
    return (image: photo.image, owned: false);
  }

  void selectPhoto(int index) {
    if (index < 0 || index >= photos.length) return;
    selectedIndex = index;
    if (!syncAll) currentStyle.copyFrom(photos[index].style);
    notifyListeners();
  }

  void removePhoto(int index) {
    if (index < 0 || index >= photos.length) return;
    final PhotoItem removed = photos.removeAt(index);
    _deleteManagedFile(removed);
    removed.dispose();
    if (photos.isEmpty) {
      selectedIndex = -1;
    } else if (selectedIndex >= photos.length) {
      selectedIndex = photos.length - 1;
    } else if (index < selectedIndex) {
      selectedIndex -= 1;
    }
    if (!syncAll && selectedPhoto != null) {
      currentStyle.copyFrom(selectedPhoto!.style);
    }
    notifyListeners();
  }

  void clearPhotos() {
    for (final PhotoItem photo in photos) {
      _deleteManagedFile(photo);
      photo.dispose();
    }
    photos.clear();
    selectedIndex = -1;
    notifyListeners();
  }

  void _deleteManagedFile(PhotoItem photo) {
    if (!photo.managed) return;
    try {
      final File file = File(photo.path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // A locked library file can be cleaned up on a later run.
    }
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

  static List<String> _cameraIdsFrom(dynamic raw) {
    if (raw is! List) return const <String>[];
    final List<String> ids = <String>[];
    for (final dynamic value in raw) {
      if (value is! String) continue;
      final bool known = CameraCatalog.all.any(
        (CameraTemplate template) => template.id == value,
      );
      if (known && !ids.contains(value)) ids.add(value);
    }
    return List<String>.unmodifiable(ids);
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
      final int activeCount = photos.where((PhotoItem p) => p.exportSelected).length;
      if (activeCount <= 1) return;
      target.exportSelected = false;
    } else {
      target.exportSelected = true;
    }
    notifyListeners();
  }

  void movePhoto(int index, int delta) {
    final int next = index + delta;
    if (index < 0 || index >= photos.length || next < 0 || next >= photos.length) {
      return;
    }
    final PhotoItem item = photos.removeAt(index);
    photos.insert(next, item);
    if (selectedIndex == index) {
      selectedIndex = next;
    } else if (selectedIndex == next) {
      selectedIndex = index;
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

  void resetStyle() {
    final ComposeMode activeMode = currentStyle.mode;
    currentStyle = StyleSettings(mode: activeMode);
    _commitStyle();
  }

  void _copyStyleToAll() {
    for (final PhotoItem photo in photos) {
      photo.style = currentStyle.clone();
    }
  }

  void _copyStyleToSelected() {
    final PhotoItem? photo = selectedPhoto;
    if (photo != null) photo.style = currentStyle.clone();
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
    notifyListeners();

    final List<_ExportJob> jobs = <_ExportJob>[];
    if (options.scope == ExportScope.current) {
      final PhotoItem? photo = selectedPhoto;
      if (photo != null) {
        jobs.add(_ExportJob(photo, currentStyle.clone()));
      }
    } else {
      for (final PhotoItem photo in photos) {
        if (options.scope == ExportScope.selected && !photo.exportSelected) {
          continue;
        }
        jobs.add(_ExportJob(photo, photo.style.clone()));
      }
    }

    String activeFolder = options.folder;
    String? notice;
    Directory folder = Directory(activeFolder);
    try {
      await folder.create(recursive: true);
    } catch (e) {
      busy = false;
      _exportCancelRequested = false;
      notifyListeners();
      return ExportResult(
        files: const <String>[],
        folder: activeFolder,
        errors: <String>['create folder: $e'],
        notice: notice,
      );
    }

    final int requestedWidth = options.width > 0 ? options.width : 2160;
    final int jpgQuality = options.quality.clamp(60, 100);
    final double maxEdge = platform.isAndroid ? 4096.0 : 6400.0;
    final List<String> files = <String>[];
    final List<String> errors = <String>[];
    final List<String> exportedCameras = <String>[];
    int gallerySaved = 0;
    bool cancelled = false;

    // Strict serial queue: render, encode, save, and immediately release every
    // canvas/image/pixel buffer for one photo before starting the next.
    for (int i = 0; i < jobs.length; i++) {
      if (_exportCancelRequested) {
        cancelled = true;
        break;
      }
      final _ExportJob job = jobs[i];
      progress = ExportProgress(
        done: i,
        total: jobs.length,
        message: '',
        currentFile: job.photo.name,
      );
      notifyListeners();

      try {
        final CameraTemplate cameraTemplate = CameraCatalog.find(
          job.style.cameraId,
        );
        final ({String path, String activeFolder, String? notice}) written =
            await _renderAndWriteJobJpg(
              index: i,
              job: job,
              cameraTemplate: cameraTemplate,
              requestedWidth: requestedWidth,
              maxEdge: maxEdge,
              quality: jpgQuality,
              activeFolder: activeFolder,
              existingNotice: notice,
            );
        if (_exportCancelRequested) {
          try {
            final File partial = File(written.path);
            if (await partial.exists()) await partial.delete();
          } catch (_) {
            // Best-effort cleanup of cancelled job output.
          }
          cancelled = true;
          break;
        }
        if (written.activeFolder != activeFolder) {
          activeFolder = written.activeFolder;
          folder = Directory(activeFolder);
        }
        notice = written.notice;
        files.add(written.path);
        if (platform.usesGallery) {
          final int saved = await platform.saveToGallery(written.path);
          gallerySaved += saved;
          if (saved == 0) {
            errors.add('${job.photo.name}: gallery save failed');
          } else {
            exportedCameras.add(cameraTemplate.id);
          }
        } else {
          exportedCameras.add(cameraTemplate.id);
        }
      } on _ExportCancelledException {
        cancelled = true;
        break;
      } catch (e) {
        errors.add('${job.photo.name}: $e');
      }

      if (_exportCancelRequested) {
        cancelled = true;
        break;
      }

      // Yield between photos in a batch so Skia/Impeller GPU surfaces and Dart
      // heap buffers from the completed photo are reclaimed before the next.
      if (i + 1 < jobs.length) {
        await Future<void>.delayed(const Duration(milliseconds: 24));
      }
    }

    progress = ExportProgress(
      done: cancelled ? files.length : jobs.length,
      total: jobs.length,
      message: '',
    );
    _rememberExportedCameras(exportedCameras);
    busy = false;
    _exportCancelRequested = false;
    notifyListeners();
    return ExportResult(
      files: files,
      folder: platform.usesGallery ? 'GearLab' : folder.path,
      errors: errors,
      gallerySaved: gallerySaved,
      notice: notice,
      cancelled: cancelled,
    );
  }

  /// Renders a single photo to an off-screen canvas, reads raw pixels,
  /// immediately disposes the GPU [ui.Image] (and any temporary high-res
  /// decoded source), and writes JPG via the native platform encoder (Windows
  /// WIC / Android libjpeg-turbo) with a Dart isolate fallback.
  Future<({String path, String activeFolder, String? notice})>
  _renderAndWriteJobJpg({
    required int index,
    required _ExportJob job,
    required CameraTemplate cameraTemplate,
    required int requestedWidth,
    required double maxEdge,
    required int quality,
    required String activeFolder,
    required String? existingNotice,
  }) async {
    final bool needHighResSource = requestedWidth > job.photo.image.width;
    final ({ui.Image image, bool owned}) source = needHighResSource
        ? await _loadExportSource(
            job.photo,
            maxEdge: math.min(requestedWidth, maxEdge.round()),
          )
        : (image: job.photo.image, owned: false);

    ui.Image? rendered;
    final String modelPart;
    try {
      if (_exportCancelRequested) throw const _ExportCancelledException();
      final double sourceAspect =
          source.image.width / math.max(1, source.image.height);
      if (job.style.mode == ComposeMode.watermark) {
        final List<String> lines = resolveWatermarkTextLines(
          settings: job.style.watermark,
          exif: job.photo.exif,
          fallbackTemplate: cameraTemplate,
        );
        final WatermarkPlan probe = WatermarkPlan.compute(
          outputWidth: requestedWidth.toDouble(),
          photoAspect: sourceAspect,
          settings: job.style.watermark,
          lineCount: lines.length,
        );
        final double longest = math.max(probe.canvasWidth, probe.canvasHeight);
        final double safeWidth = longest > maxEdge
            ? (requestedWidth * (maxEdge / longest)).roundToDouble()
            : requestedWidth.toDouble();
        final WatermarkPlan plan = WatermarkPlan.compute(
          outputWidth: safeWidth,
          photoAspect: sourceAspect,
          settings: job.style.watermark,
          lineCount: lines.length,
        );
        rendered = await renderWatermark(
          plan: plan,
          settings: job.style.watermark,
          exif: job.photo.exif,
          fallbackTemplate: cameraTemplate,
          photo: source.image,
        ).timeout(const Duration(seconds: 25));
        modelPart = lines.isNotEmpty ? lines.first : 'Watermark';
      } else {
        final double safeAspect = sourceAspect.clamp(0.35, 3.0);
        final double maxWidthForHeight = maxEdge * safeAspect / 2.0;
        final double targetWidth = math.min(
          requestedWidth.toDouble(),
          math.min(maxEdge, maxWidthForHeight),
        );
        final PosterPlan plan = PosterPlan.forWidth(targetWidth, sourceAspect);
        final ui.Image? cameraImage =
            CameraCatalog.images[cameraTemplate.id] ??
            await CameraCatalog.loadOne(cameraTemplate.id);
        rendered = await renderPoster(
          plan: plan,
          style: job.style,
          template: cameraTemplate,
          camera: cameraImage,
          photo: source.image,
        ).timeout(const Duration(seconds: 25));
        modelPart = cameraTemplate.model;
      }
    } finally {
      if (source.owned) source.image.dispose();
    }

    final int outWidth = rendered.width;
    final int outHeight = rendered.height;
    final Uint8List rgba;
    try {
      if (_exportCancelRequested) throw const _ExportCancelledException();
      final ByteData? data = await rendered
          .toByteData(format: ui.ImageByteFormat.rawRgba)
          .timeout(const Duration(seconds: 25));
      if (data == null) throw StateError('Pixel read failed');
      rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      // Immediately release GPU canvas image before starting JPG encoding.
      rendered.dispose();
      rendered = null;
    }

    if (_exportCancelRequested) throw const _ExportCancelledException();

    final String stem = exportFileStem(
      index: index,
      photoName: job.photo.name,
      cameraModel: modelPart,
    );
    File targetFor(String folderPath) {
      return File(
        p.join(
          folderPath,
          uniqueExportFileName(
            stem: stem,
            extension: 'jpg',
            exists: (String name) =>
                File(p.join(folderPath, name)).existsSync(),
          ),
        ),
      );
    }

    String outFolder = activeFolder;
    String? notice = existingNotice;
    File target = targetFor(outFolder);

    // Fast path: native OS encoder (Windows WIC / Android libjpeg-turbo).
    final bool nativeOk = await platform.encodeRgbaToJpgFile(
      rgba: rgba,
      width: outWidth,
      height: outHeight,
      quality: quality,
      path: target.path,
    );
    if (nativeOk) {
      return (path: target.path, activeFolder: outFolder, notice: notice);
    }

    // Fallback path: Dart isolate JPG encoding + write (with folder fallback).
    final Uint8List jpgBytes = await compute(
      _encodeJpeg,
      _JpegJob(
        TransferableTypedData.fromList(<Uint8List>[rgba]),
        outWidth,
        outHeight,
        quality,
      ),
    );
    try {
      await target.writeAsBytes(jpgBytes, flush: true);
    } catch (e) {
      if (platform.usesGallery) rethrow;
      debugPrint('GEARLAB export: write to $outFolder failed: $e');
      final String fallback = await defaultExportFolder();
      if (fallback == outFolder) rethrow;
      notice ??= fallback;
      outFolder = fallback;
      await Directory(outFolder).create(recursive: true);
      debugPrint('GEARLAB export: fell back to $fallback');
      target = targetFor(outFolder);
      await target.writeAsBytes(jpgBytes, flush: true);
    }
    return (path: target.path, activeFolder: outFolder, notice: notice);
  }

  Future<ExportResult> _exportCollage(ExportOptions options) async {
    busy = true;
    _exportCancelRequested = false;
    progress = const ExportProgress(done: 0, total: 1);
    notifyListeners();

    final List<PhotoItem> items = collagePhotos;
    if (items.isEmpty) {
      busy = false;
      _exportCancelRequested = false;
      notifyListeners();
      return ExportResult(
        files: const <String>[],
        folder: options.folder,
        errors: const <String>['no photos'],
      );
    }

    String activeFolder = options.folder;
    String? notice;
    Directory folder = Directory(activeFolder);
    try {
      await folder.create(recursive: true);
    } catch (e) {
      busy = false;
      _exportCancelRequested = false;
      notifyListeners();
      return ExportResult(
        files: const <String>[],
        folder: activeFolder,
        errors: <String>['create folder: $e'],
      );
    }

    final List<String> files = <String>[];
    final List<String> errors = <String>[];
    int gallerySaved = 0;
    bool cancelled = false;

    final CollageSettings colSettings = currentStyle.collage.clone();
    final int requestedWidth = options.width > 0 ? options.width : 2160;
    final int jpgQuality = options.quality.clamp(60, 100);
    final double maxEdge = platform.isAndroid
        ? 4096.0
        : (colSettings.template == CollageTemplate.longHorizontal
              ? 8192.0
              : 6400.0);
    final List<ui.Image> images = <ui.Image>[];
    final List<ui.Image> ownedImages = <ui.Image>[];

    try {
      progress = ExportProgress(
        done: 0,
        total: 1,
        currentFile: items.first.name,
      );
      notifyListeners();

      final int perImageCap = items.length >= 6 ? 1600 : 2400;
      for (final PhotoItem item in items) {
        if (_exportCancelRequested) throw const _ExportCancelledException();
        if (requestedWidth > item.image.width && item.image.width < perImageCap) {
          final ({ui.Image image, bool owned}) loaded = await _loadExportSource(
            item,
            maxEdge: perImageCap,
          );
          images.add(loaded.image);
          if (loaded.owned) ownedImages.add(loaded.image);
        } else {
          images.add(item.image);
        }
      }

      if (_exportCancelRequested) throw const _ExportCancelledException();
      final List<double> aspects = images
          .map((ui.Image im) => im.width / math.max(1, im.height))
          .toList(growable: false);
      double targetWidth = requestedWidth.toDouble();
      final CollagePlan probe = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );
      if (colSettings.template == CollageTemplate.longHorizontal &&
          probe.canvasHeight < requestedWidth) {
        // Scale horizontal strips up so each photo keeps healthy vertical
        // resolution before applying the GPU-safe longest-edge cap.
        targetWidth = (targetWidth * (requestedWidth / math.max(1.0, probe.canvasHeight)))
            .roundToDouble();
      }
      final CollagePlan scaledProbe = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );
      final double longest = math.max(
        scaledProbe.canvasWidth,
        scaledProbe.canvasHeight,
      );
      if (longest > maxEdge) {
        targetWidth = (targetWidth * (maxEdge / longest)).roundToDouble();
      }
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );

      ui.Image? rendered = await renderCollage(
        plan: plan,
        settings: colSettings,
        photos: images,
      ).timeout(const Duration(seconds: 25));
      final int outW = rendered.width;
      final int outH = rendered.height;
      final Uint8List rgba;
      try {
        if (_exportCancelRequested) throw const _ExportCancelledException();
        final ByteData? data = await rendered
            .toByteData(format: ui.ImageByteFormat.rawRgba)
            .timeout(const Duration(seconds: 25));
        if (data == null) throw StateError('Pixel read failed');
        rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        rendered.dispose();
        rendered = null;
        for (final ui.Image owned in ownedImages) {
          owned.dispose();
        }
        ownedImages.clear();
      }

      if (_exportCancelRequested) throw const _ExportCancelledException();
      final String stem = exportFileStem(
        index: 0,
        photoName: 'collage_${items.length}p',
        cameraModel: colSettings.template.name,
      );
      File targetFor(String folderPath) => File(
        p.join(
          folderPath,
          uniqueExportFileName(
            stem: stem,
            extension: 'jpg',
            exists: (String name) =>
                File(p.join(folderPath, name)).existsSync(),
          ),
        ),
      );
      File target = targetFor(activeFolder);
      final bool nativeOk = await platform.encodeRgbaToJpgFile(
        rgba: rgba,
        width: outW,
        height: outH,
        quality: jpgQuality,
        path: target.path,
      );
      if (_exportCancelRequested) {
        try {
          if (await target.exists()) await target.delete();
        } catch (_) {}
        throw const _ExportCancelledException();
      }
      if (!nativeOk) {
        final Uint8List bytes = await compute(
          _encodeJpeg,
          _JpegJob(
            TransferableTypedData.fromList(<Uint8List>[rgba]),
            outW,
            outH,
            jpgQuality,
          ),
        );
        if (_exportCancelRequested) throw const _ExportCancelledException();
        try {
          await target.writeAsBytes(bytes, flush: true);
        } catch (e) {
          if (platform.usesGallery) rethrow;
          final String fallback = await defaultExportFolder();
          if (fallback == activeFolder) rethrow;
          notice = fallback;
          activeFolder = fallback;
          folder = Directory(activeFolder);
          await folder.create(recursive: true);
          target = targetFor(activeFolder);
          await target.writeAsBytes(bytes, flush: true);
        }
      }
      files.add(target.path);
      if (platform.usesGallery) {
        final int saved = await platform.saveToGallery(target.path);
        gallerySaved += saved;
        if (saved == 0) errors.add('collage: gallery save failed');
      }
    } on _ExportCancelledException {
      cancelled = true;
    } catch (error) {
      errors.add('collage: $error');
    } finally {
      for (final ui.Image owned in ownedImages) {
        owned.dispose();
      }
    }

    progress = ExportProgress(done: cancelled ? 0 : 1, total: 1);
    busy = false;
    _exportCancelRequested = false;
    notifyListeners();
    return ExportResult(
      files: files,
      folder: platform.usesGallery ? 'GearLab' : folder.path,
      errors: errors,
      gallerySaved: gallerySaved,
      notice: notice,
      cancelled: cancelled,
    );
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

  static bool _isSupportedImage(String path) {
    final String ext = p.extension(path).toLowerCase();
    return const <String>{
      '.jpg',
      '.jpeg',
      '.png',
      '.bmp',
      '.tif',
      '.tiff',
    }.contains(ext);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _persistStateSync();
    for (final PhotoItem photo in photos) {
      photo.dispose();
    }
    super.dispose();
  }
}

class _ExportCancelledException implements Exception {
  const _ExportCancelledException();
}

class _ExportJob {
  _ExportJob(this.photo, this.style);
  final PhotoItem photo;
  final StyleSettings style;
}

class _JpegJob {
  const _JpegJob(this.rgba, this.width, this.height, this.quality);
  final TransferableTypedData rgba;
  final int width;
  final int height;
  final int quality;
}

Uint8List _encodeJpeg(_JpegJob job) {
  final Uint8List bytes = job.rgba.materialize().asUint8List();
  final img.Image image = img.Image.fromBytes(
    width: job.width,
    height: job.height,
    bytes: bytes.buffer,
    bytesOffset: bytes.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(
    img.encodeJpg(
      image,
      quality: job.quality,
      chroma: img.JpegChroma.yuv420,
    ),
  );
}
