import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/poster_renderer.dart';
import 'package:gearlab/domain/watermark_renderer.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/font_picker_field.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(CameraCatalog.clearCacheForTesting);

  group('EXIF extraction & formatting', () {
    test('extractPhotoExif parses JPEG tags, handles PNG/invalid bytes, and round-trips JSON', () {
      final Uint8List jpg = buildJpegWithExif(
        make: 'NIKON CORPORATION',
        model: 'NIKON Z 5_2',
        lensModel: 'NIKKOR Z 35mm f/1.8 S',
        focalLength: 35,
        focalLength35mm: 52,
        fNumberNum: 18,
        fNumberDen: 10,
        expNum: 1,
        expDen: 500,
        iso: 200,
        dateTimeOriginal: '2026:11:30 15:37:45',
      );
      final PhotoExif exif = extractPhotoExif(jpg);
      expect(exif.hasAny, isTrue);
      expect(exif.canonicalBrand, 'NIKON');
      expect(exif.displayModel, 'ℤ 5 II');
      expect(exif.fullCameraTitle, 'Nikon ℤ 5 II');
      expect(exif.lensModel, 'NIKKOR Z 35mm f/1.8 S');
      expect(exif.focalLength, 35.0);
      expect(exif.focalLength35mm, 52);
      expect(exif.fNumber, closeTo(1.8, 0.01));
      expect(exif.exposureTimeSeconds, closeTo(1 / 500, 0.0001));
      expect(exif.iso, 200);
      expect(exif.formattedDate, '2026.11.30 15:37');
      expect(exif.formatExposureSummary(use35mmFocal: true), '52mm  f/1.8  1/500s  ISO 200');
      expect(exif.formatExposureSummary(use35mmFocal: false), '35mm  f/1.8  1/500s  ISO 200');

      expect(extractPhotoExif(Uint8List.fromList(<int>[1, 2, 3])).isEmpty, isTrue);
      expect(extractPhotoExif(tinyPngBytes).isEmpty, isTrue);

      final PhotoExif restored = PhotoExif.fromJson(exif.toJson());
      expect(restored.make, exif.make);
      expect(restored.model, exif.model);
      expect(restored.lensModel, exif.lensModel);
      expect(restored.focalLength35mm, exif.focalLength35mm);
      expect(restored.fNumber, exif.fNumber);
      expect(restored.iso, exif.iso);
      expect(restored.formattedDate, '2026.11.30 15:37');
    });

    test('canonicalizeBrand and formatCameraModel normalize major brands', () {
      expect(canonicalizeBrand('SONY', model: 'ILCE-7CM2'), 'SONY');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-7CM2'), 'α7C II');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-1M2'), 'α1 II');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-7M2'), 'α7 II');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-7RM3'), 'α7R III');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-6000'), 'α6000');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-6400'), 'α6400');
      expect(formatCameraModel(make: 'NIKON CORPORATION', model: 'NIKON Z_30'), 'ℤ 30');
      expect(canonicalizeBrand('Canon', model: 'Canon EOS R5'), 'CANON');
      expect(formatCameraModel(make: 'Canon', model: 'Canon EOS R5'), 'EOS R5');
      expect(canonicalizeBrand('Panasonic', model: 'DC-S9'), 'LUMIX');
      expect(canonicalizeBrand('RICOH IMAGING COMPANY, LTD.', model: 'RICOH GR IIIx'), 'RICOH');
      expect(canonicalizeBrand('LEICA CAMERA AG', model: 'LEICA Q3'), 'LEICA');
      expect(canonicalizeBrand('SIGMA', model: 'SIGMA fp II'), 'SIGMA');
      expect(formatCameraModel(make: 'SIGMA', model: 'SIGMA fp II'), 'fp II');
    });
  });

  group('WatermarkPlan, field ordering & renderWatermark', () {
    test('resolveWatermarkTextLines respects fieldOrder, enabledFields, and per-photo EXIF', () {
      const PhotoExif nikon = PhotoExif(
        make: 'NIKON CORPORATION',
        model: 'NIKON Z 5_2',
        lensModel: 'NIKKOR Z 35mm f/1.8 S',
        focalLength: 35,
        focalLength35mm: 35,
        fNumber: 1.8,
        exposureTimeSeconds: 1 / 500,
        iso: 100,
        dateTimeOriginal: '2026:11:30 15:37:00',
      );
      const PhotoExif sony = PhotoExif(
        make: 'SONY',
        model: 'ILCE-7CM2',
        focalLength: 50,
        focalLength35mm: 50,
        fNumber: 1.4,
        exposureTimeSeconds: 1 / 1000,
        iso: 200,
      );
      final WatermarkSettings wm = WatermarkSettings(
        fieldOrder: <WatermarkField>[
          WatermarkField.params,
          WatermarkField.model,
          WatermarkField.custom,
          WatermarkField.lens,
          WatermarkField.date,
        ],
        enabledFields: <WatermarkField>{
          WatermarkField.params,
          WatermarkField.model,
          WatermarkField.custom,
        },
        customText: 'SOUTH COAST',
      );

      expect(resolveWatermarkTextLines(settings: wm, exif: nikon), <String>[
        '35mm  f/1.8  1/500s  ISO 100',
        'Nikon ℤ 5 II',
        'SOUTH COAST',
      ]);
      expect(resolveWatermarkTextLines(settings: wm, exif: sony), <String>[
        '50mm  f/1.4  1/1000s  ISO 200',
        'Sony α7C II',
        'SOUTH COAST',
      ]);

      // Missing EXIF model stays empty rather than falling back to camera frame template.
      expect(
        resolveWatermarkFieldValue(field: WatermarkField.model, settings: wm, exif: PhotoExif.empty),
        isEmpty,
      );
      expect(
        resolveWatermarkTextLines(settings: wm, exif: PhotoExif.empty),
        <String>['SOUTH COAST'],
      );
    });

    test('WatermarkPlan fits photo inside canvas across aspect ratios', () {
      final WatermarkSettings settings = WatermarkSettings();
      for (final WatermarkAspect aspect in WatermarkAspect.values) {
        settings.aspect = aspect;
        final WatermarkPlan plan = WatermarkPlan.compute(
          outputWidth: 1080,
          photoAspect: 2 / 3,
          settings: settings,
          lineCount: 3,
        );
        expect(plan.canvasWidth, 1080);
        expect(plan.canvasHeight, greaterThan(0));
        expect(plan.photoRect.left, greaterThanOrEqualTo(0));
        expect(plan.photoRect.top, greaterThanOrEqualTo(0));
        expect(plan.photoRect.right, lessThanOrEqualTo(plan.canvasWidth + 0.5));
        expect(plan.photoRect.bottom, lessThan(plan.canvasHeight));
        if (aspect == WatermarkAspect.landscape) {
          expect(plan.canvasWidth, greaterThan(plan.canvasHeight));
        }
        if (aspect == WatermarkAspect.r9x16) {
          expect(plan.canvasWidth / plan.canvasHeight, closeTo(9 / 16, 0.01));
        }
        if (aspect == WatermarkAspect.r1x1) {
          expect(plan.canvasWidth, plan.canvasHeight);
        }
      }
      expect(
        WatermarkAspect.values.indexOf(WatermarkAspect.r9x16),
        WatermarkAspect.values.indexOf(WatermarkAspect.r16x9) - 1,
      );
    });

    test('renderWatermark outputs valid images in blur/solid and split-bar across all bundled fonts', () async {
      final Uint8List jpg = buildJpegWithExif(width: 240, height: 160);
      final ui.Image photo = await decodeUiImage(jpg);
      final PhotoExif exif = extractPhotoExif(jpg);
      try {
        for (final WatermarkBgStyle bgStyle in WatermarkBgStyle.values) {
          final WatermarkSettings wm = WatermarkSettings(
            bgStyle: bgStyle,
            bgColor: const Color(0xFFF3EEE4),
            textColor: const Color(0xFFC9A96E),
            aspect: WatermarkAspect.r4x3,
            enabledFields: <WatermarkField>{
              WatermarkField.model,
              WatermarkField.params,
              WatermarkField.lens,
              WatermarkField.date,
            },
          );
          final List<String> lines = resolveWatermarkTextLines(settings: wm, exif: exif);
          final WatermarkPlan plan = WatermarkPlan.compute(
            outputWidth: 640,
            photoAspect: photo.width / photo.height,
            settings: wm,
            lineCount: lines.length,
          );
          final ui.Image out = await renderWatermark(
            plan: plan,
            settings: wm,
            exif: exif,
            photo: photo,
          );
          expect(out.width, plan.canvasWidth.round());
          expect(out.height, plan.canvasHeight.round());
          final ByteData? rgba = await out.toByteData(format: ui.ImageByteFormat.rawRgba);
          expect(rgba, isNotNull);
          expect(rgba!.lengthInBytes, out.width * out.height * 4);
          out.dispose();
        }

        // Split-bar left/right slot resolution and rendering across every bundled font.
        final WatermarkSettings splitWm = WatermarkSettings(
          layout: WatermarkLayout.splitBar,
          font: WatermarkFont.serif,
          bgStyle: WatermarkBgStyle.solid,
          bgColor: const Color(0xFFFFFFFF),
          enabledFields: <WatermarkField>{
            WatermarkField.model,
            WatermarkField.params,
            WatermarkField.lens,
            WatermarkField.date,
          },
        );
        final WatermarkSplitContent split = resolveWatermarkSplitContent(
          settings: splitWm,
          exif: exif,
        );
        expect(split.leftPrimary, 'Nikon ℤ 5 II');
        expect(split.leftSecondary, '2026.11.30 15:37');
        expect(split.rightPrimary, contains('35mm'));
        expect(split.rightSecondary, 'NIKKOR Z 35mm f/1.8 S');

        for (final WatermarkFont font in WatermarkFont.values) {
          splitWm.font = font;
          final int lineCount = resolveWatermarkEffectiveLineCount(
            settings: splitWm,
            exif: exif,
          );
          expect(lineCount, 2);
          final WatermarkPlan plan = WatermarkPlan.compute(
            outputWidth: 640,
            photoAspect: photo.width / photo.height,
            settings: splitWm,
            lineCount: lineCount,
          );
          final ui.Image rendered = await renderWatermark(
            plan: plan,
            settings: splitWm,
            exif: exif,
            photo: photo,
          );
          expect(rendered.width, 640);
          expect(rendered.height, plan.canvasHeight.round());
          rendered.dispose();
        }
      } finally {
        photo.dispose();
      }
    });
  });

  group('Controller, painters & FontPickerField', () {
    test('controller persists watermark layout, font, fieldOrder, textColor, customText, and exports unrestricted', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_wm_');
      final String photoPath = ws.writeJpeg('sample_nikon.jpg', bytes: buildJpegWithExif());

      await ws.controller.initialize();
      await ws.controller.addPaths(<String>[photoPath]);
      expect(ws.controller.selectedPhoto!.exif.fullCameraTitle, 'Nikon ℤ 5 II');

      ws.controller.setComposeMode(ComposeMode.watermark);
      ws.controller.setWatermarkLayout(WatermarkLayout.splitBar);
      ws.controller.setWatermarkFont(WatermarkFont.serif);
      ws.controller.setWatermarkBgStyle(WatermarkBgStyle.blur);
      ws.controller.moveWatermarkField(WatermarkField.params, -1);
      ws.controller.setWatermarkFieldEnabled(WatermarkField.custom, true);
      ws.controller.setWatermarkCustomText('BY GEARLAB');
      ws.controller.setWatermarkTextColor(const Color(0xFFC9A96E));
      ws.controller.saveExportSettings(width: 4096, quality: 85, scope: ExportScope.current);
      await ws.controller.persistNow();

      final ExportResult result = await ws.controller.export(
        ExportOptions(
          scope: ExportScope.current,
          width: 0,
          format: ExportFormat.jpg,
          quality: 100,
          folder: ws.exportDir,
        ),
      );
      expect(result.success, isTrue);
      final img.Image? exportedImg = img.decodeJpg(
        await File(result.files.first).readAsBytes(),
      );
      expect(exportedImg, isNotNull);
      expect(exportedImg!.width, greaterThanOrEqualTo(2160));

      final GearLabController reloaded = GearLabController(ws.platform);
      addTearDown(reloaded.dispose);
      await reloaded.initialize();
      expect(reloaded.currentStyle.mode, ComposeMode.watermark);
      expect(reloaded.currentStyle.watermark.layout, WatermarkLayout.splitBar);
      expect(reloaded.currentStyle.watermark.font, WatermarkFont.serif);
      expect(reloaded.currentStyle.watermark.fieldOrder.first, WatermarkField.params);
      expect(reloaded.currentStyle.watermark.customText, 'BY GEARLAB');
      expect(reloaded.currentStyle.watermark.textColor?.toARGB32(), 0xFFC9A96E);
      expect(reloaded.exportWidth, 4096);
      expect(reloaded.exportQuality, 85);
      expect(reloaded.exportScope, ExportScope.current);
    });

    test('EXIF overrides can be edited, persisted, and restored cleanly', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_exif_edit_');
      final String photoPath = ws.writeJpeg(
        'film.jpg',
        bytes: buildJpegWithExif(width: 160, height: 120),
      );

      await ws.controller.initialize();
      await ws.controller.addPaths(<String>[photoPath]);
      ws.controller.setComposeMode(ComposeMode.watermark);
      ws.controller.setWatermarkFieldEnabled(WatermarkField.lens, true);
      ws.controller.setWatermarkFieldEnabled(WatermarkField.date, true);

      ws.controller.setSelectedPhotoExifOverride(WatermarkField.model, 'Leica M6');
      ws.controller.setSelectedPhotoExifOverride(
        WatermarkField.params,
        '35mm  f/2.0  1/250s  Portra 400',
      );
      ws.controller.setSelectedPhotoExifOverride(
        WatermarkField.lens,
        'Summicron-M 35mm f/2',
      );
      ws.controller.setSelectedPhotoExifOverride(WatermarkField.date, '2026.12.01 18:30');

      expect(
        resolveWatermarkTextLines(
          settings: ws.controller.currentStyle.watermark,
          exif: ws.controller.selectedPhoto!.exif,
        ),
        <String>[
          'Leica M6',
          '35mm  f/2.0  1/250s  Portra 400',
          'Summicron-M 35mm f/2',
          '2026.12.01 18:30',
        ],
      );
      await ws.controller.persistNow();

      final GearLabController restored = GearLabController(ws.platform);
      addTearDown(restored.dispose);
      await restored.initialize();
      expect(restored.selectedPhoto!.exif.customModel, 'Leica M6');
      expect(restored.selectedPhoto!.exif.customParams, '35mm  f/2.0  1/250s  Portra 400');
      expect(restored.selectedPhoto!.exif.customLens, 'Summicron-M 35mm f/2');
      expect(restored.selectedPhoto!.exif.customDate, '2026.12.01 18:30');

      restored.clearSelectedPhotoExifOverride(WatermarkField.model);
      expect(restored.selectedPhoto!.exif.hasCustomModel, isFalse);
      expect(
        resolveWatermarkFieldValue(
          field: WatermarkField.model,
          settings: restored.currentStyle.watermark,
          exif: restored.selectedPhoto!.exif,
        ),
        'Nikon ℤ 5 II',
      );
    });

    testWidgets('Watermark inspector supports EXIF quick-edit, color hex badge, and desktop drag-reorder', (
      WidgetTester tester,
    ) async {
      final Uint8List jpg = buildJpegWithExif(width: 200, height: 150);
      final PhotoExif exif = extractPhotoExif(jpg);

      // 1. Desktop: 5 draggable EXIF rows (no arrow_upward clutter) + color hex badge.
      setViewport(tester, const Size(1280, 760));
      final ui.Image? desktopImg = await tester.runAsync(() => decodeUiImage(jpg));
      final GearLabController winCtrl = GearLabController(FakeAppPlatform.windows());
      addTearDown(winCtrl.dispose);
      winCtrl.photos.add(
        PhotoItem(
          path: 'coast.jpg',
          name: 'coast.jpg',
          image: desktopImg!,
          style: winCtrl.currentStyle.clone(),
          exif: exif,
        ),
      );
      winCtrl.selectedIndex = 0;
      winCtrl.setComposeMode(ComposeMode.watermark);

      await tester.pumpWidget(wrapTestApp(EditorPage(controller: winCtrl), touch: false));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.edit_outlined), findsNWidgets(5));
      expect(find.byIcon(Icons.arrow_upward), findsNothing);
      expect(find.byIcon(Icons.drag_indicator), findsNWidgets(5));

      await dragFieldHandle(tester, index: 1, delta: const Offset(0, -56));
      expect(winCtrl.currentStyle.watermark.fieldOrder.first, WatermarkField.params);

      await tester.ensureVisible(find.text('字体颜色'));
      await tester.pumpAndSettle();
      expect(find.textContaining('#F7F6F2'), findsOneWidget);
      winCtrl.setWatermarkTextColor(const Color(0xFFC9A96E));
      await tester.pumpAndSettle();
      expect(find.text('#C9A96E'), findsOneWidget);

      // 2. Android: quick-edit EXIF override/restore, background/style dock tabs, sheet collapse.
      setViewport(tester, const Size(390, 844), registerReset: false);
      final ui.Image? androidImg = await tester.runAsync(() => decodeUiImage(jpg));
      final GearLabController andCtrl = GearLabController(FakeAppPlatform.android());
      addTearDown(andCtrl.dispose);
      andCtrl.photos.add(
        PhotoItem(
          path: 'coast.jpg',
          name: 'coast.jpg',
          image: androidImg!,
          style: andCtrl.currentStyle.clone(),
          exif: exif,
        ),
      );
      andCtrl.selectedIndex = 0;
      andCtrl.setComposeMode(ComposeMode.watermark);

      await tester.pumpWidget(wrapTestApp(EditorPage(controller: andCtrl), touch: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('文字'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('拍摄参数'));
      await tester.pumpAndSettle();
      expect(find.text('编辑拍摄参数'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await tester.pumpAndSettle();
      expect(andCtrl.currentStyle.watermark.fieldOrder.first, WatermarkField.params);

      await tester.enterText(find.byType(TextField).last, '35mm  f/1.4  1/1000s  ISO 100');
      await tester.pumpAndSettle();
      expect(andCtrl.selectedPhoto!.exif.customParams, '35mm  f/1.4  1/1000s  ISO 100');
      await tester.tap(find.text('恢复原图 EXIF'));
      await tester.pumpAndSettle();
      expect(andCtrl.selectedPhoto!.exif.hasCustomParams, isFalse);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('背景'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('纯色印框'));
      await tester.pumpAndSettle();
      expect(andCtrl.currentStyle.watermark.bgStyle, WatermarkBgStyle.solid);

      await tester.tap(find.text('样式'));
      await tester.pumpAndSettle();
      expect(find.text('主图占比'), findsOneWidget);

      await tester.tap(find.byTooltip('收起'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('收起'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    test('painters only repaint when inputs actually change', () async {
      final ui.Image photoA = await makeSolidImage(80, 60, const Color(0xFF406080));
      final ui.Image photoB = await makeSolidImage(80, 60, const Color(0xFF806040));
      try {
        final WatermarkSettings wm = WatermarkSettings();
        final CameraTemplate tpl = CameraCatalog.all.first;
        const PhotoExif exif = PhotoExif(make: 'NIKON', model: 'Z 5_2');

        final WatermarkPainter wm1 = WatermarkPainter(settings: wm, exif: exif, photo: photoA);
        expect(WatermarkPainter(settings: wm, exif: exif, photo: photoA).shouldRepaint(wm1), isFalse);
        wm.textScale = 1.25;
        final WatermarkPainter wmChanged = WatermarkPainter(settings: wm, exif: exif, photo: photoA);
        expect(wmChanged.shouldRepaint(wm1), isTrue);
        expect(
          WatermarkPainter(
            settings: wm,
            exif: exif.copyWith(customModel: 'Leica M6'),
            photo: photoA,
          ).shouldRepaint(wmChanged),
          isTrue,
        );

        final StyleSettings style = StyleSettings();
        PosterPainter makePoster([PhotoExif? customExif]) => PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
          exif: customExif,
        );

        PosterPainter prev = makePoster();
        expect(makePoster().shouldRepaint(prev), isFalse);
        for (final VoidCallback mutate in <VoidCallback>[
          () => style.title = 'Custom',
          () => style.cameraFont = WatermarkFont.editorial,
          () => style.cameraBold = false,
          () => style.cameraItalic = true,
          () => style.cameraOnly = true,
          () => style.showCameraLens = true,
          () => style.cameraFieldOrder = <CameraTextField>[
            CameraTextField.location,
            CameraTextField.title,
            CameraTextField.params,
            CameraTextField.lens,
            CameraTextField.date,
          ],
          () => style.portraitLayout = PortraitPosterLayout.sideWide169,
          () => style.portraitOrder = PortraitSplitOrder.cameraLeft,
          () => style.portraitCameraOrientation = PortraitCameraOrientation.ccw90,
          () => style.landscapeLayout = LandscapePosterLayout.stackPortrait45,
          () => style.titleScale = 1.3,
          () => style.subtitleScale = 1.4,
          () => style.showSubtitle = false,
        ]) {
          mutate();
          final PosterPainter next = makePoster();
          expect(next.shouldRepaint(prev), isTrue);
          prev = next;
        }
        expect(
          makePoster(const PhotoExif(focalLength35mm: 35, fNumber: 2.0, iso: 200)).shouldRepaint(prev),
          isTrue,
        );

        final CollageSettings col = CollageSettings();
        final CollagePainter c1 = CollagePainter(settings: col, photos: <ui.Image>[photoA]);
        expect(CollagePainter(settings: col, photos: <ui.Image>[photoA]).shouldRepaint(c1), isFalse);
        final CollagePainter c2 = CollagePainter(settings: col, photos: <ui.Image>[photoA, photoB]);
        expect(c2.shouldRepaint(c1), isTrue);
        col.font = WatermarkFont.typewriter;
        expect(CollagePainter(settings: col, photos: <ui.Image>[photoA, photoB]).shouldRepaint(c2), isTrue);
      } finally {
        photoA.dispose();
        photoB.dispose();
      }
    });

    test('bundled fonts resolve cleanly and custom fonts validate TTF/OTF headers, persist, and remove', () async {
      expect(resolveWatermarkFontFamily(WatermarkFont.typewriter), kFontFamilyTypewriter);
      expect(resolveWatermarkFontFamily(WatermarkFont.editorial), kFontFamilyEditorial);
      expect(resolveWatermarkFontFamily(WatermarkFont.script), kFontFamilyScript);
      expect(resolveWatermarkFontFamily(WatermarkFont.retroMono), kFontFamilyRetroMono);
      expect(
        resolveWatermarkFontFamily(WatermarkFont.system, customFontFamily: 'GearLabCustom_42'),
        'GearLabCustom_42',
      );
      expect(
        resolveWatermarkFontFallback(
          WatermarkFont.system,
          systemFamily: 'Microsoft YaHei',
          customFontFamily: 'GearLabCustom_42',
        ),
        contains('Microsoft YaHei'),
      );

      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_font_');
      final File bogus = File(p.join(ws.dir.path, 'not_a_font.ttf'))
        ..writeAsStringSync('definitely not a valid sfnt font header');
      expect(await WorkspaceStore(ws.platform).importFontFile(bogus.path), isNull);

      final File sampleFont = File('assets/fonts/CourierPrime-Regular.ttf');
      expect(sampleFont.existsSync(), isTrue);
      final File pickedFont = File(p.join(ws.dir.path, 'MyRetro.ttf'))
        ..writeAsBytesSync(sampleFont.readAsBytesSync());
      ws.platform.pickFontPathResult = pickedFont.path;

      await ws.controller.initialize();
      expect(await ws.controller.importCustomFont(), isTrue);
      final CustomFontEntry entry = ws.controller.customFonts.value.single;
      expect(entry.name, 'MyRetro');
      expect(File(entry.path).existsSync(), isTrue);
      expect(ws.controller.currentStyle.watermark.customFontFamily, entry.family);
      ws.controller.setCameraFont(WatermarkFont.editorial);
      ws.controller.setCameraCustomFont(entry.family);
      ws.controller.setCollageFont(WatermarkFont.typewriter);
      ws.controller.setCollageCustomFont(entry.family);
      await ws.controller.persistNow();

      final GearLabController reloaded = GearLabController(ws.platform);
      addTearDown(reloaded.dispose);
      await reloaded.initialize();
      expect(reloaded.customFonts.value.single.family, entry.family);
      expect(reloaded.currentStyle.watermark.customFontFamily, entry.family);
      expect(reloaded.currentStyle.cameraFont, WatermarkFont.editorial);
      expect(reloaded.currentStyle.cameraCustomFontFamily, entry.family);
      expect(reloaded.currentStyle.collage.font, WatermarkFont.typewriter);
      expect(reloaded.currentStyle.collage.customFontFamily, entry.family);

      reloaded.removeCustomFont(entry.id);
      expect(reloaded.customFonts.value, isEmpty);
      expect(reloaded.currentStyle.watermark.customFontFamily, isEmpty);
      expect(reloaded.currentStyle.cameraCustomFontFamily, isEmpty);
      expect(reloaded.currentStyle.collage.customFontFamily, isEmpty);
    });

    testWidgets(
      'FontPickerField uses anchored live-preview popover on desktop and bottom sheet on mobile',
      (WidgetTester tester) async {
        final GearLabController ctrl = GearLabController(FakeAppPlatform.windows());
        addTearDown(ctrl.dispose);

        Widget buildPicker({required bool touch, double width = 280}) => wrapTestApp(
          touch: touch,
          Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: SizedBox(
                width: width,
                child: AnimatedBuilder(
                  animation: ctrl,
                  builder: (BuildContext context, Widget? _) => FontPickerField(
                    controller: ctrl,
                    selectedFont: ctrl.currentStyle.cameraFont,
                    selectedCustomFontFamily: ctrl.currentStyle.cameraCustomFontFamily,
                    onSelectFont: ctrl.setCameraFont,
                    onSelectCustomFont: ctrl.setCameraCustomFont,
                    applyMode: ComposeMode.camera,
                  ),
                ),
              ),
            ),
          ),
        );

        // 1. Desktop (1280x800): anchored popover (no Dialog) with live hover & Esc revert.
        setViewport(tester, const Size(1280, 800));
        await tester.pumpWidget(buildPicker(touch: false));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('基础字体'), findsOneWidget);
        expect(find.text('悬停或按 ↑↓ 键实时预览'), findsOneWidget);

        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.text('复古画册')));
        await tester.pump();
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.editorial);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('基础字体'), findsNothing);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.system);

        await mouse.moveTo(Offset.zero);
        await tester.pump();
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.sans);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('基础字体'), findsNothing);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.sans);
        expect(find.text('Montserrat'), findsOneWidget);

        // 2. Mobile compact (390x844): Modal Bottom Sheet + TalkBack SemanticsAction.tap.
        setViewport(tester, const Size(390, 844), registerReset: false);
        await tester.pumpWidget(buildPicker(touch: true, width: 340));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(find.text('选择字体'), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);

        final SemanticsHandle sem = tester.ensureSemantics();
        try {
          expect(
            tester.getSemantics(find.bySemanticsLabel('精选字体: 无衬线')),
            matchesSemantics(isButton: true, hasTapAction: true),
          );
          expect(
            tester.getSemantics(find.bySemanticsLabel('打字机')),
            matchesSemantics(isButton: true, hasSelectedState: true, hasTapAction: true),
          );
        } finally {
          sem.dispose();
        }

        await tester.tap(find.text('打字机'));
        await tester.pumpAndSettle();
        expect(find.text('选择字体'), findsNothing);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.typewriter);
        expect(find.text('Courier Prime'), findsOneWidget);

        // 3. Android touch tablet (1024x768, touch: true) also routes to Modal Bottom Sheet.
        setViewport(tester, const Size(1024, 768), registerReset: false);
        await tester.pumpWidget(buildPicker(touch: true, width: 320));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(find.text('选择字体'), findsOneWidget);
        expect(find.text('悬停或按 ↑↓ 键实时预览'), findsNothing);
        await tester.tap(
          find.byTooltip(
            MaterialLocalizations.of(tester.element(find.text('选择字体'))).closeButtonLabel,
          ),
        );
        await tester.pumpAndSettle();

        // 4. Unmounting desktop popover mid-preview cleanly restores font without throwing.
        await tester.pumpWidget(buildPicker(touch: false));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.editorial);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.typewriter);
      },
    );
  });
}
