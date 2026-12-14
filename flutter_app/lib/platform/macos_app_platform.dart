import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/app_update.dart';
import 'app_platform.dart';
import 'export_utils.dart' as utils;

/// macOS desktop implementation. Uses native macOS Application Support and
/// Documents storage, `gearlab/drag_drop` runner channel for Finder drops,
/// `NSWindow.appearance`, and `ImageIO` JPEG encoding, plus `/usr/bin/open`
/// for Finder and external URL launches.
class MacosAppPlatform extends AppPlatform {
  MacosAppPlatform() {
    utils.gearlabLog('app-start platform=macos version=$kAppVersion');
  }

  static const MethodChannel _desktopChannel = MethodChannel('gearlab/drag_drop');

  bool _dropInstalled = false;
  bool _entitlementsCheckSkipped = false;

  Future<void> _ensurePickerReady() async {
    if (_entitlementsCheckSkipped) return;
    _entitlementsCheckSkipped = true;
    try {
      await FilePicker.skipEntitlementsChecks();
    } catch (e) {
      utils.gearlabLog('skipEntitlementsChecks(macos): ignored -> $e');
    }
  }

  @override
  bool get isMacOS => true;

  @override
  bool get supportsDrop => true;

  @override
  bool get supportsOpenFolder => true;

  @override
  Future<String> appDataDirectory() async {
    try {
      final Directory support = await getApplicationSupportDirectory();
      if (await canWriteFolder(support.path)) return support.path;
    } catch (e) {
      utils.gearlabLog('appDataDirectory(macos): fallback -> $e');
    }
    final String? home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      final Directory fallback = Directory(
        p.join(home, 'Library', 'Application Support', 'GearLab'),
      );
      if (await canWriteFolder(fallback.path)) return fallback.path;
    }
    return Directory.current.path;
  }

  @override
  Future<String> defaultExportFolder() async {
    try {
      final Directory docs = await getApplicationDocumentsDirectory();
      final Directory preferred = Directory(p.join(docs.path, 'GearLab'));
      if (await canWriteFolder(preferred.path)) return preferred.path;
    } catch (e) {
      utils.gearlabLog('defaultExportFolder(macos): fallback -> $e');
    }
    final String dataDir = await appDataDirectory();
    final Directory fallback = Directory(p.join(dataDir, 'exports'));
    await fallback.create(recursive: true);
    return fallback.path;
  }

  @override
  Future<bool> canWriteFolder(String path) async {
    if (path.isEmpty) return false;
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
      try {
        await probe.delete();
      } catch (_) {
        // Best-effort cleanup only.
      }
      return true;
    } catch (e) {
      utils.gearlabLog('canWriteFolder(macos): $path -> error $e');
      return false;
    }
  }

  @override
  Future<List<String>> pickImagePaths({String? dialogTitle}) async {
    try {
      await _ensurePickerReady();
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.image,
        dialogTitle: dialogTitle ?? 'Import photos',
      );
      return result
          .map((PlatformFile file) => file.path)
          .whereType<String>()
          .toList(growable: false);
    } catch (e) {
      utils.gearlabLog('pickImagePaths(macos): error -> $e');
      return const <String>[];
    }
  }

  @override
  Future<String?> pickFontPath({String? dialogTitle}) async {
    try {
      await _ensurePickerReady();
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['ttf', 'otf'],
        dialogTitle: dialogTitle ?? 'Import font',
      );
      if (result.isEmpty) return null;
      return result.first.path;
    } catch (e) {
      utils.gearlabLog('pickFontPath(macos): error -> $e');
      return null;
    }
  }

  String? _existingDirectoryOrParent(String? path) {
    if (path == null || path.isEmpty) return null;
    final Directory dir = Directory(path);
    if (dir.existsSync()) return dir.path;
    final Directory parent = dir.parent;
    if (parent.path != dir.path && parent.existsSync()) {
      return parent.path;
    }
    return null;
  }

  @override
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async {
    try {
      await _ensurePickerReady();
      final Uri? uri = await FilePicker.pickDirectory(
        dialogTitle: dialogTitle ?? 'Export folder',
        initialDirectory: _existingDirectoryOrParent(initialDirectory),
      );
      final String? picked = uri?.toFilePath();
      if (picked == null || picked.isEmpty) return null;
      return p.normalize(picked);
    } catch (e) {
      utils.gearlabLog('pickExportFolder(macos): error -> $e');
      return null;
    }
  }

  @override
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {
    if (_dropInstalled) return;
    _dropInstalled = true;
    _desktopChannel.setMethodCallHandler((MethodCall call) async {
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
  Future<void> applyWindowAppearance({required bool dark}) async {
    try {
      await _desktopChannel.invokeMethod<void>('setDarkMode', dark);
    } catch (_) {
      // Runner builds without the channel method fall back silently.
    }
  }

  @override
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  }) async {
    final String normalizedPath = p.normalize(path);
    final File rawFile = File('$normalizedPath.rgba.tmp');
    try {
      await rawFile.parent.create(recursive: true);
      await rawFile.writeAsBytes(rgba, flush: false);
      final bool? ok = await _desktopChannel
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
      utils.gearlabLog('encodeRgbaToJpgFile(macos): fallback -> $e');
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
  Future<bool> openFolder(String path) async {
    if (path.isEmpty) return false;
    final Directory dir = Directory(p.normalize(path)).absolute;
    if (!dir.existsSync()) {
      utils.gearlabLog('openFolder(macos): missing ${dir.path}');
      return false;
    }
    try {
      final ProcessResult result = await Process.run(
        '/usr/bin/open',
        <String>[dir.path],
      );
      return result.exitCode == 0;
    } catch (e) {
      utils.gearlabLog('openFolder(macos): error ${dir.path} -> $e');
      return false;
    }
  }

  @override
  Future<bool> openUrl(String url) async {
    final String? safeUrl = sanitizeExternalHttpUrl(url);
    if (safeUrl == null) {
      utils.gearlabLog('openUrl(macos): rejected invalid url');
      return false;
    }
    try {
      final ProcessResult result = await Process.run(
        '/usr/bin/open',
        <String>[safeUrl],
      );
      return result.exitCode == 0;
    } catch (e) {
      utils.gearlabLog('openUrl(macos): error -> $e');
      return false;
    }
  }
}
