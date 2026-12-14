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

/// Everything that differs across Windows, macOS, and Android builds is
/// expressed through this base class. Platform-optional capabilities
/// default to safe no-ops so each concrete platform only overrides what it
/// genuinely implements.
abstract class AppPlatform {
  bool get isAndroid => false;
  bool get isWindows => false;
  bool get isMacOS => false;
  bool get isDesktop => isWindows || isMacOS;
  bool get usesGallery => false;
  bool get supportsShare => false;
  bool get supportsDrop => false;
  bool get supportsOpenFolder => false;
  bool get supportsMotionPhoto => false;
  bool get supportsInAppGallery => false;

  Future<String> appDataDirectory();
  Future<String> defaultExportFolder();
  Future<bool> canWriteFolder(String path);
  Future<List<String>> pickImagePaths({String? dialogTitle});
  Future<String?> pickFontPath({String? dialogTitle}) async => null;
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async => null;
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {}
  Future<int> saveToGallery(String path) async => 0;
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {}
  Future<bool> openFolder(String path) async => false;
  Future<bool> openUrl(String url) async => false;
  Future<void> applyWindowAppearance({required bool dark}) async {}
  Future<void> applySystemBars({
    required Brightness brightness,
    required bool edgeToEdge,
  }) async {}

  /// Fast native RGBA -> JPG file encoder (WIC on Windows, ImageIO on macOS,
  /// libjpeg-turbo Bitmap.compress on Android). Returns true when written
  /// directly to [path], or false to let the caller fall back to Dart encoding.
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  }) async => false;

  /// Best-effort background cleanup of stale temporary export artifacts.
  Future<void> cleanupStaleCache() async {}

  /// Extracts an embedded Motion Photo MP4 payload from [sourcePath] into
  /// [outVideoPath], returning null when [sourcePath] is a static image.
  Future<MotionPhotoData?> extractMotionPhoto({
    required String sourcePath,
    required String outVideoPath,
  }) async => null;

  /// Composites live collage cells over [basePngPath] via native GPU video
  /// compositing and muxes the resulting Motion Photo 1.0 JPEG to [outJpgPath].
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
  }) async => false;

  Future<void> cancelMotionCompose() async {}

  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  }) async => false;

  Future<MotionPreviewSession> startMotionPreview({
    required List<String> videoPaths,
    required bool muted,
  }) async => const MotionPreviewSession();

  Future<void> stopMotionPreview() async {}
  void setMotionPreviewCompletedListener(VoidCallback? listener) {}
  void addMotionPreviewCompletedListener(VoidCallback listener) {}
  void removeMotionPreviewCompletedListener(VoidCallback listener) {}

  Future<GalleryPermissionState> requestGalleryPermission({
    bool forcePrompt = false,
  }) async => GalleryPermissionState.denied;

  Future<List<GalleryAlbum>> listGalleryAlbums() async =>
      const <GalleryAlbum>[];

  Future<List<GalleryAsset>> listGalleryAssets({
    String? bucketId,
    bool motionOnly = false,
    GallerySortBy sortBy = GallerySortBy.dateAdded,
    int offset = 0,
    int limit = 80,
  }) async => const <GalleryAsset>[];

  Future<Uint8List?> loadGalleryThumbnail(
    String assetId, {
    int size = 256,
  }) async => null;

  Future<Uint8List?> loadGalleryPreview(
    String assetId, {
    int maxEdge = 2048,
  }) async => null;

  Future<String?> extractGalleryMotionVideo(String assetId) async => null;

  Future<List<String>> materializeGalleryAssets(
    List<GalleryAsset> assets,
  ) async => const <String>[];

  Future<void> cancelGalleryMaterialize() async {}
}

enum GalleryPermissionState { granted, limited, denied }

enum GallerySortBy { dateAdded, dateTaken }

class GalleryAlbum {
  const GalleryAlbum({
    required this.id,
    required this.name,
    required this.count,
  });

  final String id;
  final String name;
  final int count;
}

class GalleryAsset {
  const GalleryAsset({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.size,
    required this.dateModified,
    required this.isMotionPhoto,
  });

  final String id;
  final String name;
  final int width;
  final int height;
  final int size;
  final int dateModified;
  final bool isMotionPhoto;
}
