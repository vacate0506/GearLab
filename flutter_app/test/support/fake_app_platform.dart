import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:gearlab/domain/models.dart';
import 'package:gearlab/platform/app_platform.dart';

/// Deterministic platform double used by widget and controller tests.
class FakeAppPlatform extends AppPlatform {
  FakeAppPlatform({
    this.isAndroid = false,
    this.isWindows = true,
    this.isMacOS = false,
    this.usesGallery = false,
    this.supportShare = false,
    this.supportsDrop = false,
    this.supportsOpenFolder = false,
    this.supportsMotionPhoto = false,
    this.dataDirectory = '/tmp/gearlab-test',
    this.exportDirectory = '/tmp/gearlab-test/exports',
  });

  factory FakeAppPlatform.windows({
    String dataDirectory = '/tmp/gearlab-test',
    String exportDirectory = '/tmp/gearlab-test/exports',
  }) {
    return FakeAppPlatform(
      isAndroid: false,
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
      supportsDrop: true,
      dataDirectory: dataDirectory,
      exportDirectory: exportDirectory,
    );
  }

  factory FakeAppPlatform.android({
    String dataDirectory = '/tmp/gearlab-test',
    String exportDirectory = '/tmp/gearlab-test/exports',
    bool supportShare = true,
    bool supportsMotionPhoto = false,
    bool inAppGalleryEnabled = false,
  }) {
    return FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportShare: supportShare,
      supportsMotionPhoto: supportsMotionPhoto,
      dataDirectory: dataDirectory,
      exportDirectory: exportDirectory,
    )..inAppGalleryEnabled = inAppGalleryEnabled;
  }

  @override
  final bool isAndroid;

  @override
  final bool isWindows;

  @override
  final bool isMacOS;

  @override
  final bool usesGallery;

  final bool supportShare;

  @override
  final bool supportsDrop;

  @override
  final bool supportsOpenFolder;

  @override
  final bool supportsMotionPhoto;

  final String dataDirectory;
  final String exportDirectory;

  final List<String> openedFolders = <String>[];
  final List<String> openedUrls = <String>[];

  /// Value returned by [pickExportFolder]; set to simulate a picked folder.
  String? pickExportFolderResult;
  String? pickFontPathResult;
  List<String> pickImagePathsResult = const <String>[];
  String? lastPickInitialDirectory;
  String? lastPickDialogTitle;
  bool openFolderResult = true;

  @override
  bool get supportsShare => supportShare;

  @override
  Future<String> appDataDirectory() async => dataDirectory;

  @override
  Future<String> defaultExportFolder() async => exportDirectory;

  @override
  Future<bool> canWriteFolder(String path) async => true;

  @override
  Future<List<String>> pickImagePaths({String? dialogTitle}) async =>
      pickImagePathsResult;

  @override
  Future<String?> pickFontPath({String? dialogTitle}) async =>
      pickFontPathResult;

  @override
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async {
    lastPickInitialDirectory = initialDirectory;
    lastPickDialogTitle = dialogTitle;
    return pickExportFolderResult;
  }

  @override
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {}

  @override
  Future<int> saveToGallery(String path) async => 1;

  @override
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {}

  @override
  Future<bool> openFolder(String path) async {
    openedFolders.add(path);
    return openFolderResult;
  }

  @override
  Future<bool> openUrl(String url) async {
    openedUrls.add(url);
    return true;
  }

  @override
  Future<void> applyWindowAppearance({required bool dark}) async {}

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
  }) async => false;

  @override
  Future<void> cleanupStaleCache() async {}

  final List<String> motionGallerySaves = <String>[];
  int motionComposeCalls = 0;
  int sliceMotionComposeCalls = 0;
  MotionPhotoData? Function(String sourcePath, String outVideoPath)?
      onExtractMotionPhoto;
  bool Function(String coverJpgPath, String outJpgPath)?
      onComposeCollageMotionPhoto;
  bool Function(String coverJpgPath, String outJpgPath)?
      onComposeSliceMotionPhoto;

  @override
  Future<MotionPhotoData?> extractMotionPhoto({
    required String sourcePath,
    required String outVideoPath,
  }) async => onExtractMotionPhoto?.call(sourcePath, outVideoPath);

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
    motionComposeCalls += 1;
    return onComposeCollageMotionPhoto?.call(coverJpgPath, outJpgPath) ?? false;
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
    sliceMotionComposeCalls += 1;
    return onComposeSliceMotionPhoto?.call(coverJpgPath, outJpgPath) ?? false;
  }

  @override
  Future<void> cancelMotionCompose() async {}

  @override
  Future<bool> saveMotionPhotoToGallery({
    required String path,
    required String displayName,
    String album = 'GearLab',
  }) async {
    motionGallerySaves.add(displayName);
    return true;
  }

  MotionPreviewSession startMotionPreviewResult = const MotionPreviewSession();
  Future<MotionPreviewSession> Function(List<String> videoPaths, bool muted)?
      onStartMotionPreview;
  int stopMotionPreviewCalls = 0;

  @override
  Future<MotionPreviewSession> startMotionPreview({
    required List<String> videoPaths,
    required bool muted,
  }) async {
    final Future<MotionPreviewSession> Function(List<String>, bool)? handler =
        onStartMotionPreview;
    if (handler != null) {
      return handler(videoPaths, muted);
    }
    return startMotionPreviewResult;
  }

  VoidCallback? _motionPreviewCompletedListener;
  final List<VoidCallback> _extraMotionPreviewCompletedListeners =
      <VoidCallback>[];

  void simulateMotionPreviewCompleted() {
    _motionPreviewCompletedListener?.call();
    for (final VoidCallback cb in List<VoidCallback>.of(
      _extraMotionPreviewCompletedListeners,
    )) {
      cb();
    }
  }

  @override
  Future<void> stopMotionPreview() async {
    stopMotionPreviewCalls += 1;
  }

  @override
  void setMotionPreviewCompletedListener(VoidCallback? listener) {
    _motionPreviewCompletedListener = listener;
  }

  @override
  void addMotionPreviewCompletedListener(VoidCallback listener) {
    if (!_extraMotionPreviewCompletedListeners.contains(listener)) {
      _extraMotionPreviewCompletedListeners.add(listener);
    }
  }

  @override
  void removeMotionPreviewCompletedListener(VoidCallback listener) {
    _extraMotionPreviewCompletedListeners.remove(listener);
  }

  bool inAppGalleryEnabled = false;
  GalleryPermissionState galleryPermission = GalleryPermissionState.granted;
  List<GalleryAlbum> galleryAlbums = const <GalleryAlbum>[];
  List<GalleryAsset> galleryAssets = const <GalleryAsset>[];
  Map<String, Uint8List> galleryThumbnails = const <String, Uint8List>{};
  List<String> materializedGalleryPaths = const <String>[];

  @override
  bool get supportsInAppGallery => inAppGalleryEnabled;

  @override
  Future<GalleryPermissionState> requestGalleryPermission({
    bool forcePrompt = false,
  }) async => galleryPermission;

  @override
  Future<List<GalleryAlbum>> listGalleryAlbums() async => galleryAlbums;

  @override
  Future<List<GalleryAsset>> listGalleryAssets({
    String? bucketId,
    bool motionOnly = false,
    GallerySortBy sortBy = GallerySortBy.dateAdded,
    int offset = 0,
    int limit = 80,
  }) async {
    List<GalleryAsset> source = motionOnly
        ? galleryAssets
              .where((GalleryAsset a) => a.isMotionPhoto)
              .toList(growable: true)
        : List<GalleryAsset>.from(galleryAssets);
    if (sortBy == GallerySortBy.dateTaken) {
      source = source.reversed.toList(growable: false);
    }
    if (offset >= source.length) return const <GalleryAsset>[];
    final int end = (offset + limit).clamp(0, source.length);
    return source.sublist(offset, end);
  }

  @override
  Future<Uint8List?> loadGalleryThumbnail(
    String assetId, {
    int size = 256,
  }) async => galleryThumbnails[assetId];

  @override
  Future<Uint8List?> loadGalleryPreview(
    String assetId, {
    int maxEdge = 2048,
  }) async => galleryThumbnails[assetId];

  @override
  Future<String?> extractGalleryMotionVideo(String assetId) async => null;

  int cancelGalleryMaterializeCalls = 0;
  Future<List<String>> Function(List<GalleryAsset> assets)?
      onMaterializeGalleryAssets;

  @override
  Future<List<String>> materializeGalleryAssets(
    List<GalleryAsset> assets,
  ) async {
    final Future<List<String>> Function(List<GalleryAsset>)? handler =
        onMaterializeGalleryAssets;
    if (handler != null) {
      return handler(assets);
    }
    return materializedGalleryPaths;
  }

  @override
  Future<void> cancelGalleryMaterialize() async {
    cancelGalleryMaterializeCalls += 1;
  }
}
