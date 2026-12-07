import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

/// Active native SurfaceTexture playback handles returned by
/// [AppPlatform.startMotionPreview].
@immutable
class MotionPreviewSession {
  const MotionPreviewSession({
    this.textureIds = const <String, int>{},
    this.sizes = const <String, Size>{},
  });

  final Map<String, int> textureIds;
  final Map<String, Size> sizes;

  bool get isEmpty => textureIds.isEmpty;
}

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
  bool get supportsMotionPhoto;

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

  /// Extracts an embedded Motion Photo MP4 payload from [sourcePath] into
  /// [outVideoPath], returning null when [sourcePath] is a static image.
  Future<MotionPhotoData?> extractMotionPhoto({
    required String sourcePath,
    required String outVideoPath,
  });

  /// Composites one or more live collage cells over [basePngPath] (with optional
  /// transparent [overlayPngPath]) via native GPU video compositing and muxes
  /// the resulting Motion Photo 1.0 JPEG to [outJpgPath].
  Future<bool> composeCollageMotionPhoto({
    required String coverJpgPath,
    required int outputWidth,
    required int outputHeight,
    required String basePngPath,
    String? overlayPngPath,
    required List<Map<String, Object?>> cells,
    required bool keepFirstAudio,
    required String outJpgPath,
  });

  /// Composites a single dynamic tile of a social slice (`3x3` / `1x3` / `2x2`)
  /// and muxes it with [coverJpgPath] into a Motion Photo 1.0 JPEG at [outJpgPath].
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
  });

  /// Cooperatively cancels any in-flight native Motion Photo composition.
  Future<void> cancelMotionCompose();

  /// Saves a Motion Photo JPEG byte-for-byte into the system gallery without
  /// re-encoding or stripping the trailing MP4 stream.
  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  });

  /// Starts native hardware-decoded preview textures for the given MP4 paths.
  Future<MotionPreviewSession> startMotionPreview({
    required List<String> videoPaths,
    required bool muted,
  });

  /// Stops and releases all active native Motion Photo preview players/textures.
  Future<void> stopMotionPreview();

  /// Registers a callback fired when a play-once native Motion Photo preview
  /// finishes playback and releases its textures automatically.
  void setMotionPreviewCompletedListener(VoidCallback? listener);
}
