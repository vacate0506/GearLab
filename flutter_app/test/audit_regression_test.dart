import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/components.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/camera_panel.dart';
import 'package:gearlab/presentation/editor/color_picker_dialog.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

Widget _wrapTestApp(
  Widget home, {
  required bool touch,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('zh'),
  MediaQueryData? mediaQuery,
}) {
  Widget app = MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: GlTheme.build(brightness: brightness, touch: touch),
    home: home,
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return app;
}

void main() {
  testWidgets('GlColorPickerDialog hue slider spans full 0-360 range and hex commits on Done', (
    WidgetTester tester,
  ) async {
    Color? picked;
    await tester.pumpWidget(
      _wrapTestApp(
        touch: false,
        Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    picked = await showDialog<Color>(
                      context: context,
                      builder: (BuildContext context) =>
                          const GlColorPickerDialog(initial: Color(0xFFFF0000)),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    );

    // 1. Verify dragging the Hue slider to the midpoint produces cyan (~180°).
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final Finder hueSlider = find.bySemanticsLabel('Hue');
    expect(hueSlider, findsOneWidget);
    final Rect hueRect = tester.getRect(hueSlider);
    await tester.tapAt(Offset(hueRect.left + hueRect.width * 0.5, hueRect.center.dy));
    await tester.pumpAndSettle();

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    final HSVColor cyanHsv = HSVColor.fromColor(picked!);
    expect(cyanHsv.hue, inInclusiveRange(165.0, 195.0));

    // 2. Verify typing hex and tapping Done without pressing Enter commits it.
    picked = null;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '#2288CC');
    await tester.pumpAndSettle();
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(picked, const Color(0xFF2288CC));
  });

  testWidgets('GlButton disabled primary button does not force onAccent text color', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await tester.pumpWidget(
        _wrapTestApp(
          touch: false,
          brightness: brightness,
          const Scaffold(
            body: Center(
              child: GlButton(
                label: '导出',
                variant: GlButtonVariant.primary,
                onPressed: null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Text label = tester.widget<Text>(find.text('导出'));
      expect(label.style?.color, isNull);
    }
  });

  testWidgets('Android shell avoids overflow with keyboard/landscape and Back collapses sheet', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportShare: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapTestApp(touch: true, EditorPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    // Open the Text bottom sheet.
    await tester.tap(find.text('文字'));
    await tester.pumpAndSettle();
    expect(find.text('收起'), findsOneWidget);

    // Simulate soft keyboard covering 340dp of the bottom viewport.
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Simulate short landscape compact viewport (680x360) without keyboard.
    tester.view.viewInsets = FakeViewPadding.zero;
    tester.view.physicalSize = const Size(680, 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // System Back gesture collapses the open sheet instead of popping the route.
    final ByteData message = const JSONMethodCodec().encodeMethodCall(
      const MethodCall('popRoute'),
    );
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      message,
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('收起'), findsNothing);
  });

  testWidgets('Desktop stage footer reflects controller.exportWidth dynamically', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Directory tmp = Directory.systemTemp.createTempSync('gearlab_footer_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final img.Image raw = img.Image(width: 200, height: 150);
    img.fill(raw, color: img.ColorRgb8(80, 120, 160));
    final File photoFile = File(p.join(tmp.path, 'sample.jpg'))
      ..writeAsBytesSync(Uint8List.fromList(img.encodeJpg(raw)));

    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      isAndroid: false,
      usesGallery: false,
      dataDirectory: p.join(tmp.path, 'data'),
      exportDirectory: p.join(tmp.path, 'exports'),
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);
    await tester.runAsync(() async {
      await controller.initialize();
      await controller.addPaths(<String>[photoFile.path]);
    });

    await tester.pumpWidget(
      _wrapTestApp(touch: false, EditorPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2160 PX'), findsOneWidget);

    controller.saveExportSettings(width: 4096, quality: 92);
    await tester.pumpAndSettle();
    expect(find.text('4096 PX'), findsOneWidget);
    expect(find.text('2160 PX'), findsNothing);
  });

  testWidgets('ExportResultDialog uses Material share icon instead of iOS share icon on Android', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportShare: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: true,
        Scaffold(
          body: ExportResultDialog(
            controller: controller,
            result: ExportResult(
              files: const <String>['/tmp/out.jpg'],
              folder: 'GearLab',
              errors: const <String>[],
              gallerySaved: 1,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.share_outlined), findsOneWidget);
    expect(find.byIcon(Icons.ios_share), findsNothing);
  });

  testWidgets('Removing a photo offers Undo SnackBar and restores photo intact', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Directory tmp = Directory.systemTemp.createTempSync('gearlab_undo_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final img.Image raw = img.Image(width: 120, height: 90);
    img.fill(raw, color: img.ColorRgb8(200, 120, 80));
    final File photoFile = File(p.join(tmp.path, 'sunset.jpg'))
      ..writeAsBytesSync(Uint8List.fromList(img.encodeJpg(raw)));

    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      isAndroid: false,
      usesGallery: false,
      dataDirectory: p.join(tmp.path, 'data'),
      exportDirectory: p.join(tmp.path, 'exports'),
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);
    await tester.runAsync(() async {
      await controller.initialize();
      await controller.addPaths(<String>[photoFile.path]);
    });
    controller.setCollageCellCropAlign(
      controller.photos.first.path,
      const Offset(0.4, -0.2),
    );

    await tester.pumpWidget(
      _wrapTestApp(touch: false, EditorPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(controller.photos.length, 1);

    // Click the photo row's remove icon button.
    await tester.tap(find.byTooltip('移除照片').first);
    await tester.pumpAndSettle();
    expect(controller.photos, isEmpty);
    expect(find.text('撤销'), findsOneWidget);

    // Tap Undo and confirm photo + crop alignment return cleanly.
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(controller.photos.length, 1);
    expect(controller.photos.first.name, 'sunset.jpg');
    expect(
      controller.currentStyle.collage.cropAlignFor(controller.photos.first.path),
      const Offset(0.4, -0.2),
    );
  });

  testWidgets('Android shell survives 1.5x system font scale and localizes export errors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportShare: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: true,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(1.5),
          ),
          child: EditorPage(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Open text sheet under 1.5x text scale and verify no overflow.
    await tester.tap(find.text('文字'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Verify gallery save error is localized to Chinese instead of raw English.
    await tester.pumpWidget(
      _wrapTestApp(
        touch: true,
        Scaffold(
          body: ExportResultDialog(
            controller: controller,
            result: ExportResult(
              files: const <String>[],
              folder: 'GearLab',
              errors: const <String>['DSC_01.jpg: gallery save failed'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DSC_01.jpg: 保存到系统相册失败'), findsOneWidget);
  });

  testWidgets('CameraPanel unlocks 4-column wide modal on Android tablet width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(960, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: true,
        Scaffold(
          body: CameraPanel(controller: controller, autofocusSearch: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Wide desktop/tablet modal displays the Done button inside GlDialogFrame.
    expect(find.text('完成'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('setCollageCellCropAlign updates stageRevision without spamming root listeners', () {
    final FakeAppPlatform fake = FakeAppPlatform();
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    int rootNotifies = 0;
    int stageTicks = 0;
    controller.addListener(() => rootNotifies++);
    controller.stageRevision.addListener(() => stageTicks++);

    // First non-zero pan flips hasCustomCropAlign false->true so inspector updates once.
    controller.setCollageCellCropAlign('/a.jpg', const Offset(0.1, 0.0));
    expect(rootNotifies, 1);
    expect(stageTicks, 1);

    // Subsequent high-frequency drag frames update only stageRevision, not root listeners.
    controller.setCollageCellCropAlign('/a.jpg', const Offset(0.2, 0.1));
    controller.setCollageCellCropAlign('/a.jpg', const Offset(0.3, 0.2));
    expect(rootNotifies, 1);
    expect(stageTicks, 3);
  });
}
