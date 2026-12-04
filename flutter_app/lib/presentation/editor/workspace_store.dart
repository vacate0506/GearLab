import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color, Offset;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../domain/catalog.dart';
import '../../domain/export_naming.dart';
import '../../domain/models.dart';
import '../../platform/app_platform.dart';

/// Persists workspace state (`state.json`) and manages copied photo library
/// files under the application data directory.
class WorkspaceStore {
  WorkspaceStore(this.platform);

  final AppPlatform platform;

  File? _stateFile;
  Directory? _libraryDir;
  bool _writingState = false;
  bool _stateDirty = false;
  Map<String, dynamic> Function()? _pendingStateProvider;

  Future<Directory> _appDataDirectory() async {
    return Directory(await platform.appDataDirectory());
  }

  /// Ensures state/library paths are initialized and reads the saved state map,
  /// returning null if no valid state file exists yet.
  Future<Map<String, dynamic>?> readState() async {
    final Directory support = await _appDataDirectory();
    _stateFile = File(p.join(support.path, 'state.json'));
    _libraryDir = Directory(p.join(support.path, 'photos'));
    debugPrint('GEARLAB state file: ${_stateFile!.path}');
    if (!await _stateFile!.exists()) return null;
    final dynamic decoded = jsonDecode(await _stateFile!.readAsString());
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  /// Atomically writes [stateProvider()] to `state.json`, coalescing concurrent
  /// write requests so only the latest snapshot is persisted.
  Future<void> writeState(Map<String, dynamic> Function() stateProvider) async {
    if (_stateFile == null) return;
    if (_writingState) {
      _stateDirty = true;
      _pendingStateProvider = stateProvider;
      return;
    }
    _writingState = true;
    try {
      final String json = jsonEncode(stateProvider());
      await _stateFile!.parent.create(recursive: true);
      final File temp = File('${_stateFile!.path}.tmp');
      await temp.writeAsString(json, flush: true);
      try {
        await temp.rename(_stateFile!.path);
      } on FileSystemException {
        if (await _stateFile!.exists()) {
          await _stateFile!.delete();
        }
        await temp.rename(_stateFile!.path);
      }
    } catch (e) {
      debugPrint('GEARLAB state save error: $e');
    } finally {
      _writingState = false;
      if (_stateDirty) {
        _stateDirty = false;
        final Map<String, dynamic> Function()? next = _pendingStateProvider;
        _pendingStateProvider = null;
        if (next != null) {
          unawaited(writeState(next));
        }
      }
    }
  }

  /// Synchronous best-effort persistence used during controller disposal.
  void writeStateSync(Map<String, dynamic> state) {
    if (_stateFile == null) return;
    try {
      _stateFile!.parent.createSync(recursive: true);
      _stateFile!.writeAsStringSync(jsonEncode(state), flush: true);
    } catch (_) {
      // Ignore shutdown persistence failures.
    }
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

  Future<String?> writeToLibrary(String source, Uint8List bytes) async {
    try {
      final Directory library = await _libraryDirectory();
      final String extension = p.extension(source);
      final String base = safeFilePart(p.basenameWithoutExtension(source));
      final String name =
          '${DateTime.now().microsecondsSinceEpoch}_${base.length > 48 ? base.substring(0, 48) : base}$extension';
      final File destination = File(p.join(library.path, name));
      await destination.writeAsBytes(bytes, flush: false);
      return destination.path;
    } catch (_) {
      return null;
    }
  }

  Future<String?> copyToLibrary(String source) async {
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

  void deleteManagedFile(PhotoItem photo) {
    if (!photo.managed) return;
    try {
      final File file = File(photo.path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // A locked library file can be cleaned up on a later run.
    }
  }

  /// Removes unreferenced files left behind in the managed `photos/` directory
  /// (e.g. after a crash). Skips files modified within [minAge] to avoid racing
  /// with an in-flight import.
  Future<int> cleanupOrphanPhotos(
    Set<String> activePaths, {
    Duration minAge = const Duration(seconds: 60),
  }) async {
    try {
      final Directory? library = _libraryDir;
      if (library == null || !await library.exists()) return 0;
      final Set<String> normalizedActive = activePaths
          .map((String path) => p.normalize(path).toLowerCase())
          .toSet();
      final DateTime cutoff = DateTime.now().subtract(minAge);
      int removed = 0;
      await for (final FileSystemEntity entity in library.list(
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final String normalized = p.normalize(entity.path).toLowerCase();
        if (normalizedActive.contains(normalized)) continue;
        try {
          final FileStat stat = await entity.stat();
          if (stat.modified.isAfter(cutoff)) continue;
          await entity.delete();
          removed++;
        } catch (_) {
          // Best-effort cleanup only.
        }
      }
      return removed;
    } catch (_) {
      return 0;
    }
  }

  static Map<String, dynamic> styleToJson(StyleSettings style) {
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
        'layout': wm.layout.name,
        'font': wm.font.name,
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
        'beforeLabel': style.collage.beforeLabel,
        'afterLabel': style.collage.afterLabel,
        if (style.collage.cellCropAlign.isNotEmpty)
          'cellCropAlign': style.collage.cellCropAlign.map(
            (String k, Offset v) => MapEntry<String, List<double>>(
              k,
              <double>[v.dx, v.dy],
            ),
          ),
      },
    };
  }

  static StyleSettings styleFromJson(dynamic raw) {
    final StyleSettings style = StyleSettings();
    if (raw is! Map) return style;
    final Map<dynamic, dynamic> map = raw;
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
      if (rawWm['layout'] is String) {
        wm.layout = WatermarkLayout.values.firstWhere(
          (WatermarkLayout v) => v.name == rawWm['layout'],
          orElse: () => WatermarkLayout.centered,
        );
      }
      if (rawWm['font'] is String) {
        wm.font = WatermarkFont.values.firstWhere(
          (WatermarkFont v) => v.name == rawWm['font'],
          orElse: () => WatermarkFont.system,
        );
      }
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
        for (final dynamic rawField in rawWm['fieldOrder'] as List<dynamic>) {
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
        for (final dynamic rawField
            in rawWm['enabledFields'] as List<dynamic>) {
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
      if (rawCol['beforeLabel'] is String) {
        col.beforeLabel = rawCol['beforeLabel'] as String;
      }
      if (rawCol['afterLabel'] is String) {
        col.afterLabel = rawCol['afterLabel'] as String;
      }
      if (rawCol['cellCropAlign'] is Map) {
        final Map<String, Offset> parsedAlign = <String, Offset>{};
        (rawCol['cellCropAlign'] as Map<dynamic, dynamic>).forEach((
          dynamic key,
          dynamic val,
        ) {
          if (key is String && val is List && val.length >= 2) {
            final dynamic dx = val[0];
            final dynamic dy = val[1];
            if (dx is num && dy is num) {
              parsedAlign[key] = Offset(dx.toDouble(), dy.toDouble());
            }
          }
        });
        col.cellCropAlign = parsedAlign;
      }
    }
    style.clamp();
    return style;
  }

  static List<String> cameraIdsFrom(dynamic raw) {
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
}
