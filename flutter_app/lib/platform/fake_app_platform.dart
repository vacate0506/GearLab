import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'app_platform.dart';

/// Deterministic platform double used by widget and controller tests.
class FakeAppPlatform implements AppPlatform {
  FakeAppPlatform({
    this.isAndroid = false,
    this.isWindows = true,
    this.usesGallery = false,
    this.supportShare = false,
    this.supportsDrop = false,
    this.supportsOpenFolder = false,
    this.dataDirectory = '/tmp/gearlab-test',
    this.exportDirectory = '/tmp/gearlab-test/exports',
  });

  @override
  final bool isAndroid;

  @override
  final bool isWindows;

  @override
  final bool usesGallery;

  final bool supportShare;

  @override
  final bool supportsDrop;

  @override
  final bool supportsOpenFolder;

  final String dataDirectory;
  final String exportDirectory;

  final List<int> gallerySaves = <int>[];
  final List<List<String>> sharedFiles = <List<String>>[];
  final List<String> openedFolders = <String>[];
  final List<String> openedUrls = <String>[];
  final List<bool> windowAppearance = <bool>[];

  /// Value returned by [pickExportFolder]; set to simulate a picked folder.
  String? pickExportFolderResult;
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
      const <String>[];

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
  Future<int> saveToGallery(String path) async {
    gallerySaves.add(1);
    return 1;
  }

  @override
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {
    sharedFiles.add(paths);
  }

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
  Future<void> applyWindowAppearance({required bool dark}) async {
    windowAppearance.add(dark);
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
  }) async => false;

  @override
  Future<void> cleanupStaleCache() async {}
}
