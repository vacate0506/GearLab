import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/components.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/design/tokens.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'support/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/camera_panel.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapApp(
  Widget home, {
  required bool touch,
  Locale locale = const Locale('zh'),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: GlTheme.build(brightness: Brightness.light, touch: touch),
    home: home,
  );
}

void _expectCenteredCardModel(
  WidgetTester tester,
  String model, {
  required double minCardWidth,
}) {
  final Finder textFinder = find.text(model);
  expect(textFinder, findsOneWidget, reason: 'Expected model "$model"');
  final Text textWidget = tester.widget<Text>(textFinder);
  expect(textWidget.textAlign, TextAlign.center);
  expect(textWidget.maxLines, 2);
  expect(textWidget.softWrap, isTrue);

  final Finder cardFinder = find.ancestor(
    of: textFinder,
    matching: find.byType(GlCameraCard),
  );
  expect(cardFinder, findsOneWidget);
  final Size cardSize = tester.getSize(cardFinder);
  expect(
    cardSize.width,
    greaterThanOrEqualTo(minCardWidth),
    reason: 'Card for "$model" is too narrow (${cardSize.width})',
  );
}

void main() {
  testWidgets('GlCameraCard renders centered nameplate and finish badges', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrapApp(
        touch: false,
        Scaffold(
          body: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final CameraTemplate template in CameraCatalog.all)
                  SizedBox(
                    width: 136,
                    height: 108,
                    child: GlCameraCard(
                      image: null,
                      brand: template.brand,
                      model: template.model,
                      selected: template.id == 'canon-eos-r8-mark-ii',
                      width: double.infinity,
                      stageHeight: 66,
                      showBrand: false,
                      finishBadge: switch (template.finish) {
                        CameraFinish.black => const GlCameraFinishBadge(
                          label: '黑',
                          silver: false,
                        ),
                        CameraFinish.silver => const GlCameraFinishBadge(
                          label: '银',
                          silver: true,
                        ),
                        CameraFinish.green => const GlCameraFinishBadge(
                          label: '绿',
                          silver: false,
                          swatchColor: GlBackdrops.finishGreen,
                        ),
                        CameraFinish.white => const GlCameraFinishBadge(
                          label: '白',
                          silver: false,
                          swatchColor: GlBackdrops.finishWhite,
                        ),
                        CameraFinish.orange => const GlCameraFinishBadge(
                          label: '橙',
                          silver: false,
                          swatchColor: GlBackdrops.finishOrange,
                        ),
                        null => null,
                      },
                      onTap: () {},
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final String model in const <String>[
      'EOS R5 Mark II',
      'EOS R6 Mark III',
      'EOS R8 Mark II',
    ]) {
      _expectCenteredCardModel(tester, model, minCardWidth: 130);
    }
    expect(find.byType(GlCameraFinishBadge), findsNWidgets(20));
  });

  testWidgets('CameraPanel uses 4-col Windows / 2-col Android brand sections', (
    WidgetTester tester,
  ) async {
    final List<({Size size, bool touch, double minCardWidth})> viewports =
        <({Size size, bool touch, double minCardWidth})>[
          (size: const Size(1280, 680), touch: false, minCardWidth: 130),
          (size: const Size(360, 780), touch: true, minCardWidth: 120),
        ];

    for (final ({Size size, bool touch, double minCardWidth}) vp in viewports) {
      tester.view.physicalSize = vp.size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final FakeAppPlatform fake = FakeAppPlatform(
        isAndroid: vp.touch,
        isWindows: !vp.touch,
        usesGallery: vp.touch,
      );
      final GearLabController controller = GearLabController(fake);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          touch: vp.touch,
          Scaffold(
            body: CameraPanel(
              key: ValueKey<Size>(vp.size),
              controller: controller,
              autofocusSearch: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // In All view, brand headers group cameras and cards omit repeated brand labels.
      expect(find.text('RICOH'), findsNWidgets(2)); // filter chip + section header

      // Filter to CANON so EOS R5 Mark II / R6 Mark III / R8 Mark II are visible.
      await tester.tap(find.text('CANON').first);
      await tester.pumpAndSettle();

      // Single-brand filter omits repeated CANON label inside every card.
      expect(find.text('CANON'), findsOneWidget);
      for (final String model in const <String>[
        'EOS R5 Mark II',
        'EOS R6 Mark III',
        'EOS R8 Mark II',
      ]) {
        await tester.scrollUntilVisible(
          find.text(model),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        _expectCenteredCardModel(tester, model, minCardWidth: vp.minCardWidth);
      }

      // Filter to SONY to confirm black/silver α7C II finish badges render.
      await tester.tap(find.text('SONY').first);
      await tester.pumpAndSettle();
      expect(find.text('黑'), findsOneWidget);
      expect(find.text('银'), findsOneWidget);

      // Filter to LUMIX to verify S5, S5M2, S1RM2, S1M2 are all shown cleanly.
      await tester.tap(find.text('LUMIX').first);
      await tester.pumpAndSettle();
      for (final String model in const <String>['S5', 'S5M2', 'S1RM2', 'S1M2']) {
        expect(find.text(model), findsOneWidget);
      }
      if (vp.touch) {
        // Android Scheme B sheet omits the redundant bottom Done footer.
        expect(find.text('完成'), findsNothing);
      }
    }
  });

  testWidgets('EditorPage keeps bottom export bar visible on small Windows viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapApp(touch: false, EditorPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    final Finder exportCurrent = find.text('导出当前');
    expect(exportCurrent, findsOneWidget);
    final Rect buttonRect = tester.getRect(exportCurrent);
    expect(buttonRect.bottom, lessThanOrEqualTo(640));
    expect(buttonRect.top, greaterThan(0));
  });

  testWidgets('GlChoiceTile and GlTextField keep zero vertical jitter on state/input changes', (
    WidgetTester tester,
  ) async {
    int selected = 0;
    final TextEditingController textCtrl = TextEditingController();
    addTearDown(textCtrl.dispose);

    await tester.pumpWidget(
      _wrapApp(
        touch: false,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: GlChoiceTile(
                            value: '2160',
                            label: '超清',
                            selected: selected == 2160,
                            onTap: () => setState(() => selected = 2160),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: GlChoiceTile(
                            value: '不限制',
                            label: '原图画质',
                            selected: selected == 0,
                            onTap: () => setState(() => selected = 0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlTextField(
                      controller: textCtrl,
                      hint: '自动识别机型',
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Rect labelBefore = tester.getRect(find.text('超清'));
    final Rect tileBefore = tester.getRect(find.byType(GlChoiceTile).first);
    final Rect fieldBefore = tester.getRect(find.byType(GlTextField));
    expect(fieldBefore.height, 32.0);

    // Toggle selected option and verify 0.0px vertical shift
    await tester.tap(find.text('超清'));
    await tester.pumpAndSettle();

    final Rect labelAfter = tester.getRect(find.text('超清'));
    final Rect tileAfter = tester.getRect(find.byType(GlChoiceTile).first);
    expect(tileAfter.height, tileBefore.height);
    expect(labelAfter.top, labelBefore.top);

    // Focus and type mixed Latin + CJK text, verify TextField height stays 32.0px
    await tester.enterText(find.byType(TextField), 'Sony α7C II 海边日落');
    await tester.pumpAndSettle();
    final Rect fieldAfter = tester.getRect(find.byType(GlTextField));
    expect(fieldAfter.height, 32.0);
  });

  testWidgets('EditorPage TextFields allow Backspace, Delete, and Arrow keys without swallowing them', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapApp(touch: false, EditorPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    // Switch to watermark mode and open the custom text editor
    await tester.tap(find.text('水印'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    final Finder field = find.byType(TextField).first;
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'asdasd');
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asdasd');

    // Verify Backspace reaches EditableText instead of being swallowed by shortcuts
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asdas');

    // Verify ArrowLeft + Delete reaches EditableText too
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asda');
  });

  testWidgets(
    'showCameraPanel guards double-pop on desktop and uses modal sheet on touch tablets',
    (WidgetTester tester) async {
      // 1. Desktop (1280x800, touch: false): rapid double-tap on a card pops only the dialog, never root route.
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: true,
        usesGallery: false,
        supportsOpenFolder: true,
      );
      final GearLabController controller = GearLabController(fake);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          touch: false,
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => Center(
                child: ElevatedButton(
                  onPressed: () => showCameraPanel(context, controller),
                  child: const Text('OPEN_PANEL'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OPEN_PANEL'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);

      final Finder card = find.text('GR IIIx');
      expect(card, findsOneWidget);
      await tester.tap(card);
      await tester.pump(const Duration(milliseconds: 20));
      // Second tap during dialog pop animation must be ignored by _dismissed guard.
      await tester.tap(card, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.text('OPEN_PANEL'), findsOneWidget);
      expect(controller.currentStyle.cameraId, 'ricoh-gr3x');

      // 2. Android touch tablet (1024x600 landscape, touch: true): routes to modal sheet without overflow.
      tester.view.physicalSize = const Size(1024, 600);
      await tester.pumpWidget(
        _wrapApp(
          touch: true,
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => Center(
                child: ElevatedButton(
                  onPressed: () => showCameraPanel(context, controller),
                  child: const Text('OPEN_PANEL_TABLET'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OPEN_PANEL_TABLET'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('GR IIIx'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
