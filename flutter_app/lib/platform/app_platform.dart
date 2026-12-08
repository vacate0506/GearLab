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

  /// Adds an auxiliary completion listener (e.g. for modal gallery preview)
  /// without disturbing the primary workspace listener.
  void addMotionPreviewCompletedListener(VoidCallback listener);

  /// Removes a listener previously registered via
  /// [addMotionPreviewCompletedListener].
  void removeMotionPreviewCompletedListener(VoidCallback listener);

  /// Whether this platform provides a direct MediaStore in-app gallery picker
  /// (preserving full EXIF and Motion Photo badges on Android OEMs).
  bool get supportsInAppGallery;

  /// Requests (or checks) runtime gallery read permission.
  Future<GalleryPermissionState> requestGalleryPermission({
    bool forcePrompt = false,
  });

  /// Lists device photo albums sorted by item count descending.
  Future<List<GalleryAlbum>> listGalleryAlbums();

  /// Lists paginated device photos (optionally filtered by [bucketId] and/or
  /// [motionOnly], ordered descending by [sortBy]).
  Future<List<GalleryAsset>> listGalleryAssets({
    String? bucketId,
    bool motionOnly = false,
    GallerySortBy sortBy = GallerySortBy.dateAdded,
    int offset = 0,
    int limit = 80,
  });

  /// Loads a compressed JPEG thumbnail for [assetId] at roughly [size]×[size].
  Future<Uint8List?> loadGalleryThumbnail(String assetId, {int size = 256});

  /// Loads a higher-resolution preview JPEG for [assetId] bounded by [maxEdge].
  Future<Uint8List?> loadGalleryPreview(String assetId, {int maxEdge = 2048});

  /// Extracts (and caches) the embedded Motion Photo MP4 for [assetId] so the
  /// gallery fullscreen viewer can play it live.
  Future<String?> extractGalleryMotionVideo(String assetId);

  /// Copies the selected [assets] directly from MediaStore into cache files
  /// preserving original EXIF and Motion Photo payloads.
  Future<List<String>> materializeGalleryAssets(List<GalleryAsset> assets);

  /// Cooperatively cancels an in-flight [materializeGalleryAssets] copy.
  Future<void> cancelGalleryMaterialize();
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
