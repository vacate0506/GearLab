import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/bootstrap.dart';
import 'package:gearlab/design/components.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/design/tokens.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/camera_panel.dart';
import 'package:gearlab/presentation/editor/color_picker_dialog.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

double _contrast(Color a, Color b) {
  final double l1 = a.computeLuminance();
  final double l2 = b.computeLuminance();
  final double lighter = l1 > l2 ? l1 : l2;
  final double darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectPalette(String name, GlPalette p) {
  expect(_contrast(p.ink, p.surface), greaterThanOrEqualTo(7.0),
      reason: '$name ink/surface');
  expect(_contrast(p.ink2, p.surface), greaterThanOrEqualTo(4.5),
      reason: '$name ink2/surface');
  expect(_contrast(p.ink3, p.surface), greaterThanOrEqualTo(4.5),
      reason: '$name ink3/surface');
  expect(_contrast(p.accent, p.surface), greaterThanOrEqualTo(3.0),
      reason: '$name accent/surface');
  expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5),
      reason: '$name onAccent/accent');
  expect(_contrast(p.accentText, p.surface), greaterThanOrEqualTo(4.5),
      reason: '$name accentText/surface');
  expect(_contrast(p.focus, p.surface), greaterThanOrEqualTo(3.0),
      reason: '$name focus/surface');
  expect(_contrast(p.lineStrong, p.surface), greaterThanOrEqualTo(3.0),
      reason: '$name lineStrong/surface');
  expect(_contrast(p.onInverseAccent, p.ink), greaterThanOrEqualTo(4.5),
      reason: '$name SnackBar onInverseAccent/ink');
}

void main() {
  test('light and dark palettes meet WCAG AA (including SnackBar inverted actions) and lerp cleanly', () {
    _expectPalette('light', GlPalette.light);
    _expectPalette('dark', GlPalette.dark);
    expect(
      _contrast(GlPalette.light.success, GlPalette.light.sunken),
      greaterThanOrEqualTo(4.5),
      reason: 'light success/sunken',
    );
    // Dark hairline tokens must stay visually distinct on raised cards/dialogs.
    expect(
      (GlPalette.dark.lineSoft.r - GlPalette.dark.raised.r).abs() * 255,
      greaterThanOrEqualTo(6),
      reason: 'dark lineSoft must not vanish into dark raised',
    );
    expect(
      (GlPalette.dark.line.r - GlPalette.dark.raised.r).abs() * 255,
      greaterThanOrEqualTo(14),
      reason: 'dark line must stay crisp on dark raised',
    );

    final GlPalette mid = GlPalette.light.lerp(GlPalette.dark, 0.5);
    expect(mid.brightness, Brightness.dark);
    expect(mid.ink, isNot(GlPalette.light.ink));

    for (final Brightness brightness in Brightness.values) {
      final ThemeData theme = GlTheme.build(brightness: brightness, touch: false);
      expect(
        _contrast(
          theme.colorScheme.inversePrimary,
          theme.colorScheme.inverseSurface,
        ),
        greaterThanOrEqualTo(4.5),
        reason: '$brightness ColorScheme.inversePrimary on inverseSurface',
      );
    }
    expect(
      GlPalette.dark.cameraStage.computeLuminance(),
      greaterThan(GlPalette.dark.raised.computeLuminance()),
      reason: 'dark cameraStage plinth should lift above dark raised card',
    );
    final ThemeData winTheme = GlTheme.build(
      brightness: Brightness.dark,
      touch: false,
      platform: TargetPlatform.windows,
    );
    expect(
      winTheme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
    final ThemeData macTheme = GlTheme.build(
      brightness: Brightness.dark,
      touch: false,
      platform: TargetPlatform.macOS,
    );
    expect(
      macTheme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('PingFang SC'),
    );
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

    // Safe Mode must survive tight partial-subtree constraints without overflow.
    await tester.pumpWidget(
      Center(child: SizedBox(width: 48, height: 48, child: errWidget)),
    );
    expect(tester.takeException(), isNull);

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

  testWidgets('GlButton disabled primary button does not force onAccent text color', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await tester.pumpWidget(
        wrapTestApp(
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

  testWidgets('GlColorPickerDialog hue slider spans full 0-360 range and hex commits on Done', (
    WidgetTester tester,
  ) async {
    Color? picked;
    await tester.pumpWidget(
      wrapTestApp(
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

    picked = null;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '#2288CC');
    await tester.pumpAndSettle();
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(picked, const Color(0xFF2288CC));
  });

  testWidgets('GlSliderRow isolates transient drag via stageRevision and commits TalkBack adjustments immediately', (
    WidgetTester tester,
  ) async {
    final GearLabController controller = GearLabController(
      FakeAppPlatform.windows(),
    );
    addTearDown(controller.dispose);

    int controllerNotifies = 0;
    int stageTicks = 0;
    controller.addListener(() => controllerNotifies++);
    controller.stageRevision.addListener(() => stageTicks++);

    await tester.pumpWidget(
      wrapTestApp(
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

    // Non-drag TalkBack / keyboard SemanticsAction.increase calls onChanged
    // without onChangeStart/onChangeEnd and must commit immediately.
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      final Slider slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(0.60);
      await tester.pump();
      expect(controller.currentStyle.cameraScale, closeTo(0.60, 0.001));
      expect(controllerNotifies, 2);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('GlSheetHeader and SerializedCameraCard lifecycle handle updates and disposal cleanly', (
    WidgetTester tester,
  ) async {
    int closed = 0;
    await tester.pumpWidget(
      wrapTestApp(
        touch: true,
        Scaffold(
          body: GlSheetHeader(
            title: '相机模板',
            meta: '164',
            actions: <Widget>[
              GlCompactPill(
                label: '新增模板',
                outlined: true,
                onTap: () {},
              ),
            ],
            onClose: () => closed++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('相机模板'), findsOneWidget);
    expect(find.text('164'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(closed, 1);
    expect(tester.takeException(), isNull);

    final int prevLimit = CameraCatalog.maxCachedThumbs;
    CameraCatalog.clearCacheForTesting();
    CameraCatalog.maxCachedThumbs = 1;
    addTearDown(() {
      CameraCatalog.maxCachedThumbs = prevLimit;
      CameraCatalog.clearCacheForTesting();
    });

    final CameraTemplate first = CameraCatalog.find('ricoh-gr4');
    final CameraTemplate second = CameraCatalog.find('canon-eos-rp');

    await tester.pumpWidget(
      wrapTestApp(
        touch: false,
        Scaffold(
          body: SerializedCameraCard(
            template: first,
            selected: false,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();
    expect(CameraCatalog.thumbs.containsKey(first.id), isTrue);

    // Switching template swaps ref counts and allows LRU eviction of the previous body.
    await tester.pumpWidget(
      wrapTestApp(
        touch: false,
        Scaffold(
          body: SerializedCameraCard(
            template: second,
            selected: true,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();
    expect(CameraCatalog.thumbs.containsKey(second.id), isTrue);
    expect(CameraCatalog.thumbs.containsKey(first.id), isFalse);

    // Unmounting disposes owned clone and releases ref count without throwing.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
