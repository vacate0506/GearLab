import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/bootstrap.dart';
import 'package:gearlab/design/components.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/design/tokens.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'support/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/camera_panel.dart';
import 'package:gearlab/presentation/editor/color_picker_dialog.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:gearlab/presentation/editor/film_stock_picker.dart';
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

    final Finder hueSlider = find.bySemanticsLabel('色相');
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
    expect(find.byTooltip('收起'), findsOneWidget);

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
    expect(find.byTooltip('收起'), findsNothing);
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

  testWidgets('CameraPanel unlocks 4-column touch sheet on Android tablet width without IME overflow', (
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

    // Android touch tablet routes to the native touch sheet with 4-column grid.
    expect(find.byType(GlSheetHandle), findsOneWidget);
    final SliverGrid firstGrid = tester.widget<SliverGrid>(
      find.byType(SliverGrid).first,
    );
    final SliverGridDelegateWithFixedCrossAxisCount delegate =
        firstGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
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

  testWidgets('clicking a library photo shifts collage start window on desktop and Android', (
    WidgetTester tester,
  ) async {
    final Directory tempDir = Directory.systemTemp.createTempSync(
      'gearlab_collage_click_ui_',
    );
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final Uint8List jpgBytes = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 240, height: 180)),
    );
    final List<String> paths = <String>[];
    for (int i = 1; i <= 6; i++) {
      final File f = File('${tempDir.path}/p0$i.jpg');
      f.writeAsBytesSync(jpgBytes);
      paths.add(f.path);
    }

    // Desktop wide layout: click photo #4 row body -> window shifts to p04..p06 (3/4).
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform desktopPlatform = FakeAppPlatform(
      dataDirectory: p.join(tempDir.path, 'desktop_data'),
      exportDirectory: p.join(tempDir.path, 'desktop_exports'),
    );
    final GearLabController desktopCtrl = GearLabController(desktopPlatform);
    bool desktopDisposed = false;
    addTearDown(() {
      if (!desktopDisposed) desktopCtrl.dispose();
    });

    await tester.runAsync(() async {
      await desktopCtrl.initialize();
      await desktopCtrl.addPaths(paths);
      desktopCtrl.setComposeMode(ComposeMode.collage);
      desktopCtrl.setCollageTemplate(CollageTemplate.grid4);
      await desktopCtrl.persistNow();
    });

    await tester.pumpWidget(
      _wrapTestApp(EditorPage(controller: desktopCtrl), touch: false),
    );
    await tester.pump();

    expect(find.text('已拼 4/4'), findsOneWidget);
    expect(find.text('起点'), findsOneWidget);
    expect(desktopCtrl.collageStartPhotoIndex, 0);

    await tester.tap(find.text('p04.jpg'));
    await tester.pump();

    expect(desktopCtrl.collageStartPhotoIndex, 3);
    expect(
      desktopCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
      <String>['p04.jpg', 'p05.jpg', 'p06.jpg'],
    );
    expect(find.text('已拼 3/4'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    desktopCtrl.dispose();
    desktopDisposed = true;

    // Android compact layout: Scheme 1 Direct-Toggle Contact Sheet.
    // 1-tap excludes/includes photos with zero layout jump, and Manage mode
    // exposes quick delete with a 2.2s non-persisting Undo SnackBar.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;

    final FakeAppPlatform androidPlatform = FakeAppPlatform(
      dataDirectory: p.join(tempDir.path, 'android_data'),
      exportDirectory: p.join(tempDir.path, 'android_exports'),
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportShare: true,
    );
    final GearLabController androidCtrl = GearLabController(androidPlatform);
    bool androidDisposed = false;
    addTearDown(() {
      if (!androidDisposed) androidCtrl.dispose();
    });

    await tester.runAsync(() async {
      await androidCtrl.initialize();
      await androidCtrl.addPaths(paths);
      androidCtrl.setComposeMode(ComposeMode.collage);
      androidCtrl.setCollageTemplate(CollageTemplate.grid4);
      await androidCtrl.persistNow();
    });

    await tester.pumpWidget(
      _wrapTestApp(EditorPage(controller: androidCtrl), touch: true),
    );
    await tester.pump();

    await tester.tap(find.text('照片'));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('已拼 4/4'), findsOneWidget);

    // 1. 1-tap an active tile (p03.jpg) to exclude it immediately.
    final Finder p03Card = find.byKey(ValueKey<PhotoItem>(androidCtrl.photos[2]));
    expect(p03Card, findsOneWidget);
    await tester.tap(p03Card);
    await tester.pump();

    expect(
      androidCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
      <String>['p01.jpg', 'p02.jpg', 'p04.jpg'],
    );
    expect(find.text('已拼 3/4'), findsOneWidget);

    // 2. 1-tap an inactive tile (p05.jpg) to include it immediately.
    final Finder p05Card = find.byKey(ValueKey<PhotoItem>(androidCtrl.photos[4]));
    await tester.tap(p05Card);
    await tester.pump();

    expect(
      androidCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
      <String>['p01.jpg', 'p02.jpg', 'p04.jpg', 'p05.jpg'],
    );
    expect(find.text('已拼 4/4'), findsOneWidget);

    // 3. Enter Manage mode, delete p01.jpg, and verify non-persisting 2.2s SnackBar.
    await tester.tap(find.text('管理'));
    await tester.pump();
    expect(find.text('完成'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pump();

    expect(androidCtrl.photos.length, 5);
    final SnackBar undoBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(undoBar.persist, isFalse);
    expect(undoBar.duration, const Duration(milliseconds: 2200));
    expect(tester.takeException(), isNull);

    // 4. Narrow 320x640 viewport at 1.5x font scale must never overflow in normal or manage mode.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.5),
        ),
        child: _wrapTestApp(EditorPage(controller: androidCtrl), touch: true),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('照片'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('管理'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    androidCtrl.dispose();
    androidDisposed = true;
  });

  testWidgets('Windows desktop shows grab cursor on drag handles and click cursor on buttons', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Directory tempDir = Directory.systemTemp.createTempSync(
      'gearlab_cursor_ui_',
    );
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final Uint8List jpgBytes = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 200, height: 150)),
    );
    final List<String> paths = <String>[];
    for (int i = 1; i <= 3; i++) {
      final File f = File('${tempDir.path}/c0$i.jpg');
      f.writeAsBytesSync(jpgBytes);
      paths.add(f.path);
    }

    final FakeAppPlatform platform = FakeAppPlatform(
      dataDirectory: p.join(tempDir.path, 'data'),
      exportDirectory: p.join(tempDir.path, 'exports'),
    );
    final GearLabController controller = GearLabController(platform);
    bool disposed = false;
    addTearDown(() {
      if (!disposed) controller.dispose();
    });

    await tester.runAsync(() async {
      await controller.initialize();
      await controller.addPaths(paths);
      controller.setComposeMode(ComposeMode.collage);
      controller.setCollageTemplate(CollageTemplate.grid4);
      await controller.persistNow();
    });

    await tester.pumpWidget(
      _wrapTestApp(EditorPage(controller: controller), touch: false),
    );
    await tester.pump();

    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    Future<MouseCursor?> cursorAt(Finder target) async {
      await mouse.moveTo(tester.getCenter(target));
      await tester.pump();
      return RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    }

    // Drag handle icon shows grab cursor.
    expect(
      await cursorAt(find.byIcon(Icons.drag_indicator).first),
      SystemMouseCursors.grab,
    );

    // Export primary GlButton shows click cursor.
    expect(
      await cursorAt(find.text('导出拼图').first),
      SystemMouseCursors.click,
    );

    // Top-bar GlIconButton (import / add) shows click cursor.
    expect(
      await cursorAt(find.byIcon(Icons.add).first),
      SystemMouseCursors.click,
    );

    // Top-bar mode segmented control shows click cursor.
    expect(
      await cursorAt(find.text('水印').first),
      SystemMouseCursors.click,
    );

    // Collage photo row body & remove button show click cursor.
    expect(
      await cursorAt(find.text('c01.jpg')),
      SystemMouseCursors.click,
    );
    expect(
      await cursorAt(find.byIcon(Icons.close).first),
      SystemMouseCursors.click,
    );

    // Disabled GlButton shows basic arrow cursor (not click).
    await tester.pumpWidget(
      _wrapTestApp(
        const Scaffold(
          body: Center(
            child: GlButton(
              label: 'Disabled',
              variant: GlButtonVariant.primary,
              onPressed: null,
            ),
          ),
        ),
        touch: false,
      ),
    );
    await tester.pump();
    expect(
      await cursorAt(find.text('Disabled')),
      SystemMouseCursors.basic,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    disposed = true;
  });

  test('SnackBar inverted action contrast passes WCAG AA in light and dark palettes', () {
    double contrastRatio(Color fg, Color bg) {
      final double l1 = fg.computeLuminance();
      final double l2 = bg.computeLuminance();
      final double lighter = l1 > l2 ? l1 : l2;
      final double darker = l1 > l2 ? l2 : l1;
      return (lighter + 0.05) / (darker + 0.05);
    }

    expect(
      contrastRatio(GlPalette.light.onInverseAccent, GlPalette.light.ink),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(GlPalette.dark.onInverseAccent, GlPalette.dark.ink),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(GlPalette.light.success, GlPalette.light.sunken),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('Safe Mode ErrorWidget renders cleanly and Reduce Motion zeroes glDuration', (
    WidgetTester tester,
  ) async {
    final ErrorWidgetBuilder previous = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = previous);
    installSafeModeErrorHandlers();

    final Widget errWidget = ErrorWidget.builder(
      FlutterErrorDetails(exception: StateError('synthetic boom')),
    );
    await tester.pumpWidget(errWidget);
    expect(find.textContaining('Safe Mode'), findsOneWidget);
    expect(find.textContaining('synthetic boom'), findsOneWidget);

    Duration? resolved;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (BuildContext context) {
            resolved = context.glDuration(GlDuration.normal);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(resolved, Duration.zero);
  });

  testWidgets('Android compact landscape with IME open survives bottom sheet and CameraPanel without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(560, 320);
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
        MediaQuery(
          data: const MediaQueryData(
            size: Size(560, 320),
            padding: EdgeInsets.only(left: 32, right: 32, top: 8, bottom: 16),
            viewInsets: EdgeInsets.only(bottom: 140),
          ),
          child: EditorPage(controller: controller),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('文字'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
  });

  test('GearLabController recovers cleanly from corrupt state.json', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('gearlab_corrupt_');
    try {
      final File stateFile = File(p.join(tmp.path, 'state.json'));
      stateFile.writeAsStringSync('{not-valid-json!!!');
      final GearLabController controller = GearLabController(
        FakeAppPlatform(dataDirectory: tmp.path, exportDirectory: tmp.path),
      );
      await controller.initialize();
      expect(controller.photos, isEmpty);
      expect(controller.selectedIndex, -1);
      controller.dispose();
    } finally {
      tmp.deleteSync(recursive: true);
    }
  });

  test('GlTheme uses PredictiveBackPageTransitionsBuilder for Android', () {
    final ThemeData androidTheme = GlTheme.build(
      brightness: Brightness.light,
      touch: true,
    );
    expect(
      androidTheme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<PredictiveBackPageTransitionsBuilder>(),
    );
  });

  testWidgets('FilmStockPicker survives 300dp split-screen height and exposes TalkBack semantics', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(520, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    FilmStockId selected = FilmStockId.provia100f;
    final SemanticsHandle sem = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapTestApp(
          touch: true,
          Scaffold(
            body: Center(
              child: FilmStockMobileTile(
                selected: selected,
                formatLabel: '135',
                onSelected: (FilmStockId next) => selected = next,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tile exposes one clean semantic button node with onTap (no duplicate badge read).
      expect(
        tester.getSemantics(find.byType(FilmStockMobileTile)),
        matchesSemantics(
          isButton: true,
          hasTapAction: true,
          label: '选择胶卷: Fujifilm Provia 100F, 正片 · 135',
        ),
      );

      await tester.tap(find.byType(FilmStockMobileTile));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Category headers carry Semantics(header: true) and active row exposes selected state.
      final Finder activeRow = find.bySemanticsLabel('Fujifilm Provia 100F');
      expect(activeRow, findsOneWidget);
      expect(
        tester.getSemantics(activeRow),
        matchesSemantics(
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
          label: 'Fujifilm Provia 100F',
        ),
      );
    } finally {
      sem.dispose();
    }
  });

  testWidgets('GlSliderRow transient preview bumps stageRevision without full controller notify until onChangeEnd', (
    WidgetTester tester,
  ) async {
    final GearLabController controller = GearLabController(
      FakeAppPlatform(isWindows: true, isAndroid: false),
    );
    addTearDown(controller.dispose);

    int controllerNotifies = 0;
    int stageTicks = 0;
    controller.addListener(() => controllerNotifies++);
    controller.stageRevision.addListener(() => stageTicks++);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: false,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: GlSliderRow(
              label: '机身比例',
              value: controller.currentStyle.cameraScale,
              min: 0.34,
              max: 0.72,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.cameraScale = v,
              ),
              onChangeEnd: controller.setCameraScale,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Offset center = tester.getCenter(find.byType(Slider));
    final TestGesture gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(stageTicks, greaterThan(0));
    expect(controllerNotifies, 0);

    await gesture.up();
    await tester.pump();
    expect(controllerNotifies, 1);
  });

  testWidgets('Android top bar switches export button to icon-only on 412dp phone at 1.5x text scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 820);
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
        mediaQuery: const MediaQueryData(
          size: Size(412, 820),
          textScaler: TextScaler.linear(1.5),
        ),
        EditorPage(controller: controller),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Export button collapses to an Icon inside FilledButton at 1.5x on 412dp phones.
    final Finder exportBtn = find.byType(FilledButton).first;
    expect(
      find.descendant(of: exportBtn, matching: find.byType(Icon)),
      findsOneWidget,
    );
  });

  testWidgets('GlSliderRow commits non-drag keyboard/SemanticsAction adjustments immediately', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform();
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    int commits = 0;
    controller.addListener(() => commits++);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: false,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: GlSliderRow(
              label: '标题字号',
              value: controller.currentStyle.titleScale,
              min: StyleSettings.kMinTitleScale,
              max: StyleSettings.kMaxTitleScale,
              divisions: 20,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.titleScale = v,
              ),
              onChangeEnd: controller.setTitleScale,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Simulate a TalkBack / keyboard SemanticsAction.increase (calls Slider.onChanged
    // without onChangeStart / onChangeEnd).
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      final Slider slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(1.20);
      await tester.pump();
      expect(controller.currentStyle.titleScale, closeTo(1.20, 0.001));
      expect(commits, 1);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('Collage slider commit via setCollageOuterPadding retains value across template switches', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform();
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);
    controller.setComposeMode(ComposeMode.collage);

    await tester.pumpWidget(
      _wrapTestApp(
        touch: false,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: GlSliderRow(
              label: '外边距',
              value: controller.currentStyle.collage.outerPadding,
              min: 0.0,
              max: 0.14,
              divisions: 28,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.collage.outerPadding = v,
              ),
              onChangeEnd: controller.setCollageOuterPadding,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Offset center = tester.getCenter(find.byType(Slider));
    final TestGesture gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(50, 0));
    await gesture.up();
    await tester.pump();

    final double tuned = controller.currentStyle.collage.outerPadding;
    expect(tuned, greaterThan(0.0));
    expect(controller.currentStyle.collage.preferredOuterPadding, closeTo(tuned, 0.0001));

    // Switching templates must retain the user's slider-tuned outer padding.
    controller.setCollageTemplate(CollageTemplate.grid4);
    expect(controller.currentStyle.collage.outerPadding, closeTo(tuned, 0.0001));
  });
}
