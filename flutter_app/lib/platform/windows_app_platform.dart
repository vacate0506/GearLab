import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/app_update.dart';
import '../domain/models.dart';
import 'app_platform.dart';
import 'export_utils.dart' as utils;

/// Windows implementation. Portable builds keep `userdata/` and `exports/`
/// beside the executable; every OS-specific operation is contained here.
class WindowsAppPlatform implements AppPlatform {
  WindowsAppPlatform() {
    // Startup marker in %TEMP%\gearlab.log showing the running app version.
    utils.gearlabLog('app-start version=$kAppVersion');
  }

  static const MethodChannel _dropChannel = MethodChannel('gearlab/drag_drop');

  bool _dropInstalled = false;

  @override
  bool get isAndroid => false;

  @override
  bool get isWindows => true;

  @override
  bool get usesGallery => false;

  @override
  bool get supportsShare => false;

  @override
  bool get supportsDrop => true;

  @override
  bool get supportsOpenFolder => true;

  @override
  bool get supportsMotionPhoto => false;

  @override
  Future<String> appDataDirectory() async {
    final Directory exeDir = File(Platform.resolvedExecutable).parent;
    final Directory portable = Directory(p.join(exeDir.path, 'userdata'));
    if (await canWriteFolder(portable.path)) return portable.path;
    for (final String? root in <String?>[
      Platform.environment['LOCALAPPDATA'],
      Platform.environment['APPDATA'],
    ]) {
      if (root != null) {
        final Directory fallback = Directory(p.join(root, 'GearLab'));
        if (await canWriteFolder(fallback.path)) return fallback.path;
      }
    }
    return Directory.current.path;
  }

  @override
  Future<String> defaultExportFolder() async {
    final Directory exeDir = File(Platform.resolvedExecutable).parent;
    final Directory root = _outermostExportRoot(exeDir);
    final Directory preferred = Directory(p.join(root.path, 'exports'));
    if (await canWriteFolder(preferred.path)) return preferred.path;
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory fallback = Directory(p.join(docs.path, 'GearLab', 'exports'));
    await fallback.create(recursive: true);
    return fallback.path;
  }

  Directory _outermostExportRoot(Directory exeDir) {
    Directory cursor = exeDir;
    for (int i = 0; i < 8; i++) {
      if (File(p.join(cursor.path, 'pubspec.yaml')).existsSync()) {
        return cursor;
      }
      final Directory parent = cursor.parent;
      if (parent.path == cursor.path) break;
      cursor = parent;
    }
    // Release builds ship the executable at the top of the unzipped folder, so
    // `exports/` belongs right beside it rather than one level up.
    return exeDir;
  }

