import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/domain/canvas_utils.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'fake_app_platform.dart';

/// 1x1 opaque PNG bytes for lightweight thumbnail/gallery fixtures.
final Uint8List tinyPngBytes = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
  0x0C, 0x49, 0x44, 0x41, 0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D, 0xB0, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Wraps [home] in a localized [MaterialApp] themed with [GlTheme].
Widget wrapTestApp(
  Widget home, {
  required bool touch,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('zh'),
  MediaQueryData? mediaQuery,
  double? textScaleFactor,
}) {
  Widget app = MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: GlTheme.build(brightness: brightness, touch: touch),
    builder: textScaleFactor == null
        ? null
        : (BuildContext context, Widget? child) {
            final MediaQueryData mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(textScaleFactor),
              ),
              child: child!,
            );
          },
    home: home,
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return app;
}

/// Sets the test viewport size and registers a one-time teardown reset.
void setViewport(
  WidgetTester tester,
  Size size, {
  bool registerReset = true,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  if (registerReset) {
    addTearDown(tester.view.reset);
  }
}

/// Creates a solid-colored off-screen [ui.Image].
Future<ui.Image> makeSolidImage(int width, int height, Color color) {
  return recordCanvasImage(width, height, (Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = color,
    );
  });
}

/// Decodes raw image bytes into a [ui.Image] and disposes the codec.
Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final ui.Codec codec = await ui.instantiateImageCodec(bytes);
  final ui.FrameInfo frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

/// Encodes a fast solid-color JPEG in memory.
Uint8List buildSolidJpeg(
  int width,
  int height, {
  int r = 120,
  int g = 140,
  int b = 160,
}) {
  final img.Image im = img.Image(width: width, height: height);
  img.fill(im, color: img.ColorRgb8(r, g, b));
  return Uint8List.fromList(img.encodeJpg(im, quality: 80));
}

/// Encodes a gradient JPEG embedded with realistic EXIF tags.
Uint8List buildJpegWithExif({
  int width = 320,
  int height = 240,
  String make = 'NIKON CORPORATION',
  String model = 'NIKON Z 5_2',
  String lensModel = 'NIKKOR Z 35mm f/1.8 S',
  int focalLength = 35,
  int focalLength35mm = 35,
  int fNumberNum = 18,
  int fNumberDen = 10,
  int expNum = 1,
  int expDen = 500,
  int iso = 100,
  String dateTimeOriginal = '2026:11:30 15:37:00',
}) {
  final img.Image image = img.Image(width: width, height: height);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      image.setPixelRgb(
        x,
        y,
        (x * 255) ~/ width,
        (y * 255) ~/ height,
        140,
      );
    }
  }
  final img.ExifData exif = img.ExifData();
  exif.imageIfd[0x010F] = make;
  exif.imageIfd[0x0110] = model;
  exif.exifIfd[0xA434] = lensModel;
  exif.exifIfd[0x9003] = dateTimeOriginal;
  exif.exifIfd[0x920A] = img.IfdValueRational(focalLength, 1);
  exif.exifIfd[0xA405] = img.IfdValueShort(focalLength35mm);
  exif.exifIfd[0x829D] = img.IfdValueRational(fNumberNum, fNumberDen);
  exif.exifIfd[0x829A] = img.IfdValueRational(expNum, expDen);
  exif.exifIfd[0x8827] = img.IfdValueShort(iso);
  image.exif = exif;
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

/// Disposable temporary directory + [FakeAppPlatform] + [GearLabController] bundle.
class TestWorkspace {
  TestWorkspace({
    required this.dir,
    required this.platform,
    required this.controller,
  });

  final Directory dir;
  final FakeAppPlatform platform;
  final GearLabController controller;

  String get exportDir => p.join(dir.path, 'exports');

  /// Writes a JPEG file into [dir] and returns its absolute path.
  String writeJpeg(
    String fileName, {
    int width = 200,
    int height = 150,
    Uint8List? bytes,
  }) {
    final String path = p.join(dir.path, fileName);
    File(path).writeAsBytesSync(
      bytes ?? buildSolidJpeg(width, height),
    );
    return path;
  }
}

/// Creates a temp directory with automatic LIFO cleanup (controller disposes first).
Directory createTempTestDir([String prefix = 'gearlab_test_']) {
  final Directory dir = Directory.systemTemp.createTempSync(prefix);
  addTearDown(() {
    if (dir.existsSync()) {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });
  return dir;
}

/// Creates a [TestWorkspace] with safe LIFO teardown ordering.
TestWorkspace createTestWorkspace({
  String prefix = 'gearlab_ws_',
  bool android = false,
  bool supportsMotionPhoto = false,
}) {
  final Directory dir = createTempTestDir(prefix);
  final String dataDir = p.join(dir.path, 'data');
  final String exportDir = p.join(dir.path, 'exports');
  final FakeAppPlatform platform = android
      ? FakeAppPlatform.android(
          dataDirectory: dataDir,
          exportDirectory: exportDir,
          supportsMotionPhoto: supportsMotionPhoto,
        )
      : FakeAppPlatform.windows(
          dataDirectory: dataDir,
          exportDirectory: exportDir,
        );
  final GearLabController controller = GearLabController(platform);
  addTearDown(controller.dispose);
  return TestWorkspace(dir: dir, platform: platform, controller: controller);
}

/// Performs an immediate drag on the [index]-th `Icons.drag_indicator` handle.
Future<void> dragFieldHandle(
  WidgetTester tester, {
  required int index,
  required Offset delta,
  Offset? fromTopLeftInset,
}) async {
  final Finder handleIcon = find.byIcon(Icons.drag_indicator).at(index);
  final Finder handleBox = find
      .ancestor(of: handleIcon, matching: find.byType(SizedBox))
      .first;
  final Offset start = fromTopLeftInset == null
      ? tester.getCenter(handleBox)
      : tester.getTopLeft(handleBox) + fromTopLeftInset;
  final TestGesture drag = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 20));
  await drag.moveBy(delta);
  await tester.pump(const Duration(milliseconds: 50));
  await drag.up();
  await tester.pumpAndSettle();
}
