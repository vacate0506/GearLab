import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/app_update.dart';
import '../domain/models.dart';
import 'app_platform.dart';

/// Android implementation. Export files are staged in the app cache and then
/// copied into the system gallery album `GearLab`.
class AndroidAppPlatform extends AppPlatform {
  static const MethodChannel _platformChannel = MethodChannel(
    'gearlab/platform',
  );

  Future<T?> _invokeOr<T>(
    String method, [
    Object? args,
    Duration? timeout,
  ]) async {
    try {
      final Future<T?> call = _platformChannel.invokeMethod<T>(method, args);
      return timeout == null
          ? await call
          : await call.timeout(timeout, onTimeout: () => null);
    } catch (_) {
      return null;
    }
  }

  Future<bool> _invokeBool(
    String method, [
    Object? args,
    Duration? timeout,
  ]) async => await _invokeOr<bool>(method, args, timeout) == true;

  VoidCallback? _motionPreviewCompletedListener;
  final List<VoidCallback> _extraMotionPreviewCompletedListeners =
      <VoidCallback>[];

  void _syncPlatformCallHandler() {
    final bool hasAny =
        _motionPreviewCompletedListener != null ||
        _extraMotionPreviewCompletedListeners.isNotEmpty;
    if (!hasAny) {
      _platformChannel.setMethodCallHandler(null);
      return;
    }
    _platformChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onMotionPreviewCompleted') {
        _motionPreviewCompletedListener?.call();
        for (final VoidCallback cb in List<VoidCallback>.of(
          _extraMotionPreviewCompletedListeners,
        )) {
          cb();
        }
      }
      return null;
    });
  }

  @override
  bool get isAndroid => true;

  @override
  bool get usesGallery => true;

  @override
  bool get supportsShare => true;

  @override
  bool get supportsMotionPhoto => true;

  @override
  bool get supportsInAppGallery => true;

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
  Future<String?> pickFontPath({String? dialogTitle}) async {
    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['ttf', 'otf'],
        dialogTitle: dialogTitle ?? 'Import font',
      );
      if (result.isEmpty) return null;
      return result.first.path;
    } catch (_) {
      return null;
    }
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
    final String? safeUrl = sanitizeExternalHttpUrl(url);
    if (safeUrl == null) {
      return false;
    }
    try {
      final bool? ok = await _platformChannel.invokeMethod<bool>(
        'openUrl',
        safeUrl,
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
            if (entity is Directory) {
              if (name.startsWith('motion_work_') &&
                  stat.modified.isBefore(tmpCutoff)) {
                await entity.delete(recursive: true);
              } else if (name.startsWith('pick_') &&
                  stat.modified.isBefore(jpgCutoff)) {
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
  }) => _invokeBool(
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
    const Duration(seconds: 120),
  );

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
  }) => _invokeBool(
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
    const Duration(seconds: 60),
  );

  @override
  Future<void> cancelMotionCompose() => _invokeOr<bool>('cancelMotionCompose');

  @override
  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  }) => _invokeBool(
    'saveMotionPhotoToGallery',
    <String, Object>{
      'path': path,
      'displayName': displayName,
      'album': album,
    },
    const Duration(seconds: 20),
  );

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
  Future<void> stopMotionPreview() => _invokeOr<bool>('stopMotionPreview');

  @override
  void setMotionPreviewCompletedListener(VoidCallback? listener) {
    _motionPreviewCompletedListener = listener;
    _syncPlatformCallHandler();
  }

  @override
  void addMotionPreviewCompletedListener(VoidCallback listener) {
    if (!_extraMotionPreviewCompletedListeners.contains(listener)) {
      _extraMotionPreviewCompletedListeners.add(listener);
    }
    _syncPlatformCallHandler();
  }

  @override
  void removeMotionPreviewCompletedListener(VoidCallback listener) {
    _extraMotionPreviewCompletedListeners.remove(listener);
    _syncPlatformCallHandler();
  }

  @override
  Future<GalleryPermissionState> requestGalleryPermission({
    bool forcePrompt = false,
  }) async => switch (await _invokeOr<String>('requestGalleryPermission', <String, Object>{
    'forcePrompt': forcePrompt,
  })) {
    'granted' => GalleryPermissionState.granted,
    'limited' => GalleryPermissionState.limited,
    _ => GalleryPermissionState.denied,
  };

  @override
  Future<List<GalleryAlbum>> listGalleryAlbums() async {
    try {
      final List<Object?>? raw = await _platformChannel
          .invokeListMethod<Object?>('listGalleryAlbums');
      if (raw == null) return const <GalleryAlbum>[];
      final List<GalleryAlbum> out = <GalleryAlbum>[];
      for (final Object? entry in raw) {
        if (entry is! Map<Object?, Object?>) continue;
        final String? id = entry['id'] as String?;
        final String? name = entry['name'] as String?;
        final int count = (entry['count'] as num?)?.toInt() ?? 0;
        if (id != null && name != null && count > 0) {
          out.add(GalleryAlbum(id: id, name: name, count: count));
        }
      }
      return out;
    } catch (_) {
      return const <GalleryAlbum>[];
    }
  }

  @override
  Future<List<GalleryAsset>> listGalleryAssets({
    String? bucketId,
    bool motionOnly = false,
    GallerySortBy sortBy = GallerySortBy.dateAdded,
    int offset = 0,
    int limit = 80,
  }) async {
    try {
      final List<Object?>? raw = await _platformChannel
          .invokeListMethod<Object?>(
            'listGalleryAssets',
            <String, Object?>{
              'bucketId': bucketId,
              'motionOnly': motionOnly,
              'sortBy': sortBy == GallerySortBy.dateTaken ? 'taken' : 'added',
              'offset': offset,
              'limit': limit,
            },
          );
      if (raw == null) return const <GalleryAsset>[];
      final List<GalleryAsset> out = <GalleryAsset>[];
      for (final Object? entry in raw) {
        if (entry is! Map<Object?, Object?>) continue;
        final String? id = entry['id'] as String?;
        if (id == null) continue;
        out.add(
          GalleryAsset(
            id: id,
            name: (entry['name'] as String?) ?? 'photo_$id.jpg',
            width: (entry['width'] as num?)?.toInt() ?? 0,
            height: (entry['height'] as num?)?.toInt() ?? 0,
            size: (entry['size'] as num?)?.toInt() ?? 0,
            dateModified: (entry['dateModified'] as num?)?.toInt() ?? 0,
            isMotionPhoto: entry['isMotionPhoto'] == true,
          ),
        );
      }
      return out;
    } catch (_) {
      return const <GalleryAsset>[];
    }
  }

  @override
  Future<Uint8List?> loadGalleryThumbnail(
    String assetId, {
    int size = 256,
  }) => _invokeOr<Uint8List>('loadGalleryThumbnail', <String, Object>{
    'id': assetId,
    'size': size,
  });

  @override
  Future<Uint8List?> loadGalleryPreview(
    String assetId, {
    int maxEdge = 2048,
  }) => _invokeOr<Uint8List>('loadGalleryPreview', <String, Object>{
    'id': assetId,
    'maxEdge': maxEdge,
  });

  @override
  Future<String?> extractGalleryMotionVideo(String assetId) =>
      _invokeOr<String>('extractGalleryMotionVideo', <String, Object>{
        'id': assetId,
      });

  @override
  Future<List<String>> materializeGalleryAssets(
    List<GalleryAsset> assets,
  ) async {
    if (assets.isEmpty) return const <String>[];
    try {
      final List<String>? paths = await _platformChannel
          .invokeListMethod<String>(
            'copyGalleryAssets',
            <String, Object>{
              'assets': assets
                  .map(
                    (GalleryAsset a) => <String, Object>{
                      'id': a.id,
                      'name': a.name,
                    },
                  )
                  .toList(growable: false),
            },
          );
      return paths ?? const <String>[];
    } catch (_) {
      return const <String>[];
    }
  }

  @override
  Future<void> cancelGalleryMaterialize() =>
      _invokeOr<bool>('cancelGalleryMaterialize');
}