  @override
  Future<bool> canWriteFolder(String path) async {
    try {
      final Directory directory = Directory(utils.normalizeWindowsPath(path));
      await directory.create(recursive: true);
      final File probe = File(
        p.join(
          directory.path,
          '.gearlab-write-${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      await probe.writeAsString('ok', flush: true);
      // A successful write already proves the folder is writable. Deleting the
      // probe is best-effort only: antivirus and the search indexer can briefly
      // hold the new file, and a failed delete must never make a writable
      // folder look read-only.
      try {
        await probe.delete();
      } catch (_) {
        // Best-effort cleanup only.
      }
      utils.gearlabLog('canWriteFolder: $path -> ok');
      return true;
    } catch (e) {
      utils.gearlabLog('canWriteFolder: $path -> error $e');
      return false;
    }
  }

  @override
  Future<List<String>> pickImagePaths({String? dialogTitle}) async {
    final List<PlatformFile> result = await FilePicker.pickFiles(
      type: FileType.image,
      dialogTitle: dialogTitle ?? 'Import photos',
    );
    return result
        .map((PlatformFile file) => file.path)
        .whereType<String>()
        .toList(growable: false);
  }

  String? _existingDirectoryOrParent(String? path) {
    if (path == null || path.isEmpty) return null;
    final String normalized = utils.normalizeWindowsPath(path);
    final Directory dir = Directory(normalized);
    if (dir.existsSync()) return normalized;
    final Directory parent = dir.parent;
    if (parent.path != dir.path && parent.existsSync()) {
      return utils.normalizeWindowsPath(parent.path);
    }
    return null;
  }

  @override
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async {
    final String title = dialogTitle ?? 'Export folder';
    final String? existingInitial = _existingDirectoryOrParent(
      initialDirectory,
    );
    try {
      final String? picked = await _dropChannel.invokeMethod<String>(
        'pickFolder',
        <String, Object?>{
          'title': title,
          'initialDirectory': ?existingInitial,
        },
      );
      final String? normalized = (picked == null || picked.isEmpty)
          ? null
          : utils.normalizeWindowsPath(picked);
      utils.gearlabLog('pickExportFolder(native): ${normalized ?? 'cancelled'}');
      return normalized;
    } on MissingPluginException {
      // Fall back to file_picker when running against an older runner binary.
    } catch (e) {
      utils.gearlabLog('pickExportFolder(native): error -> $e');
    }
    try {
      final Uri? uri = await FilePicker.pickDirectory(
        dialogTitle: title,
        initialDirectory: existingInitial,
        windowsOptions: const WindowsOptions(lockParentWindow: true),
      );
      final String? picked = uri?.toFilePath();
      final String? normalized = (picked == null || picked.isEmpty)
          ? null
          : utils.normalizeWindowsPath(picked);
      utils.gearlabLog(
        'pickExportFolder(fallback): ${normalized ?? 'cancelled'}',
      );
      return normalized;
    } catch (e) {
      utils.gearlabLog('pickExportFolder(fallback): error -> $e');
      return null;
    }
  }

  @override
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {
    if (_dropInstalled) return;
    _dropInstalled = true;
    _dropChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'drop') return;
      final Object? arguments = call.arguments;
      if (arguments is! List) return;
      final List<String> paths = arguments.whereType<String>().toList(
        growable: false,
      );
      if (paths.isNotEmpty) onPaths(paths);
    });
  }

  @override
  Future<int> saveToGallery(String path) async => 0;

  @override
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {}

  @override
  Future<bool> openFolder(String path) async {
    if (path.isEmpty) {
      utils.gearlabLog('openFolder: empty path');
      return false;
    }
    final String normalized = utils.normalizeWindowsPath(path);
    if (!Directory(normalized).existsSync()) {
      utils.gearlabLog('openFolder: missing $normalized');
      return false;
    }
    try {
      final bool? opened = await _dropChannel.invokeMethod<bool>(
        'openFolder',
        normalized,
      );
      if (opened == true) {
        utils.gearlabLog('openFolder(native): ok $normalized');
        return true;
      }
      utils.gearlabLog('openFolder(native): returned $opened for $normalized');
    } on MissingPluginException {
      // Fall back to explorer.exe when running against an older runner binary.
    } catch (e) {
      utils.gearlabLog('openFolder(native): error $normalized -> $e');
    }
    return utils.openFolder(normalized);
  }

  @override
  Future<bool> openUrl(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      final bool? opened = await _dropChannel.invokeMethod<bool>(
        'openUrl',
        url,
      );
      if (opened == true) return true;
    } catch (_) {
      // Fall back to Windows shell start.
    }
    try {
      await Process.start(
        'cmd',
        <String>['/c', 'start', '', url],
        mode: ProcessStartMode.detached,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> applyWindowAppearance({required bool dark}) async {
    try {
      await _dropChannel.invokeMethod<void>('setDarkMode', dark);
    } catch (_) {
      // Older runner builds do not implement the channel method yet.
    }
  }

  @override
  Future<void> applySystemBars({
    required Brightness brightness,
    required bool edgeToEdge,
  }) async {}

  @override
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  }) async {
    final String normalizedPath = utils.normalizeWindowsPath(path);
    final File rawFile = File('$normalizedPath.rgba.tmp');
    try {
      await rawFile.parent.create(recursive: true);
      await rawFile.writeAsBytes(rgba, flush: false);
      final bool? ok = await _dropChannel
          .invokeMethod<bool>(
            'encodeJpgFromRawFile',
            <String, Object>{
              'rawPath': rawFile.path,
              'width': width,
              'height': height,
              'quality': quality,
              'path': normalizedPath,
            },
          )
          .timeout(const Duration(seconds: 30), onTimeout: () => false);
      return ok == true;
    } catch (e) {
      utils.gearlabLog('encodeRgbaToJpgFile(native): fallback -> $e');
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
      final Directory exports = Directory(await defaultExportFolder());
      if (!await exports.exists()) return;
      final DateTime cutoff = DateTime.now().subtract(
        const Duration(minutes: 10),
      );
      await for (final FileSystemEntity entity in exports.list(
        followLinks: false,
      )) {
        if (entity is! File || !entity.path.endsWith('.rgba.tmp')) continue;
        try {
          final FileStat stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete();
          }
        } catch (_) {
          // Ignore locked temp files.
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
  }) async => null;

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
  }) async => false;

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
  }) async => false;

  @override
  Future<void> cancelMotionCompose() async {}

  @override
  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  }) async => false;

  @override
  Future<MotionPreviewSession> startMotionPreview({
    required List<String> videoPaths,
    required bool muted,
  }) async => const MotionPreviewSession();

  @override
  Future<void> stopMotionPreview() async {}

  @override
  void setMotionPreviewCompletedListener(VoidCallback? listener) {}

  @override
  void addMotionPreviewCompletedListener(VoidCallback listener) {}

  @override
  void removeMotionPreviewCompletedListener(VoidCallback listener) {}

  @override
  bool get supportsInAppGallery => false;

  @override
  Future<GalleryPermissionState> requestGalleryPermission({
    bool forcePrompt = false,
  }) async => GalleryPermissionState.denied;

  @override
  Future<List<GalleryAlbum>> listGalleryAlbums() async =>
      const <GalleryAlbum>[];

  @override
  Future<List<GalleryAsset>> listGalleryAssets({
    String? bucketId,
    bool motionOnly = false,
    GallerySortBy sortBy = GallerySortBy.dateAdded,
    int offset = 0,
    int limit = 80,
  }) async => const <GalleryAsset>[];

  @override
  Future<Uint8List?> loadGalleryThumbnail(
    String assetId, {
    int size = 256,
  }) async => null;

  @override
  Future<Uint8List?> loadGalleryPreview(
    String assetId, {
    int maxEdge = 2048,
  }) async => null;

  @override
  Future<String?> extractGalleryMotionVideo(String assetId) async => null;

  @override
  Future<List<String>> materializeGalleryAssets(
    List<GalleryAsset> assets,
  ) async => const <String>[];

  @override
  Future<void> cancelGalleryMaterialize() async {}
}
