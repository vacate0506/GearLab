import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Everything that differs between the Windows desktop build and the Android
/// build is expressed through this interface. Presentation and domain code
/// never call `Platform`, file_picker, gal or share_plus directly.
abstract interface class AppPlatform {
  bool get isAndroid;
  bool get isWindows;
  bool get usesGallery;
  bool get supportsShare;
  bool get supportsDrop;
  bool get supportsOpenFolder;

  Future<String> appDataDirectory();
  Future<String> defaultExportFolder();
  Future<bool> canWriteFolder(String path);
  Future<List<String>> pickImagePaths({String? dialogTitle});
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  });
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths);
  Future<int> saveToGallery(String path);
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  });
  Future<bool> openFolder(String path);
  Future<bool> openUrl(String url);
  Future<void> applyWindowAppearance({required bool dark});
  Future<void> applySystemBars({
    required Brightness brightness,
    required bool edgeToEdge,
  });

  /// Fast native RGBA -> JPG file encoder (WIC on Windows, libjpeg-turbo
  /// Bitmap.compress on Android). Returns true when written directly to [path],
  /// or false to let the caller fall back to Dart encoding.
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  });

  /// Best-effort background cleanup of stale temporary export artifacts
  /// (e.g. Android cached JPGs older than 24h, leftover `.rgba.tmp` files).
  Future<void> cleanupStaleCache();
}
