import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/components.dart';
import 'package:gearlab/design/tokens.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/camera_panel.dart';
import 'package:gearlab/presentation/editor/color_picker_dialog.dart';
import 'package:gearlab/presentation/editor/custom_camera_dialog.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:gearlab/presentation/editor/preferences_dialog.dart';
import 'package:gearlab/presentation/editor/release_notes_dialog.dart';
import 'package:gearlab/presentation/editor/reorderable_field_list.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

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
  expect(
    tester.getSize(cardFinder).width,
    greaterThanOrEqualTo(minCardWidth),
    reason: 'Card for "$model" is too narrow',
  );
}

int _firstGridColumns(WidgetTester tester) {
  final SliverGrid grid = tester.widget<SliverGrid>(find.byType(SliverGrid).first);
  return (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount;
}

void main() {
  tearDown(CameraCatalog.clearCacheForTesting);

  testWidgets('GlChoiceTile and GlTextField keep zero vertical jitter on state/input changes', (
    WidgetTester tester,
  ) async {
    int selected = 0;
    final TextEditingController textCtrl = TextEditingController();
    addTearDown(textCtrl.dispose);

    await tester.pumpWidget(
      wrapTestApp(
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
                      clearable: true,
                      clearTooltip: '清空搜索',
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
    expect(find.byTooltip('清空搜索'), findsNothing);

    await tester.tap(find.text('超清'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(GlChoiceTile).first).height, tileBefore.height);
    expect(tester.getRect(find.text('超清')).top, labelBefore.top);

    await tester.enterText(find.byType(TextField), 'Sony α7C II 海边日落');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(GlTextField)).height, 32.0);
    expect(find.byTooltip('清空搜索'), findsOneWidget);
    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    expect(textCtrl.text, isEmpty);
    expect(tester.getRect(find.byType(GlTextField)).height, 32.0);
  });

  testWidgets('EditorPage TextFields allow Backspace, Delete, and Arrow keys without swallowing them', (
    WidgetTester tester,
  ) async {
    setViewport(tester, const Size(1280, 760));
    final GearLabController controller = GearLabController(FakeAppPlatform.windows());
    addTearDown(controller.dispose);

    await tester.pumpWidget(wrapTestApp(EditorPage(controller: controller), touch: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('印框'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    final Finder field = find.byType(TextField).first;
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'asdasd');
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asdasd');

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asdas');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(controller.currentStyle.watermark.customText, 'asda');
  });

  testWidgets(
    'CameraPanel adapts 4-col desktop/tablet & 2-col phone grids and showCameraPanel guards double-pop',
    (WidgetTester tester) async {
      final List<({Size size, bool touch, int expectedCols, double minCardWidth})> cases =
          const <({Size size, bool touch, int expectedCols, double minCardWidth})>[
            (size: Size(1280, 680), touch: false, expectedCols: 4, minCardWidth: 130),
            (size: Size(360, 780), touch: true, expectedCols: 2, minCardWidth: 120),
            (size: Size(960, 720), touch: true, expectedCols: 4, minCardWidth: 120),
          ];

      for (int i = 0; i < cases.length; i++) {
        final ({Size size, bool touch, int expectedCols, double minCardWidth}) vp = cases[i];
        setViewport(tester, vp.size, registerReset: i == 0);
        final GearLabController ctrl = GearLabController(
          vp.touch ? FakeAppPlatform.android() : FakeAppPlatform.windows(),
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          wrapTestApp(
            touch: vp.touch,
            Scaffold(
              body: CameraPanel(
                key: ValueKey<Size>(vp.size),
                controller: ctrl,
                autofocusSearch: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(_firstGridColumns(tester), vp.expectedCols, reason: 'Viewport ${vp.size}');
        if (vp.touch) {
          expect(find.byType(GlSheetHandle), findsOneWidget);
          expect(find.text('完成'), findsNothing);
        }

        if (i < 2) {
          await tester.tap(find.text('CANON').first);
          await tester.pumpAndSettle();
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
          if (i == 0) {
            await tester.tap(find.text('SONY').first);
            await tester.pumpAndSettle();
            expect(find.byType(GlCameraFinishBadge), findsAtLeastNWidgets(2));
          }
        }
        expect(tester.takeException(), isNull);
      }

      // showCameraPanel: rapid double-tap pops only Dialog (never root route), and touch tablet uses sheet.
      setViewport(tester, const Size(1280, 800), registerReset: false);
      final GearLabController panelCtrl = GearLabController(FakeAppPlatform.windows());
      addTearDown(panelCtrl.dispose);

      Widget triggerButton(String label, {required bool touch}) => wrapTestApp(
        touch: touch,
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: ElevatedButton(
                onPressed: () => showCameraPanel(context, panelCtrl),
                child: Text(label),
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(triggerButton('OPEN_PANEL', touch: false));
      await tester.pumpAndSettle();
      // Rapid double-invocation on the same Navigator must only open one Dialog.
      final ElevatedButton openBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      openBtn.onPressed!();
      openBtn.onPressed!();
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);

      final Finder card = find.text('GR IIIx');
      await tester.tap(card);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(card, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('OPEN_PANEL'), findsOneWidget);
      expect(panelCtrl.currentStyle.cameraId, 'ricoh-gr3x');

      setViewport(tester, const Size(1024, 600), registerReset: false);
      await tester.pumpWidget(triggerButton('OPEN_PANEL_TABLET', touch: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OPEN_PANEL_TABLET'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('GR IIIx'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Windows desktop inspector supports EXIF override, drag/keyboard reorder, film hide-screen, export split, and undo removal',
    (WidgetTester tester) async {
      setViewport(tester, const Size(1280, 640));
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_win_ui_');
      final List<String> paths = <String>[
        for (int i = 0; i < 3; i++)
          ws.writeJpeg(
            'sample_$i.jpg',
            bytes: buildJpegWithExif(
              lensModel: 'NIKKOR Z 24-200mm f/4-6.3 VR',
              dateTimeOriginal: '2026:06:04 14:59:00',
            ),
          ),
      ];
      await tester.runAsync(() async {
        await ws.controller.initialize();
        await ws.controller.addPaths(<String>[paths[0]]);
      });

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ws.controller), touch: false),
      );
      await tester.pumpAndSettle();

      // Short 1280x640 viewport: ModeSwitcher in TopBar, single export CTA visible, dynamic footer width.
      expect(tester.getRect(find.text('印框')).bottom, lessThanOrEqualTo(GlSize.topBar + 4));
      expect(tester.getRect(find.text('胶卷')).bottom, lessThanOrEqualTo(GlSize.topBar + 4));
      final Finder singleExport = find.text('导出作品');
      expect(singleExport, findsOneWidget);
      expect(find.text('导出当前'), findsNothing);
      final Rect exportRect = tester.getRect(singleExport);
      expect(exportRect.bottom, lessThanOrEqualTo(640));
      expect(exportRect.top, greaterThan(500));
      expect(find.text('拖入照片或文件夹'), findsOneWidget);
      expect(find.text('2160 px'), findsOneWidget);
      ws.controller.saveExportSettings(width: 4096, quality: 92);
      await tester.pumpAndSettle();
      expect(find.text('4096 px'), findsOneWidget);

      // Expand viewport to standard desktop height for full Camera inspector interaction checks.
      setViewport(tester, const Size(1280, 820), registerReset: false);
      await tester.pumpAndSettle();

      expect(find.byType(ReorderableFieldRow), findsNWidgets(5));
      expect(find.text('NIKKOR Z 24-200mm f/4-6.3 VR'), findsOneWidget);
      expect(find.text('2026.06.04 14:59'), findsOneWidget);

      // Lens inline editor override + restore EXIF.
      await tester.tap(find.text('NIKKOR Z 24-200mm f/4-6.3 VR'));
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.showCameraLens, isTrue);
      expect(tester.getRect(find.byType(GlTextField).first).height, closeTo(32.0, 0.5));
      await tester.enterText(find.byType(TextField), 'Custom 50mm f/1.2');
      await tester.pumpAndSettle();
      expect(ws.controller.selectedPhoto!.exif.customLens, 'Custom 50mm f/1.2');
      await tester.tap(find.byTooltip('恢复原图 EXIF'));
      await tester.pumpAndSettle();
      expect(ws.controller.selectedPhoto!.exif.hasCustomLens, isFalse);

      // Pointer drag on desktop handle reorders fields; Location toggle auto-opens inline editor.
      await dragFieldHandle(tester, index: 0, delta: const Offset(0, 56));
      expect(ws.controller.currentStyle.cameraFieldOrder.first, CameraTextField.params);
      expect(ws.controller.currentStyle.cameraFieldOrder[1], CameraTextField.title);

      await tester.ensureVisible(find.text('地点'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('地点').last);
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.showCameraLocation, isTrue);
      await tester.enterText(find.byType(TextField), '川西 · 四姑娘山');
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.cameraLocation, '川西 · 四姑娘山');

      // Keyboard ArrowUp on focused desktop drag handle reorders without pointer drag.
      Focus.of(tester.element(find.byIcon(Icons.drag_indicator).at(1))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.cameraFieldOrder.first, CameraTextField.title);

      // Dragging row 2 while row 0's inline editor is open collapses row 0 and reorders cleanly.
      await tester.ensureVisible(find.text('标题'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('标题'));
      await tester.pumpAndSettle();
      expect(find.byType(GlTextField), findsOneWidget);
      final Finder thirdHandle = find
          .ancestor(of: find.byIcon(Icons.drag_indicator).at(2), matching: find.byType(SizedBox))
          .first;
      await tester.ensureVisible(thirdHandle);
      await tester.pumpAndSettle();
      final Offset row0TopTarget = tester.getCenter(find.text('标题'));
      final TestGesture dragBelowOpen = await tester.startGesture(tester.getCenter(thirdHandle));
      await tester.pump(const Duration(milliseconds: 20));
      await dragBelowOpen.moveTo(row0TopTarget);
      await tester.pump(const Duration(milliseconds: 50));
      await dragBelowOpen.up();
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.cameraFieldOrder.first, CameraTextField.lens);

      // Cancelled body long-press drag cleans up floating proxy cleanly.
      final TestGesture cancelledLongPress = await tester.startGesture(
        tester.getCenter(find.text('标题')),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await cancelledLongPress.cancel();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Import 2 more photos (total = 3): drop hint hides, export bar splits,
      // photo switch + resetStyle while inline editor open never throws setState-during-build.
      await tester.ensureVisible(find.text('NIKKOR Z 24-200mm f/4-6.3 VR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NIKKOR Z 24-200mm f/4-6.3 VR'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => ws.controller.addPaths(<String>[paths[1], paths[2]]));
      await tester.pumpAndSettle();
      expect(find.text('拖入照片或文件夹'), findsNothing);
      expect(find.text('导出当前'), findsOneWidget);
      expect(find.text('导出 3 张作品'), findsOneWidget);

      ws.controller.selectPhoto(1);
      await tester.pumpAndSettle();
      ws.controller.resetStyle();
      await tester.pumpAndSettle();
      expect(ws.controller.currentStyle.showCameraLens, isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);

      // Film body hides Camera Screen section on desktop.
      await tester.scrollUntilVisible(
        find.text('胶片'),
        -300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('胶片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AE-1'));
      await tester.pumpAndSettle();
      expect(ws.controller.template.id, 'canon-ae1-film');
      expect(find.text('相机屏幕'), findsNothing);

      // Removing photo offers Undo SnackBar and restores photo + cropAlign intact.
      final String firstPath = ws.controller.photos.first.path;
      ws.controller.setCollageCellCropAlign(firstPath, const Offset(0.4, -0.2));
      await tester.tap(find.byTooltip('移除照片').first);
      await tester.pumpAndSettle();
      expect(ws.controller.photos.length, 2);
      expect(find.text('撤销'), findsOneWidget);
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(ws.controller.photos.length, 3);
      expect(ws.controller.currentStyle.collage.cropAlignFor(firstPath), const Offset(0.4, -0.2));
    },
  );

  testWidgets('Windows desktop shows grab cursor on drag handles and click cursor on controls', (
    WidgetTester tester,
  ) async {
    setViewport(tester, const Size(1280, 800));
    final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_cursor_ui_');
    final List<String> paths = <String>[
      for (int i = 1; i <= 3; i++) ws.writeJpeg('c0$i.jpg', width: 200, height: 150),
    ];
    await tester.runAsync(() async {
      await ws.controller.initialize();
      await ws.controller.addPaths(paths);
      ws.controller.setComposeMode(ComposeMode.collage);
      ws.controller.setCollageTemplate(CollageTemplate.grid4);
    });

    await tester.pumpWidget(
      wrapTestApp(EditorPage(controller: ws.controller), touch: false),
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

    expect(await cursorAt(find.byIcon(Icons.drag_indicator).first), SystemMouseCursors.grab);
    expect(await cursorAt(find.text('导出拼图').first), SystemMouseCursors.click);
    expect(await cursorAt(find.byIcon(Icons.add).first), SystemMouseCursors.click);
    expect(await cursorAt(find.text('印框').first), SystemMouseCursors.click);
    expect(await cursorAt(find.text('c01.jpg')), SystemMouseCursors.click);
    expect(await cursorAt(find.byIcon(Icons.close).first), SystemMouseCursors.click);

    await tester.pumpWidget(
      wrapTestApp(
        touch: false,
        const Scaffold(
          body: Center(
            child: GlButton(
              label: 'Disabled',
              variant: GlButtonVariant.primary,
              onPressed: null,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(await cursorAt(find.text('Disabled')), SystemMouseCursors.basic);
  });

  testWidgets(
    'Android lists support >=48dp off-center handle drag, long-press drag, quick-edit sheets, and TalkBack',
    (WidgetTester tester) async {
      setViewport(tester, const Size(390, 844));
      final GearLabController ctrl = GearLabController(FakeAppPlatform.android());
      addTearDown(ctrl.dispose);
      ctrl.setComposeMode(ComposeMode.watermark);
      ctrl.setWatermarkLayout(WatermarkLayout.splitBar);

      await tester.pumpWidget(wrapTestApp(EditorPage(controller: ctrl), touch: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('文字'));
      await tester.pumpAndSettle();

      // Compact split-bar row stride (<72px) and single-speech TalkBack semantics.
      expect(find.text('左栏内容'), findsOneWidget);
      expect(find.text('右栏内容'), findsOneWidget);
      expect(
        tester.getRect(find.text('拍摄时间')).top - tester.getRect(find.text('机型')).top,
        lessThan(72.0),
      );
      final SemanticsHandle sem = tester.ensureSemantics();
      try {
        expect(
          tester.getSemantics(find.bySemanticsLabel('自定义文字, 添加签名、地点或一句话')),
          matchesSemantics(isButton: true, hasTapAction: true),
        );
      } finally {
        sem.dispose();
      }

      // Centered mode: >=48dp off-center handle drag beats outer SingleChildScrollView + long-press drag.
      await tester.tap(find.text('居中排版'));
      await tester.pumpAndSettle();
      final Finder firstHandle = find
          .ancestor(of: find.byIcon(Icons.drag_indicator).first, matching: find.byType(SizedBox))
          .first;
      final Rect handleRect = tester.getRect(firstHandle);
      expect(handleRect.width, greaterThanOrEqualTo(48.0));
      expect(handleRect.height, greaterThanOrEqualTo(48.0));

      await dragFieldHandle(
        tester,
        index: 0,
        delta: const Offset(0, 70),
        fromTopLeftInset: const Offset(6, 6),
      );
      expect(ctrl.currentStyle.watermark.fieldOrder.first, WatermarkField.params);
      expect(ctrl.currentStyle.watermark.fieldOrder[1], WatermarkField.model);

      final TestGesture longPressDrag = await tester.startGesture(
        tester.getCenter(find.text('机型')),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await longPressDrag.moveBy(const Offset(0, -64));
      await tester.pump(const Duration(milliseconds: 50));
      await longPressDrag.up();
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.watermark.fieldOrder.first, WatermarkField.model);

      // Film DateBack uses horizontal GlChoicePillStrip (top-level Film mode).
      ctrl.setComposeMode(ComposeMode.film);
      ctrl.setDateBackEnabled(true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('日期'));
      await tester.pumpAndSettle();
      expect(find.byType(GlChoicePillStrip), findsOneWidget);
      await tester.ensureVisible(find.text('片间'));
      await tester.tap(find.text('片间'));
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.watermark.dateBack.position, DateBackPosition.interFrame);

      // Camera Text section: 5-row ReorderableFieldRow + quick-edit sheet + drag reorder.
      ctrl.setComposeMode(ComposeMode.camera);
      ctrl.setCameraFieldEnabled(CameraTextField.title, false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('文字'));
      await tester.pumpAndSettle();
      expect(find.byType(ReorderableFieldRow), findsNWidgets(5));
      expect(find.byType(GlTextField), findsNothing);

      await tester.tap(find.text('标题'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kyoto Dusk');
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.title, 'Kyoto Dusk');
      expect(ctrl.currentStyle.showTitle, isTrue);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      await dragFieldHandle(tester, index: 0, delta: const Offset(0, 70));
      expect(ctrl.currentStyle.cameraFieldOrder.first, CameraTextField.params);
      expect(ctrl.currentStyle.cameraFieldOrder[1], CameraTextField.title);

      // Collage Before/After paired quick-edit sheet.
      ctrl.setComposeMode(ComposeMode.collage);
      ctrl.setCollageTemplate(CollageTemplate.beforeAfterH);
      await tester.pumpAndSettle();
      await tester.tap(find.text('样式'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('显示 Before / After 标识'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'RAW');
      await tester.enterText(find.byType(TextField).last, 'EDIT');
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.collage.beforeLabel, 'RAW');
      expect(ctrl.currentStyle.collage.afterLabel, 'EDIT');
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Camera Bold/Italic toggles and Scheme A Solo Camera work on Windows and Android', (
    WidgetTester tester,
  ) async {
    // Windows desktop
    setViewport(tester, const Size(1280, 820));
    final GearLabController winCtrl = GearLabController(FakeAppPlatform.windows());
    addTearDown(winCtrl.dispose);

    await tester.pumpWidget(wrapTestApp(EditorPage(controller: winCtrl), touch: false));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.format_bold));
    await tester.tap(find.byIcon(Icons.format_bold));
    await tester.tap(find.byIcon(Icons.format_italic));
    await tester.pumpAndSettle();
    expect(winCtrl.currentStyle.cameraBold, isFalse);
    expect(winCtrl.currentStyle.cameraItalic, isTrue);

    await tester.scrollUntilVisible(
      find.text('仅显示相机'),
      220,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('仅显示相机'));
    await tester.pumpAndSettle();
    expect(winCtrl.currentStyle.cameraOnly, isTrue);
    expect(winCtrl.currentStyle.soloCameraAspect, SoloCameraAspect.r3x4);
    expect(find.text('仅相机 3:4'), findsOneWidget);

    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    expect(winCtrl.currentStyle.soloCameraAspect, SoloCameraAspect.r1x1);
    expect(find.text('仅相机 1:1'), findsOneWidget);

    winCtrl.setEyedropperActive(true);
    expect(winCtrl.eyedropperActive.value, isFalse);

    // Android phone
    setViewport(tester, const Size(360, 780), registerReset: false);
    final GearLabController andCtrl = GearLabController(FakeAppPlatform.android());
    addTearDown(andCtrl.dispose);

    await tester.pumpWidget(wrapTestApp(EditorPage(controller: andCtrl), touch: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('文字'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.format_italic));
    await tester.tap(find.byIcon(Icons.format_italic));
    await tester.pumpAndSettle();
    expect(andCtrl.currentStyle.cameraItalic, isTrue);

    await tester.tap(find.text('版面'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('仅显示相机'));
    await tester.pumpAndSettle();
    expect(andCtrl.currentStyle.cameraOnly, isTrue);
    expect(andCtrl.currentStyle.soloCameraAspect, SoloCameraAspect.r3x4);

    andCtrl.setCamera('leica-m6-film');
    await tester.pumpAndSettle();
    expect(find.text('屏幕'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android and desktop survive 1.5x text scale, IME, SafeArea landscape, System Back, and narrow bottom sheets',
    (WidgetTester tester) async {
      // 1. Android PopScope Back collapses sheet + 340dp IME + 680x360 landscape.
      setViewport(tester, const Size(390, 780));
      final GearLabController andCtrl = GearLabController(FakeAppPlatform.android());
      addTearDown(andCtrl.dispose);

      await tester.pumpWidget(wrapTestApp(EditorPage(controller: andCtrl), touch: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('文字'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('收起'), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.viewInsets = FakeViewPadding.zero;
      setViewport(tester, const Size(680, 360), registerReset: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final ByteData popMsg = const JSONMethodCodec().encodeMethodCall(
        const MethodCall('popRoute'),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/navigation',
        popMsg,
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('收起'), findsNothing);

      // 2. Compact landscape with horizontal SafeArea + 140dp IME.
      setViewport(tester, const Size(560, 320), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          mediaQuery: const MediaQueryData(
            size: Size(560, 320),
            padding: EdgeInsets.only(left: 32, right: 32, top: 8, bottom: 16),
            viewInsets: EdgeInsets.only(bottom: 140),
          ),
          EditorPage(controller: andCtrl),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('文字'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);

      // 3. 412dp phone @ 1.5x text scale collapses top-bar export CTA to icon-only.
      setViewport(tester, const Size(412, 820), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          textScaleFactor: 1.5,
          EditorPage(key: const ValueKey<String>('p412'), controller: andCtrl),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(of: find.byType(FilledButton).first, matching: find.byType(Icon)),
        findsOneWidget,
      );

      // 4. Narrow 320x480 @ 1.5x + 160dp IME quick-edit sheet, plus 320x680 @ 1.5x Export & Preferences sheets.
      setViewport(tester, const Size(320, 480), registerReset: false);
      andCtrl.setComposeMode(ComposeMode.watermark);
      andCtrl.setWatermarkLayout(WatermarkLayout.centered);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          textScaleFactor: 1.5,
          EditorPage(key: const ValueKey<String>('p320'), controller: andCtrl),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('文字'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('自定义文字'));
      await tester.tap(find.text('自定义文字'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      await tester.pumpAndSettle();
      expect(find.text('编辑自定义文字'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding.zero;

      setViewport(tester, const Size(320, 680), registerReset: false);
      for (final Widget sheet in <Widget>[
        ExportDialog(controller: andCtrl, asBottomSheet: true),
        PreferencesDialog(controller: andCtrl, asBottomSheet: true),
      ]) {
        await tester.pumpWidget(
          wrapTestApp(
            touch: true,
            textScaleFactor: 1.5,
            Scaffold(body: sheet),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // 5. Desktop English collage library @ 1.25x & medium 1000x760 camera typography @ 1.5x.
      setViewport(tester, const Size(1280, 760), registerReset: false);
      final GearLabController winCtrl = GearLabController(FakeAppPlatform.windows());
      addTearDown(winCtrl.dispose);
      winCtrl.setComposeMode(ComposeMode.collage);
      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          locale: const Locale('en'),
          textScaleFactor: 1.25,
          EditorPage(key: const ValueKey<String>('win_en'), controller: winCtrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Library'), findsOneWidget);
      expect(tester.takeException(), isNull);

      setViewport(tester, const Size(1000, 760), registerReset: false);
      winCtrl.setComposeMode(ComposeMode.camera);
      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          textScaleFactor: 1.5,
          EditorPage(key: const ValueKey<String>('win_1000'), controller: winCtrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.format_bold), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 6. Landscape phone (<480dp tall) stays in compact sheet layout with zero overflow.
      setViewport(tester, const Size(840, 390), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          EditorPage(key: const ValueKey<String>('and_land'), controller: andCtrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('胶卷'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Empty stage stays empty without photos (even with cameraOnly), Ctrl+Z restores deleted photo, and Android keeps stage arrows',
    (WidgetTester tester) async {
      setViewport(tester, const Size(1280, 800));
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_craft_');
      final GearLabController ctrl = ws.controller;
      await tester.runAsync(() => ctrl.initialize(backgroundCameras: false));

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ctrl), touch: false),
      );
      await tester.pumpAndSettle();

      // Empty stage renders darkroom GlCropMarks with no sample button, even when cameraOnly is toggled.
      expect(find.text('把照片装进相机里'), findsOneWidget);
      expect(find.byType(GlCropMarks), findsOneWidget);
      expect(find.text('试用示例照片'), findsNothing);
      ctrl.setCameraOnly(true);
      await tester.pumpAndSettle();
      expect(find.text('把照片装进相机里'), findsOneWidget);
      ctrl.setCameraOnly(false);
      await tester.pumpAndSettle();

      // Import two photos; Delete removes active photo and Ctrl+Z restores it cleanly.
      final String p1 = ws.writeJpeg('p1.jpg', width: 64, height: 48);
      final String p2 = ws.writeJpeg('p2.jpg', width: 64, height: 48);
      await tester.runAsync(() => ctrl.addPaths(<String>[p1, p2]));
      await tester.pumpAndSettle();
      expect(ctrl.photos.length, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(ctrl.photos.length, 1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(ctrl.photos.length, 2);

      // Android compact stage retains left/right chevron arrows for switching photos.
      setViewport(tester, const Size(390, 844), registerReset: false);
      ctrl.selectPhoto(0);
      await tester.pumpWidget(
        wrapTestApp(
          EditorPage(key: const ValueKey<String>('and_arrows'), controller: ctrl),
          touch: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(ctrl.selectedIndex, 1);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(ctrl.selectedIndex, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Custom camera tab, creator dialog spec hint, 8-handle cropper, and Solo orientation sync work cleanly',
    (WidgetTester tester) async {
      setViewport(tester, const Size(1280, 800));
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_custom_ui_');
      final GearLabController ctrl = ws.controller;
      final String photoPath = ws.writeJpeg('landscape.jpg', width: 96, height: 64);
      await tester.runAsync(() async {
        await ctrl.initialize();
        await ctrl.addPaths(<String>[photoPath]);
      });

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ctrl), touch: false),
      );
      await tester.pumpAndSettle();

      // Short category tabs show 数码 / 胶片 / 自定义 and omit empty 无人机.
      expect(find.text('数码'), findsOneWidget);
      expect(find.text('胶片'), findsOneWidget);
      expect(find.text('自定义'), findsOneWidget);
      expect(find.text('无人机'), findsNothing);

      // Switching to 自定义 shows 新增模板 card and opens creator dialog with spec guidance.
      await tester.tap(find.text('自定义'));
      await tester.pumpAndSettle();
      expect(find.text('新增模板'), findsOneWidget);
      await tester.tap(find.text('新增模板'));
      await tester.pumpAndSettle();
      expect(find.text('添加自定义相机模板'), findsOneWidget);
      expect(find.text('模板图片规格建议'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      // Layout section omits removed 自定义占比, and 仅显示相机 inherits
      // vertical/horizontal camera orientation from the active Photo & Body layout.
      final Finder inspectorScrollable = find
          .byWidgetPredicate(
            (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      await tester.scrollUntilVisible(
        find.text('仅显示相机'),
        300,
        scrollable: inspectorScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('自定义占比'), findsNothing);

      // On landscape photo -> entering 仅显示相机 keeps camera horizontal.
      ctrl.setSoloCameraOrientation(PortraitCameraOrientation.cw90);
      await tester.tap(find.text('仅显示相机'));
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.cameraOnly, isTrue);
      expect(
        ctrl.currentStyle.soloCameraOrientation,
        PortraitCameraOrientation.horizontal,
      );

      // Return to 图文拼排, switch to portrait photo (vertical cw90 camera) ->
      // entering 仅显示相机 automatically preserves vertical orientation.
      await tester.tap(find.text('图文拼排'));
      await tester.pumpAndSettle();
      final String portraitPath = ws.writeJpeg('portrait.jpg', width: 64, height: 96);
      await tester.runAsync(() => ctrl.addPaths(<String>[portraitPath]));
      ctrl.selectPhoto(1);
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅显示相机'));
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.cameraOnly, isTrue);
      expect(
        ctrl.currentStyle.soloCameraOrientation,
        PortraitCameraOrientation.cw90,
      );

      // If portrait Photo & Body was explicitly set to horizontal, 仅显示相机 mirrors horizontal too.
      await tester.tap(find.text('图文拼排'));
      await tester.pumpAndSettle();
      ctrl.setPortraitCameraOrientation(PortraitCameraOrientation.horizontal);
      await tester.tap(find.text('仅显示相机'));
      await tester.pumpAndSettle();
      expect(
        ctrl.currentStyle.soloCameraOrientation,
        PortraitCameraOrientation.horizontal,
      );
      expect(tester.takeException(), isNull);

      // Android narrow phone @ 1.5x text scale: CameraPanel header + full custom camera pick -> save -> edit -> delete flow.
      setViewport(tester, const Size(360, 780), registerReset: false);
      final TestWorkspace andWs = createTestWorkspace(
        prefix: 'gearlab_custom_and_',
        android: true,
      );
      final String customSrc = andWs.writeJpeg('custom_body.jpg', width: 96, height: 64);
      andWs.platform.pickImagePathsResult = <String>[customSrc];
      final GearLabController andCtrl = andWs.controller;
      await tester.runAsync(() => andCtrl.initialize(backgroundCameras: false));

      await tester.pumpWidget(
        wrapTestApp(
          Builder(
            builder: (BuildContext ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCameraPanel(ctx, andCtrl),
                  child: const Text('OPEN_CUSTOM_PANEL'),
                ),
              ),
            ),
          ),
          touch: true,
          textScaleFactor: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OPEN_CUSTOM_PANEL'));
      await tester.pumpAndSettle();
      expect(find.text('新增模板'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('新增模板'));
      await tester.pumpAndSettle();
      expect(find.text('添加自定义相机模板'), findsOneWidget);

      await tester.tap(find.text('选择模板图片'));
      await tester.pump();
      for (int i = 0; i < 40 && find.text('更换图片').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('更换图片'), findsOneWidget);

      // Verify 8-handle 0-slop screen cropper on touch bottom sheet:
      // 1) Drag top-right corner outward -> increases width & moves top upward (not hijacked as move!).
      // 2) Drag bottom edge vertically downward -> increases height without sheet scrolling!
      // 3) Drag interior -> moves box while keeping width/height constant!
      // 4) Toggle 2x zoom cleanly.
      final Finder cropStage = find.descendant(
        of: find.byType(GlDialogFrame),
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is RawGestureDetector &&
              w.behavior == HitTestBehavior.translucent &&
              w.gestures.length == 1,
        ),
      );
      expect(cropStage, findsOneWidget);
      await tester.ensureVisible(cropStage);
      await tester.pumpAndSettle();
      final Rect stageRect = tester.getRect(cropStage);
      // Stage has pad=12, image is 96x64 (aspect 1.5), default screenRect = (0.16, 0.34, 0.50, 0.48).
      final double availW = stageRect.width - 24.0;
      final double availH = stageRect.height - 24.0;
      double drawW = availW;
      double drawH = drawW / 1.5;
      if (drawH > availH) {
        drawH = availH;
        drawW = drawH * 1.5;
      }
      final Rect imgRect = Rect.fromLTWH(
        stageRect.left + (stageRect.width - drawW) / 2,
        stageRect.top + (stageRect.height - drawH) / 2,
        drawW,
        drawH,
      );
      final Offset topRightCorner = Offset(
        imgRect.left + (0.16 + 0.50) * imgRect.width,
        imgRect.top + 0.34 * imgRect.height,
      );
      final TestGesture cornerDrag = await tester.startGesture(topRightCorner);
      await tester.pump(const Duration(milliseconds: 16));
      await cornerDrag.moveBy(const Offset(24, -20));
      await tester.pump(const Duration(milliseconds: 16));
      await cornerDrag.up();
      await tester.pumpAndSettle();
      // Readout badge must have grown beyond default "50% × 48%".
      expect(find.text('50% × 48%'), findsNothing);

      // Drag bottom edge vertically downward inside the scrollable bottom sheet.
      final Offset bottomEdgeMid = Offset(
        imgRect.left + 0.45 * imgRect.width,
        imgRect.top + (0.34 + 0.48) * imgRect.height,
      );
      final TestGesture edgeDrag = await tester.startGesture(bottomEdgeMid);
      await tester.pump(const Duration(milliseconds: 16));
      await edgeDrag.moveBy(const Offset(0, 18));
      await tester.pump(const Duration(milliseconds: 16));
      await edgeDrag.up();
      await tester.pumpAndSettle();

      // Toggle 2x zoom in & back to 1x cleanly.
      await tester.tap(find.text('放大 2×'));
      await tester.pumpAndSettle();
      expect(find.text('还原 1×'), findsOneWidget);
      await tester.tap(find.text('还原 1×'));
      await tester.pumpAndSettle();
      expect(find.text('放大 2×'), findsOneWidget);

      await tester.tap(find.text('保存模板'));
      await tester.pump();
      for (int i = 0; i < 40 && andCtrl.customCameras.value.isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(andCtrl.customCameras.value.length, 1);
      // Saved screen rect reflects BOTH corner resize and vertical bottom-edge drag.
      expect(andCtrl.customCameras.value.single.screen.width, greaterThan(0.55));
      expect(andCtrl.customCameras.value.single.screen.height, greaterThan(0.62));
      expect(tester.takeException(), isNull);

      // Android inline Camera strip also displays an explicit edit icon on custom templates.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: andCtrl), touch: true),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('相机'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('自定义'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

      // Re-open edit dialog via strip edit icon, confirm delete, and verify clean removal.
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('编辑自定义模板'), findsOneWidget);
      await tester.tap(find.text('删除模板').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除模板').last);
      await tester.pumpAndSettle();
      expect(andCtrl.customCameras.value, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Multi-step style Undo/Redo, EXIF suggestion pill, cross-mode 35mm, opaque color picker, and medium collage manager work',
    (WidgetTester tester) async {
      setViewport(tester, const Size(1280, 800));
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_p1_all_');
      final GearLabController ctrl = ws.controller;
      final List<String> paths = <String>[
        for (int i = 0; i < 5; i++) ws.writeJpeg('p$i.jpg', width: 96, height: 64),
      ];
      await tester.runAsync(() async {
        await ctrl.initialize(backgroundCameras: false);
        await ctrl.addPaths(paths);
      });

      // 1. Multi-step Undo/Redo across camera switch, transient slider, and EXIF override.
      expect(ctrl.currentStyle.cameraId, 'ricoh-gr4');
      final double initialScale = ctrl.currentStyle.cameraScale;
      ctrl.setCamera('sony-a7-iv');
      ctrl.previewStyleTransient((StyleSettings s) => s.cameraScale = 0.78);
      ctrl.setCameraScale(0.78);
      ctrl.setSelectedPhotoExifOverride(WatermarkField.lens, 'FE 35mm f/1.4 GM');
      expect(ctrl.canUndoStyle, isTrue);

      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.selectedPhoto!.exif.customLens, isNull);
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraScale, closeTo(initialScale, 0.001));
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraId, 'ricoh-gr4');
      expect(ctrl.canRedoStyle, isTrue);
      expect(ctrl.redoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraId, 'sony-a7-iv');

      // Font hover-preview commit & eyedropper preview commit both restore original values on Undo.
      final WatermarkFont origCamFont = ctrl.currentStyle.cameraFont;
      ctrl.previewFontTransient(
        mode: ComposeMode.camera,
        font: WatermarkFont.serif,
        customFontFamily: '',
      );
      ctrl.setCameraFont(WatermarkFont.serif);
      expect(ctrl.currentStyle.cameraFont, WatermarkFont.serif);
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraFont, origCamFont);

      final Color origTopColor = ctrl.currentStyle.topColor;
      ctrl.previewTopColor(const Color(0xFF123456));
      ctrl.setTopColor(const Color(0xFF123456));
      expect(ctrl.currentStyle.topColor, const Color(0xFF123456));
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.topColor, origTopColor);

      // Reset -> Edit B -> Undo follows strict LIFO without stranding duplicates.
      final StyleUndoSnapshot resetSnap = ctrl.resetStyle();
      ctrl.setCamera('nikon-z8');
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraId, 'ricoh-gr4');
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.cameraId, 'sony-a7-iv');
      // Already undone via stack -> stale SnackBar restore is safely rejected.
      expect(ctrl.restoreStyleSnapshot(resetSnap), isFalse);

      // 2. EXIF suggestion pill + same-model finish suppression + cross-mode 35mm switch.
      ctrl.selectedPhoto!.exif = const PhotoExif(
        make: 'NIKON CORPORATION',
        model: 'NIKON Z 5_2',
        focalLength: 23,
        focalLength35mm: 35,
      );
      expect(ctrl.suggestedExifCamera?.id, 'nikon-z5ii');

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ctrl), touch: false),
      );
      await tester.pumpAndSettle();

      expect(find.text('检测到 EXIF：Nikon Z5II'), findsOneWidget);
      await tester.tap(find.text('切换机身'));
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.cameraId, 'nikon-z5ii');
      expect(find.text('检测到 EXIF：Nikon Z5II'), findsNothing);

      // Same physical model family (black vs silver Zf) never triggers a nag pill.
      ctrl.setCamera('nikon-zf-b');
      ctrl.selectedPhoto!.exif = const PhotoExif(
        make: 'NIKON CORPORATION',
        model: 'NIKON Z f',
      );
      expect(ctrl.suggestedExifCamera, isNull);

      // Cross-mode 等效 35mm 焦距 switch is exposed inside Camera mode too.
      expect(find.text('等效 35mm 焦距'), findsOneWidget);

      // 3. Medium viewport (840×900) Collage exposes Select & Reorder sheet + slot-limit SnackBar.
      setViewport(tester, const Size(840, 900));
      ctrl.setComposeMode(ComposeMode.collage);
      ctrl.setCollageTemplate(CollageTemplate.grid4);
      await tester.pumpAndSettle();
      expect(find.text('选图与排序'), findsOneWidget);
      await tester.tap(find.text('选图与排序'));
      await tester.pumpAndSettle();
      expect(find.byType(GlDialogFrame), findsOneWidget);
      // Tapping the 5th unselected photo circle triggers the slot-limit SnackBar.
      final Finder fifthRow = find.text('p4.jpg');
      expect(fifthRow, findsOneWidget);
      final Finder fifthToggle = find.descendant(
        of: find.byType(GlDialogFrame),
        matching: find.bySemanticsLabel('p4.jpg'),
      );
      await tester.tap(fifthToggle);
      await tester.pumpAndSettle();
      expect(find.text('当前模板最多 4 张，请先取消一张'), findsOneWidget);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      // 4. Opaque GlColorPickerDialog hides opacity slider; alpha-enabled shows it.
      await tester.pumpWidget(
        wrapTestApp(
          const Scaffold(
            body: GlColorPickerDialog(initial: Color(0xFFFFFFFF)),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('透明度'), findsNothing);

      await tester.pumpWidget(
        wrapTestApp(
          const Scaffold(
            body: GlColorPickerDialog(
              initial: Color(0x80FFFFFF),
              enableAlpha: true,
            ),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('透明度'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TopBar & mobile overflow Undo/Redo buttons work and Android tablet 800x1200 @ 1.5x stays overflow-free',
    (WidgetTester tester) async {
      // 1. Desktop TopBar visible Undo/Redo buttons execute style undo/redo.
      setViewport(tester, const Size(1280, 760));
      final GearLabController winCtrl = GearLabController(FakeAppPlatform.windows());
      addTearDown(winCtrl.dispose);
      winCtrl.setCameraScale(0.55);

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: winCtrl), touch: false),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('撤销 (Ctrl+Z)'), findsOneWidget);
      expect(find.byTooltip('重做 (Ctrl+Y)'), findsOneWidget);
      await tester.tap(find.byTooltip('撤销 (Ctrl+Z)'));
      await tester.pumpAndSettle();
      expect(winCtrl.currentStyle.cameraScale, isNot(closeTo(0.55, 0.001)));
      await tester.tap(find.byTooltip('重做 (Ctrl+Y)'));
      await tester.pumpAndSettle();
      expect(winCtrl.currentStyle.cameraScale, closeTo(0.55, 0.001));

      // 2. Android tablet (800x1200, touch, English, 1.5x): zero overflow & no Ctrl+Z tooltip.
      setViewport(tester, const Size(800, 1200), registerReset: false);
      final GearLabController tabletCtrl = GearLabController(
        FakeAppPlatform.android(),
      );
      addTearDown(tabletCtrl.dispose);
      tabletCtrl.setCameraScale(0.60);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          locale: const Locale('en'),
          textScaleFactor: 1.5,
          EditorPage(key: const ValueKey<String>('tablet_en'), controller: tabletCtrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Undo'), findsOneWidget);
      expect(find.byTooltip('Undo (Ctrl+Z)'), findsNothing);
      expect(tester.takeException(), isNull);

      // 3. Mobile phone overflow menu exposes Undo/Redo and Layout & screen sheet title.
      setViewport(tester, const Size(390, 844), registerReset: false);
      final GearLabController phoneCtrl = GearLabController(
        FakeAppPlatform.android(),
      );
      addTearDown(phoneCtrl.dispose);
      phoneCtrl.setCameraScale(0.62);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          EditorPage(key: const ValueKey<String>('phone_undo'), controller: phoneCtrl),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(phoneCtrl.currentStyle.cameraScale, isNot(closeTo(0.62, 0.001)));
      await tester.tap(find.text('版面'));
      await tester.pumpAndSettle();
      expect(find.text('版面与屏幕'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Touch eyedropper provides virtual-trackpad drag, 7x7 loupe, directional nudges, Cancel/Apply, and keeps desktop unchanged',
    (WidgetTester tester) async {
      // Lossless 4-quadrant PNG: TL=Red, TR=Green, BL=Blue, BR=Amber.
      Uint8List buildQuadrantPng() {
        final img.Image im = img.Image(width: 200, height: 150);
        for (int y = 0; y < im.height; y++) {
          for (int x = 0; x < im.width; x++) {
            final bool left = x < im.width ~/ 2;
            final bool top = y < im.height ~/ 2;
            if (top && left) {
              im.setPixelRgb(x, y, 224, 32, 32);
            } else if (top && !left) {
              im.setPixelRgb(x, y, 32, 176, 48);
            } else if (!top && left) {
              im.setPixelRgb(x, y, 32, 64, 224);
            } else {
              im.setPixelRgb(x, y, 224, 176, 32);
            }
          }
        }
        return Uint8List.fromList(img.encodePng(im));
      }

      final TestWorkspace ws = createTestWorkspace(
        prefix: 'gearlab_touch_eyedropper_',
        android: true,
      );
      final String photoPath = p.join(ws.dir.path, 'quadrants.png');
      File(photoPath).writeAsBytesSync(buildQuadrantPng());
      final GearLabController ctrl = ws.controller;
      await tester.runAsync(() async {
        await ctrl.initialize();
        await ctrl.addPaths(<String>[photoPath]);
      });

      final Color origColor = ctrl.currentStyle.topColor;
      expect(origColor, isNot(const Color(0xFFE02020)));

      // 1. Android phone portrait: enter eyedropper from Background sheet.
      setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ctrl), touch: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('背景'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('吸管取色'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();

      expect(ctrl.eyedropperActive.value, isTrue);
      // Mobile bottom dock swaps cleanly into the touch eyedropper bar.
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_trackpad')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_loupe')),
        findsOneWidget,
      );
      expect(find.text('背景'), findsNothing);

      // Verify all 4 directional nudge keys satisfy the 48x48dp touch target.
      for (final String tip in const <String>[
        '左移取色点',
        '上移取色点',
        '下移取色点',
        '右移取色点',
      ]) {
        final Finder keyFinder = find.byTooltip(tip);
        expect(keyFinder, findsOneWidget);
        final Size sz = tester.getSize(keyFinder);
        expect(sz.width, greaterThanOrEqualTo(48));
        expect(sz.height, greaterThanOrEqualTo(48));
      }

      // 2. Virtual trackpad drag starting in the top camera-body half moves
      // the reticle relative to its current position without exiting on lift.
      final Finder trackpad = find.byKey(
        const ValueKey<String>('touch_eyedropper_trackpad'),
      );
      final Rect trackpadRect = tester.getRect(trackpad);
      final Offset topCameraArea = Offset(
        trackpadRect.center.dx,
        trackpadRect.top + 32,
      );
      await tester.timedDragFrom(
        topCameraArea,
        const Offset(-110, -110),
        const Duration(milliseconds: 120),
      );
      await tester.pumpAndSettle();

      expect(ctrl.eyedropperActive.value, isTrue);
      final Color redSample = ctrl.currentStyle.topColor;
      expect((redSample.r * 255).round(), greaterThan(200));
      expect((redSample.g * 255).round(), lessThan(60));
      expect((redSample.b * 255).round(), lessThan(60));

      // 3. Long-press repeat on Right nudge key glides smoothly into Green,
      // and PointerCancelEvent mid-hold stops the periodic timer cleanly.
      final Offset rightCenter = tester.getCenter(find.byTooltip('右移取色点'));
      final TestGesture hold = await tester.startGesture(rightCenter);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 1400));
      await hold.cancel();
      await tester.pumpAndSettle();

      final Color greenSample = ctrl.currentStyle.topColor;
      expect((greenSample.g * 255).round(), greaterThan(150));
      expect((greenSample.r * 255).round(), lessThan(60));

      // Verify no runaway repeat timer continues moving the reticle after cancel.
      final Offset reticleAfterCancel = tester.getCenter(
        find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester.getCenter(
          find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
        ),
        reticleAfterCancel,
      );

      // Single tap on Down nudge key shifts reticle downward cleanly.
      await tester.tap(find.byTooltip('下移取色点'));
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isTrue);
      final Offset reticleAfterDown = tester.getCenter(
        find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
      );
      expect(reticleAfterDown.dy, greaterThan(reticleAfterCancel.dy));

      // Tap-to-jump inside photoRect jumps directly to bottom-left Blue, while
      // tapping outside photoRect (camera-body half) does not move the reticle.
      final Offset photoBottomLeftTap = Offset(
        trackpadRect.left + trackpadRect.width * 0.25,
        trackpadRect.bottom - 48,
      );
      await tester.tapAt(photoBottomLeftTap);
      await tester.pumpAndSettle();
      expect((ctrl.currentStyle.topColor.b * 255).round(), greaterThan(190));
      final Offset reticleInBlue = tester.getCenter(
        find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
      );
      await tester.tapAt(topCameraArea);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(
          find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
        ),
        reticleInBlue,
      );

      // 4. Cancel restores the original color with zero undo entry pushed.
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isFalse);
      expect(ctrl.currentStyle.topColor, origColor);
      expect(ctrl.canUndoStyle, isFalse);
      expect(find.text('背景'), findsOneWidget);

      // 5. Re-enter -> drag to Blue -> external deactivate (System Back) restores origin.
      ctrl.setEyedropperActive(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.timedDragFrom(
        topCameraArea,
        const Offset(-120, 120),
        const Duration(milliseconds: 120),
      );
      await tester.pumpAndSettle();
      expect((ctrl.currentStyle.topColor.b * 255).round(), greaterThan(190));

      ctrl.setEyedropperActive(false);
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.topColor, origColor);
      expect(ctrl.canUndoStyle, isFalse);

      // 6. Re-enter -> drag to Amber -> Apply commits & Undo restores origin.
      ctrl.setEyedropperActive(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.timedDragFrom(
        topCameraArea,
        const Offset(120, 120),
        const Duration(milliseconds: 120),
      );
      await tester.pumpAndSettle();
      final Color amberSample = ctrl.currentStyle.topColor;
      expect((amberSample.r * 255).round(), greaterThan(200));
      expect((amberSample.g * 255).round(), greaterThan(150));
      expect((amberSample.b * 255).round(), lessThan(60));

      await tester.tap(find.text('应用'));
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isFalse);
      expect(ctrl.currentStyle.topColor, amberSample);
      expect(ctrl.undoStyle(), isTrue);
      expect(ctrl.currentStyle.topColor, origColor);

      // 6b. No-op Apply (preview -> setTopColor(origColor)) pushes zero undo entry,
      // and concurrent style edit / photo import never leaks uncommitted preview.
      ctrl.setEyedropperActive(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.topColor, isNot(origColor));
      ctrl.setTopColor(origColor);
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isFalse);
      expect(ctrl.currentStyle.topColor, origColor);
      expect(ctrl.canUndoStyle, isFalse);

      ctrl.setEyedropperActive(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.topColor, isNot(origColor));
      // Concurrent style edit cancels uncommitted eyedropper preview first.
      ctrl.setCameraScale(0.62);
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isFalse);
      expect(ctrl.currentStyle.topColor, origColor);
      expect(ctrl.photos.first.style.topColor, origColor);

      // Concurrent photo import cancels uncommitted preview before cloning style.
      final String photo2Path = p.join(ws.dir.path, 'quadrants2.png');
      File(photo2Path).writeAsBytesSync(buildQuadrantPng());
      ctrl.setEyedropperActive(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.topColor, isNot(origColor));
      await tester.runAsync(() => ctrl.addPaths(<String>[photo2Path]));
      await tester.pumpAndSettle();
      expect(ctrl.eyedropperActive.value, isFalse);
      expect(ctrl.currentStyle.topColor, origColor);
      for (final PhotoItem item in ctrl.photos) {
        expect(item.style.topColor, origColor);
      }

      // 7. Narrow 320x640 @ 1.5x English (2-row) and Landscape 780x360 @ 1.0x
      // (single-row + non-overlapping loupe).
      setViewport(tester, const Size(320, 640), registerReset: false);
      ctrl.setEyedropperActive(true);
      await tester.pumpWidget(
        wrapTestApp(
          EditorPage(
            key: const ValueKey<String>('eyedropper_320_en'),
            controller: ctrl,
          ),
          touch: true,
          locale: const Locale('en'),
          textScaleFactor: 1.5,
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.byTooltip('Move reticle left'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Landscape 780x360 @ 1.0x exercises the single-row control bar & side loupe.
      setViewport(tester, const Size(780, 360), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          EditorPage(
            key: const ValueKey<String>('eyedropper_780_landscape'),
            controller: ctrl,
          ),
          touch: true,
          locale: const Locale('en'),
          textScaleFactor: 1.0,
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsOneWidget);
      expect(find.byTooltip('Move reticle up'), findsOneWidget);
      // Single-row bar places directional nudge keys on the exact same row as Apply.
      expect(
        (tester.getCenter(find.byTooltip('Move reticle up')).dy -
                tester.getCenter(find.text('Apply')).dy)
            .abs(),
        lessThan(4.0),
      );
      // Side-offset fallback guarantees the 7x7 loupe never overlaps the reticle.
      final Rect landscapeReticle = tester.getRect(
        find.byKey(const ValueKey<String>('touch_eyedropper_reticle')),
      );
      final Rect landscapeLoupe = tester.getRect(
        find.byKey(const ValueKey<String>('touch_eyedropper_loupe')),
      );
      expect(landscapeReticle.overlaps(landscapeLoupe), isFalse);
      expect(tester.takeException(), isNull);
      ctrl.setEyedropperActive(false);

      // 8. Desktop pointer mode keeps classic top hint pill without touch bar.
      setViewport(tester, const Size(1280, 760), registerReset: false);
      ctrl.setEyedropperActive(true);
      await tester.pumpWidget(
        wrapTestApp(
          EditorPage(
            key: const ValueKey<String>('eyedropper_desktop'),
            controller: ctrl,
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('点击或拖动照片吸取背景色'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_bar')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_loupe')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Trust safety net (F2/F5/F6/F12/F13/F15) and mobile Scheme C collapsed Undo/Redo/Sync bar work cleanly',
    (WidgetTester tester) async {
      final TestWorkspace ws = createTestWorkspace(
        prefix: 'gearlab_safety_net_',
        android: true,
      );
      final String photo1 = ws.writeJpeg('p1.jpg', width: 300, height: 200);
      final String photo2 = ws.writeJpeg('p2.jpg', width: 300, height: 200);
      final String badFile = p.join(ws.dir.path, 'corrupt.jpg');
      File(badFile).writeAsBytesSync(const <int>[1, 2, 3, 4, 5]);
      final GearLabController ctrl = ws.controller;
      await tester.runAsync(() async {
        await ctrl.initialize();
        await ctrl.addPaths(<String>[photo1]);
      });

      // 1. F5: Corrupt background image is rejected cleanly without mutating style.
      ws.platform.pickImagePathsResult = <String>[badFile];
      final CameraBgPickResult badRes = await tester.runAsync(
        () => ctrl.pickCameraBgImage(),
      ) ?? CameraBgPickResult.cancelled;
      expect(badRes, CameraBgPickResult.invalidImage);
      expect(ctrl.currentStyle.cameraBgStyle, CameraBgStyle.solid);
      expect(ctrl.currentStyle.cameraBgImagePath, isEmpty);

      // 2. Mobile Scheme C: collapsed quick bar hidden when clean 1-photo,
      // appears on edit with Undo/Redo, and adds Sync All with 2+ photos.
      setViewport(tester, const Size(360, 780));
      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: ctrl), touch: true),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mobile_collapsed_quick_bar')),
        findsNothing,
      );

      final double origScale = ctrl.currentStyle.cameraScale;
      ctrl.setCameraScale(0.62);
      await tester.pumpAndSettle();
      final Finder quickBar = find.byKey(
        const ValueKey<String>('mobile_collapsed_quick_bar'),
      );
      expect(quickBar, findsOneWidget);
      await tester.tap(
        find.descendant(of: quickBar, matching: find.byTooltip('撤销')),
      );
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.cameraScale, closeTo(origScale, 0.001));
      await tester.tap(
        find.descendant(of: quickBar, matching: find.byTooltip('重做')),
      );
      await tester.pumpAndSettle();
      expect(ctrl.currentStyle.cameraScale, closeTo(0.62, 0.001));

      // Add a 2nd photo -> Sync All pill appears in collapsed quick bar,
      // hides when bottom sheet opens, and survives 320x640 @ 1.5x.
      await tester.runAsync(() => ctrl.addPaths(<String>[photo2]));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: quickBar, matching: find.text('同步全部')),
        findsOneWidget,
      );
      expect(ctrl.syncAll, isTrue);
      await tester.tap(
        find.descendant(of: quickBar, matching: find.text('同步全部')),
      );
      await tester.pumpAndSettle();
      expect(ctrl.syncAll, isFalse);

      setViewport(tester, const Size(320, 640), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          EditorPage(
            key: const ValueKey<String>('scheme_c_320'),
            controller: ctrl,
          ),
          touch: true,
          textScaleFactor: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('mobile_collapsed_quick_bar')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Opening a bottom sheet hides the collapsed quick bar.
      await tester.tap(find.text('背景'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mobile_collapsed_quick_bar')),
        findsNothing,
      );
      // Corrupt background image from UI surfaces localized SnackBar error.
      await tester.tap(find.text('图片'));
      await tester.pumpAndSettle();
      ws.platform.pickImagePathsResult = <String>[badFile];
      await tester.tap(find.text('选择背景图'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('无法读取所选背景图'), findsOneWidget);

      // 3. F12: ExportDialog hides Scope for 1 photo, shows Scope & batch width
      // for 2+ photos, displays accurate pixel preview & slice subtitle, and
      // wires PopScope Back to cancelExport().
      setViewport(tester, const Size(1280, 760), registerReset: false);
      final TestWorkspace winWs = createTestWorkspace(
        prefix: 'gearlab_export_net_',
        android: false,
      );
      final String winPhoto = winWs.writeJpeg('w1.jpg', width: 300, height: 200);
      final String winPhoto2 = winWs.writeJpeg('w2.jpg', width: 300, height: 200);
      await tester.runAsync(() async {
        await winWs.controller.initialize();
        await winWs.controller.addPaths(<String>[winPhoto]);
      });
      await tester.pumpWidget(
        wrapTestApp(
          Scaffold(body: ExportDialog(controller: winWs.controller)),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('导出范围'), findsNothing);
      expect(find.text('按当前排版设置生成本地作品'), findsOneWidget);
      expect(find.textContaining('2160 ×'), findsOneWidget);

      // With 2+ photos, Scope reappears and ExportScope.all shows batch width summary.
      await tester.runAsync(() => winWs.controller.addPaths(<String>[winPhoto2]));
      await tester.pumpWidget(
        wrapTestApp(
          Scaffold(
            body: ExportDialog(
              key: const ValueKey<String>('export_multi'),
              controller: winWs.controller,
              initialScope: ExportScope.all,
            ),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('导出范围'), findsOneWidget);
      expect(find.text('全部 2 张'), findsOneWidget);
      expect(find.text('输出宽 2160 px · 按各图比例自适应高度'), findsOneWidget);

      winWs.controller.setComposeMode(ComposeMode.collage);
      winWs.controller.setCollageTemplate(CollageTemplate.sliceGrid9);
      await tester.pumpWidget(
        wrapTestApp(
          Scaffold(
            body: ExportDialog(
              key: const ValueKey<String>('export_slice'),
              controller: winWs.controller,
            ),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('按光学切线无损导出 9 张独立切片 JPG'), findsOneWidget);
      expect(find.textContaining('9 张 · 单张'), findsOneWidget);

      // ExportProgressDialog wires PopScope back press directly to cancelExport().
      winWs.controller.busy = true;
      await tester.pumpWidget(
        wrapTestApp(
          Scaffold(body: ExportProgressDialog(controller: winWs.controller)),
          touch: true,
        ),
      );
      await tester.pump();
      final PopScope<dynamic> popScope = tester.widget<PopScope<dynamic>>(
        find.byWidgetPredicate((Widget w) => w is PopScope),
      );
      expect(popScope.canPop, isFalse);
      expect(winWs.controller.exportCancelling, isFalse);
      popScope.onPopInvokedWithResult!(false, null);
      await tester.pump();
      expect(winWs.controller.exportCancelling, isTrue);
      winWs.controller.busy = false;

      // 4. F13: GlColorPickerDialog rejects invalid/signed hex inline, disables Done,
      // exposes & executes saturation TalkBack actions, and uses bottom sheet on touch.
      await tester.pumpWidget(
        wrapTestApp(
          const Scaffold(
            body: GlColorPickerDialog(initial: Color(0xFFFFFFFF)),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '#-12345');
      await tester.pumpAndSettle();
      expect(find.text('请输入 6 位十六进制色值，如 #FFFFFF'), findsOneWidget);
      final GlButton doneBtnInvalid = tester.widget<GlButton>(
        find.widgetWithText(GlButton, '完成'),
      );
      expect(doneBtnInvalid.onPressed, isNull);
      await tester.enterText(find.byType(TextField), '#112233');
      await tester.pumpAndSettle();
      expect(find.text('请输入 6 位十六进制色值，如 #FFFFFF'), findsNothing);
      final GlButton doneBtnValid = tester.widget<GlButton>(
        find.widgetWithText(GlButton, '完成'),
      );
      expect(doneBtnValid.onPressed, isNotNull);

      // Verify Saturation TalkBack customSemanticsActions are exposed and adjust color.
      final Finder planeFinder = find.byWidgetPredicate(
        (Widget w) => w is Semantics && w.properties.label == '饱和度与明度',
      );
      expect(planeFinder, findsOneWidget);
      final Semantics planeSemantics = tester.widget<Semantics>(planeFinder);
      final Map<CustomSemanticsAction, VoidCallback>? customActions =
          planeSemantics.properties.customSemanticsActions;
      expect(customActions, isNotNull);
      final MapEntry<CustomSemanticsAction, VoidCallback> incSat = customActions!
          .entries
          .firstWhere((e) => e.key.label == '提高饱和度');
      final MapEntry<CustomSemanticsAction, VoidCallback> decSat = customActions
          .entries
          .firstWhere((e) => e.key.label == '降低饱和度');
      final String hexBeforeSat =
          tester.widget<TextField>(find.byType(TextField)).controller!.text;
      incSat.value();
      await tester.pumpAndSettle();
      final String hexAfterInc =
          tester.widget<TextField>(find.byType(TextField)).controller!.text;
      expect(hexAfterInc, isNot(hexBeforeSat));
      decSat.value();
      await tester.pumpAndSettle();

      // Touch GlColorPickerDialog.pick presents asBottomSheet.
      setViewport(tester, const Size(390, 844), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          Builder(
            builder: (BuildContext ctx) => Scaffold(
              body: GlButton(
                label: 'OpenPicker',
                onPressed: () => GlColorPickerDialog.pick(
                  ctx,
                  initial: const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
          touch: true,
        ),
      );
      await tester.tap(find.text('OpenPicker'));
      await tester.pumpAndSettle();
      final GlColorPickerDialog pickedDlg = tester.widget<GlColorPickerDialog>(
        find.byType(GlColorPickerDialog),
      );
      expect(pickedDlg.asBottomSheet, isTrue);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      // 5. F6: Custom Camera Dialog protects unsaved edits with discard confirm
      // and explains why Save is disabled.
      setViewport(tester, const Size(1280, 760), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          Builder(
            builder: (BuildContext ctx) => Scaffold(
              body: GlButton(
                label: 'OpenCustom',
                onPressed: () => showCustomCameraDialog(ctx, winWs.controller),
              ),
            ),
          ),
          touch: false,
        ),
      );
      await tester.tap(find.text('OpenCustom'));
      await tester.pumpAndSettle();
      expect(find.text('请先选择一张机身图片'), findsOneWidget);
      // Enter model name to dirty the form -> Cancel shows discard confirmation.
      await tester.enterText(find.byType(TextField).first, 'My Test Body');
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('当前自定义模板有未保存修改，确定要放弃吗？'), findsOneWidget);
      await tester.tap(find.text('继续编辑'));
      await tester.pumpAndSettle();
      expect(find.text('My Test Body'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('放弃修改'));
      await tester.pumpAndSettle();
      expect(find.text('My Test Body'), findsNothing);

      // 6. F15: ReleaseNotesDialog makes Start Using primary and Star secondary.
      await tester.pumpWidget(
        wrapTestApp(
          Scaffold(
            body: ReleaseNotesDialog(
              hasClickedStar: false,
              onDismiss: () {},
              onStarGitHub: () {},
            ),
          ),
          touch: false,
        ),
      );
      await tester.pumpAndSettle();
      final GlButton startBtn = tester.widget<GlButton>(
        find.widgetWithText(GlButton, '开始使用'),
      );
      final GlButton starBtn = tester.widget<GlButton>(
        find.widgetWithText(GlButton, '前往 GitHub 点 Star'),
      );
      expect(startBtn.variant, GlButtonVariant.primary);
      expect(starBtn.variant, GlButtonVariant.secondary);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'v1.1.9 audit P1+P2 hardening: Escape modals, eyedropper key guard & sheet restore, 2x bar scaling, floating quick bar, hex Enter & revert',
    (WidgetTester tester) async {
      // 1. Desktop: eyedropper blocks ArrowRight/Delete, '?' opens shortcuts, ExportDialog closes on Esc.
      setViewport(tester, const Size(1280, 800));
      final TestWorkspace desk = createTestWorkspace(
        prefix: 'gearlab_audit_p1p2_desk_',
        android: false,
      );
      final String d1 = desk.writeJpeg('d1.jpg', width: 320, height: 240);
      final String d2 = desk.writeJpeg('d2.jpg', width: 320, height: 240);
      await tester.runAsync(() async {
        await desk.controller.initialize();
        await desk.controller.addPaths(<String>[d1, d2]);
      });
      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: desk.controller), touch: false),
      );
      await tester.pumpAndSettle();

      desk.controller.setCameraBgStyle(CameraBgStyle.solid);
      desk.controller.setEyedropperActive(true);
      await tester.pumpAndSettle();
      expect(desk.controller.selectedIndex, 0);
      expect(desk.controller.photos.length, 2);

      // ArrowRight and Delete must not switch or delete photos while eyedropper is active.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(desk.controller.selectedIndex, 0);
      expect(desk.controller.photos.length, 2);

      // Escape exits eyedropper.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(desk.controller.eyedropperActive.value, isFalse);

      // Keyboard shortcut icon opens Shortcuts dialog and Done closes it.
      await tester.tap(find.byTooltip('快捷键 (?)'));
      await tester.pumpAndSettle();
      expect(find.text('快捷键'), findsOneWidget);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      // ExportDialog closes cleanly on Escape on desktop.
      await tester.tap(find.text('导出 2 张作品'));
      await tester.pumpAndSettle();
      expect(find.byType(ExportDialog), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(ExportDialog), findsNothing);

      // 2. ColorPickerDialog: Enter confirms valid hex, split swatch reverts to initial color.
      Color? pickedColor;
      await tester.pumpWidget(
        wrapTestApp(
          Builder(
            builder: (BuildContext ctx) => Scaffold(
              body: GlButton(
                label: 'Pick',
                onPressed: () async {
                  pickedColor = await GlColorPickerDialog.pick(
                    ctx,
                    initial: const Color(0xFF112233),
                  );
                },
              ),
            ),
          ),
          touch: false,
        ),
      );
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '#445566');
      await tester.pumpAndSettle();
      // Tap original half to revert back to #112233.
      await tester.tap(find.byTooltip('恢复原色'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '#112233',
      );
      // Enter valid hex and submit via keyboard action -> closes and returns color.
      await tester.enterText(find.byType(TextField), '#AABBCC');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(GlColorPickerDialog), findsNothing);
      expect(pickedColor, const Color(0xFFAABBCC));

      // 3. Mobile: floating quick bar keeps stage height invariant, eyedropper restores Background sheet,
      // and _TouchEyedropperBar survives 320dp @ 2.0x text scale with zero overflow.
      setViewport(tester, const Size(390, 844), registerReset: false);
      final TestWorkspace mob = createTestWorkspace(
        prefix: 'gearlab_audit_p1p2_mob_',
        android: true,
      );
      final String m1 = mob.writeJpeg('m1.jpg', width: 320, height: 240);
      await tester.runAsync(() async {
        await mob.controller.initialize();
        await mob.controller.addPaths(<String>[m1]);
      });
      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: mob.controller), touch: true),
      );
      await tester.pumpAndSettle();

      // Measure stage height before first edit (quick bar hidden) vs after edit (floating quick bar visible).
      final double stageHeightBefore = tester
          .getSize(find.byType(LayoutBuilder).at(1))
          .height;
      mob.controller.setCameraBgStyle(CameraBgStyle.solid);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mobile_collapsed_quick_bar')),
        findsOneWidget,
      );
      final double stageHeightAfter = tester
          .getSize(find.byType(LayoutBuilder).at(1))
          .height;
      expect(stageHeightAfter, stageHeightBefore);

      // Open Background sheet (index 3), enter eyedropper, exit -> Background sheet restores.
      await tester.tap(find.text('背景'));
      await tester.pumpAndSettle();
      expect(find.text('吸管取色'), findsOneWidget);
      mob.controller.setEyedropperActive(true);
      await tester.pumpAndSettle();
      expect(find.text('吸管取色'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_bar')),
        findsOneWidget,
      );
      mob.controller.setEyedropperActive(false);
      await tester.pumpAndSettle();
      expect(find.text('吸管取色'), findsOneWidget);

      // Stress _TouchEyedropperBar at 320dp width & 2.0x text scale -> zero overflow.
      mob.controller.setEyedropperActive(true);
      setViewport(tester, const Size(320, 740), registerReset: false);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 740),
            textScaler: TextScaler.linear(2.0),
          ),
          child: wrapTestApp(EditorPage(controller: mob.controller), touch: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('touch_eyedropper_bar')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
