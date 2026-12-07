import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/models.dart';
import 'app_platform.dart';

/// Android implementation. Export files are staged in the app cache and then
/// copied into the system gallery album `GearLab`.
class AndroidAppPlatform implements AppPlatform {
  static const MethodChannel _platformChannel = MethodChannel(
    'gearlab/platform',
  );

  VoidCallback? _motionPreviewCompletedListener;

  @override
  bool get isAndroid => true;

  @override
  bool get isWindows => false;

  @override
  bool get usesGallery => true;

  @override
  bool get supportsShare => true;

  @override
  bool get supportsDrop => false;

  @override
  bool get supportsOpenFolder => false;

  @override
  bool get supportsMotionPhoto => true;

  @override
  Future<String> appDataDirectory() async {
    try {
      final Directory directory = await getApplicationSupportDirectory();
      return directory.path;
    } catch (_) {
      try {
        return (await getApplicationDocumentsDirectory()).path;
      } catch (_) {
        return Directory.current.path;
      }
    }
  }

  @override
  Future<String> defaultExportFolder() async {
    final Directory base = await getTemporaryDirectory();
    final Directory target = Directory(p.join(base.path, 'GearLab'));
    await target.create(recursive: true);
    return target.path;
  }

  @override
  Future<bool> canWriteFolder(String path) async {
    try {
      final Directory directory = Directory(path);
      await directory.create(recursive: true);
      final File probe = File(
        p.join(
          directory.path,
          '.gearlab-write-${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      await probe.writeAsString('ok', flush: true);
      await probe.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<String>> pickImagePaths({String? dialogTitle}) async {
    try {
      final List<String>? nativePicked = await _platformChannel
          .invokeListMethod<String>('pickImagePaths');
      if (nativePicked != null) {
        return nativePicked;
      }
    } on MissingPluginException {
      // Fall back to file_picker only if running without native runner hook.
    } catch (_) {
      return const <String>[];
    }
    final List<PlatformFile> result = await FilePicker.pickFiles(
      type: FileType.image,
      dialogTitle: dialogTitle ?? 'Import photos',
    );
    return result
        .map((PlatformFile file) => file.path)
        .whereType<String>()
        .toList(growable: false);
  }

  @override
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async => null;

  @override
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {}

  @override
  Future<int> saveToGallery(String path) async {
    try {
      await Gal.putImage(path, album: 'GearLab').timeout(
        const Duration(seconds: 20),
      );
      return 1;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {
    if (paths.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        files: paths.map((String path) => XFile(path)).toList(growable: false),
        subject: subject,
        text: text,
      ),
    );
  }

  @override
  Future<bool> openFolder(String path) async => false;

  @override
  Future<bool> openUrl(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      final bool? ok = await _platformChannel.invokeMethod<bool>(
        'openUrl',
        url,
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> applyWindowAppearance({required bool dark}) async {}

  @override
  Future<void> applySystemBars({
    required Brightness brightness,
    required bool edgeToEdge,
  }) async {
    await SystemChrome.setEnabledSystemUIMode(
      edgeToEdge ? SystemUiMode.edgeToEdge : SystemUiMode.manual,
      overlays: edgeToEdge
          ? const <SystemUiOverlay>[]
          : SystemUiOverlay.values,
    );
    final Brightness iconBrightness = brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        statusBarBrightness: brightness,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: iconBrightness,
        systemNavigationBarDividerColor: Colors.transparent,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  @override
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  }) async {
    final File rawFile = File('$path.rgba.tmp');
    try {
      await rawFile.parent.create(recursive: true);
      await rawFile.writeAsBytes(rgba, flush: false);
      final bool? ok = await _platformChannel
          .invokeMethod<bool>(
            'encodeJpgFromRawFile',
            <String, Object>{
              'rawPath': rawFile.path,
              'width': width,
              'height': height,
              'quality': quality,
              'path': path,
            },
          )
          .timeout(const Duration(seconds: 30), onTimeout: () => false);
      return ok == true;
    } catch (_) {
      return false;
    } finally {
      try {
        if (await rawFile.exists()) await rawFile.delete();
      } catch (_) {
        // Best-effort temp cleanup.
      }
    }
  }

  @override
  Future<void> cleanupStaleCache() async {
    try {
      final Directory base = await getTemporaryDirectory();
      final DateTime jpgCutoff = DateTime.now().subtract(
        const Duration(hours: 24),
      );
      final DateTime tmpCutoff = DateTime.now().subtract(
        const Duration(minutes: 10),
      );
      for (final String folderName in const <String>['GearLab', 'picked_media']) {
        final Directory target = Directory(p.join(base.path, folderName));
        if (!await target.exists()) continue;
        await for (final FileSystemEntity entity in target.list(
          followLinks: false,
        )) {
          try {
            final FileStat stat = await entity.stat();
            final String name = p.basename(entity.path);
            if (entity is Directory && name.startsWith('motion_work_')) {
              if (stat.modified.isBefore(tmpCutoff)) {
                await entity.delete(recursive: true);
              }
              continue;
            }
            if (entity is! File) continue;
            final bool isTemp =
                entity.path.endsWith('.rgba.tmp') ||
                entity.path.endsWith('.tmp') ||
                name.startsWith('motion_out_') ||
                name.startsWith('motion_slice_') ||
                name.startsWith('.gearlab_');
            final DateTime cutoff = isTemp ? tmpCutoff : jpgCutoff;
            if (stat.modified.isBefore(cutoff)) {
              await entity.delete();
            }
          } catch (_) {
            // Ignore locked or already-removed cache entries.
          }
        }
      }
    } catch (_) {
      // Cache cleanup is best-effort only.
    }
  }

  @override
  Future<MotionPhotoData?> extractMotionPhoto({
    required String sourcePath,
    required String outVideoPath,
  }) async {
    try {
      final Map<Object?, Object?>? raw = await _platformChannel
          .invokeMapMethod<Object?, Object?>(
            'extractMotionPhoto',
            <String, Object>{
              'sourcePath': sourcePath,
              'outVideoPath': outVideoPath,
            },
          )
          .timeout(const Duration(seconds: 20), onTimeout: () => null);
      if (raw == null) return null;
      final String? videoPath = raw['videoPath'] as String?;
      if (videoPath == null || videoPath.isEmpty) return null;
      return MotionPhotoData(
        videoPath: videoPath,
        presentationTimestampUs:
            (raw['presentationTimestampUs'] as num?)?.toInt() ?? 0,
        durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
        width: (raw['width'] as num?)?.toInt() ?? 0,
        height: (raw['height'] as num?)?.toInt() ?? 0,
        hasAudio: raw['hasAudio'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> composeCollageMotionPhoto({
    required String coverJpgPath,
    required int outputWidth,
    required int outputHeight,
    required String basePngPath,
    String? overlayPngPath,
    required List<Map<String, Object?>> cells,
    required bool keepFirstAudio,
    required String outJpgPath,
  }) async {
    try {
      final bool? ok = await _platformChannel
          .invokeMethod<bool>(
            'composeCollageMotionPhoto',
            <String, Object?>{
              'coverJpgPath': coverJpgPath,
              'outputWidth': outputWidth,
              'outputHeight': outputHeight,
              'basePngPath': basePngPath,
              'overlayPngPath': overlayPngPath,
              'cells': cells,
              'keepFirstAudio': keepFirstAudio,
              'outJpgPath': outJpgPath,
            },
          )
          .timeout(const Duration(seconds: 120), onTimeout: () => false);
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> composeSliceMotionPhoto({
    required String coverJpgPath,
    required String videoPath,
    required int outputWidth,
    required int outputHeight,
    required double fullCanvasAspect,
    required double cropAlignX,
    required double cropAlignY,
    required int col,
    required int row,
    required int cols,
    required int rows,
    String? overlayPngPath,
    required bool keepAudio,
    required String outJpgPath,
  }) async {
    try {
      final bool? ok = await _platformChannel
          .invokeMethod<bool>(
            'composeSliceMotionPhoto',
            <String, Object?>{
              'coverJpgPath': coverJpgPath,
              'videoPath': videoPath,
              'outputWidth': outputWidth,
              'outputHeight': outputHeight,
              'fullCanvasAspect': fullCanvasAspect,
              'cropAlignX': cropAlignX,
              'cropAlignY': cropAlignY,
              'col': col,
              'row': row,
              'cols': cols,
              'rows': rows,
              'overlayPngPath': overlayPngPath,
              'keepAudio': keepAudio,
              'outJpgPath': outJpgPath,
            },
          )
          .timeout(const Duration(seconds: 60), onTimeout: () => false);
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> cancelMotionCompose() async {
    try {
      await _platformChannel.invokeMethod<bool>('cancelMotionCompose');
    } catch (_) {
      // Best-effort cancellation.
    }
  }

  @override
  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  }) async {
    try {
      final bool? ok = await _platformChannel
          .invokeMethod<bool>(
            'saveMotionPhotoToGallery',
            <String, Object>{
              'path': path,
              'displayName': displayName,
              'album': album,
            },
          )
          .timeout(const Duration(seconds: 20), onTimeout: () => false);
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<MotionPreviewSession> startMotionPreview({
    required List<String> videoPaths,
    required bool muted,
  }) async {
    try {
      final Map<Object?, Object?>? raw = await _platformChannel
          .invokeMapMethod<Object?, Object?>(
            'startMotionPreview',
            <String, Object>{
              'videoPaths': videoPaths,
              'muted': muted,
            },
          );
      if (raw == null) return const MotionPreviewSession();
      final Map<String, int> textures = <String, int>{};
      final Map<String, Size> sizes = <String, Size>{};
      final Object? rawTex = raw['textures'];
      if (rawTex is Map<Object?, Object?>) {
        rawTex.forEach((Object? k, Object? v) {
          if (k is String && v is num) textures[k] = v.toInt();
        });
      }
      final Object? rawSizes = raw['sizes'];
      if (rawSizes is Map<Object?, Object?>) {
        rawSizes.forEach((Object? k, Object? v) {
          if (k is String && v is List<Object?> && v.length >= 2) {
            final Object? w = v[0];
            final Object? h = v[1];
            if (w is num && h is num && w > 0 && h > 0) {
              sizes[k] = Size(w.toDouble(), h.toDouble());
            }
          }
        });
      }
      return MotionPreviewSession(textureIds: textures, sizes: sizes);
    } catch (_) {
      return const MotionPreviewSession();
    }
  }

  @override
  Future<void> stopMotionPreview() async {
    try {
      await _platformChannel.invokeMethod<bool>('stopMotionPreview');
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  @override
  void setMotionPreviewCompletedListener(VoidCallback? listener) {
    _motionPreviewCompletedListener = listener;
    if (listener == null) {
      _platformChannel.setMethodCallHandler(null);
      return;
    }
    _platformChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onMotionPreviewCompleted') {
        _motionPreviewCompletedListener?.call();
      }
      return null;
    });
  }
}
