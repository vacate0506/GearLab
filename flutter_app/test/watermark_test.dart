import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/poster_renderer.dart';
import 'package:gearlab/domain/watermark_renderer.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'support/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:gearlab/presentation/editor/font_picker_field.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';
import 'package:image/image.dart' as img;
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

Uint8List _buildJpegWithExif({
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

Future<ui.Image> _decodeUiImage(Uint8List bytes) async {
  final ui.Codec codec = await ui.instantiateImageCodec(bytes);
  final ui.FrameInfo frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EXIF extraction & formatting', () {
    test('extractPhotoExif reads JPEG EXIF tags accurately', () {
      final Uint8List jpg = _buildJpegWithExif(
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
      expect(
        exif.formatExposureSummary(use35mmFocal: true),
        '52mm  f/1.8  1/500s  ISO 200',
      );
      expect(
        exif.formatExposureSummary(use35mmFocal: false),
        '35mm  f/1.8  1/500s  ISO 200',
      );
    });

    test('extractPhotoExif returns empty on PNG or invalid bytes', () {
      expect(extractPhotoExif(Uint8List.fromList(<int>[1, 2, 3])).isEmpty, isTrue);
      final img.Image plain = img.Image(width: 8, height: 8);
      final Uint8List png = Uint8List.fromList(img.encodePng(plain));
      expect(extractPhotoExif(png).isEmpty, isTrue);
    });

    test('canonicalizeBrand and formatCameraModel normalize major brands', () {
      expect(canonicalizeBrand('SONY', model: 'ILCE-7CM2'), 'SONY');
      expect(formatCameraModel(make: 'SONY', model: 'ILCE-7CM2'), 'α7C II');
      expect(formatCameraModel(make: 'NIKON CORPORATION', model: 'NIKON Z_30'), 'ℤ 30');
      expect(canonicalizeBrand('Canon', model: 'Canon EOS R5'), 'CANON');
      expect(formatCameraModel(make: 'Canon', model: 'Canon EOS R5'), 'EOS R5');
      expect(canonicalizeBrand('Panasonic', model: 'DC-S9'), 'LUMIX');
      expect(canonicalizeBrand('RICOH IMAGING COMPANY, LTD.', model: 'RICOH GR IIIx'), 'RICOH');
      expect(canonicalizeBrand('LEICA CAMERA AG', model: 'LEICA Q3'), 'LEICA');
    });

    test('PhotoExif JSON round-trip preserves fields', () {
      const PhotoExif original = PhotoExif(
        make: 'FUJIFILM',
        model: 'X-M5',
        lensModel: 'XF23mmF2 R WR',
        focalLength: 23,
        focalLength35mm: 35,
        fNumber: 2.0,
        exposureTimeSeconds: 0.004,
        iso: 400,
        dateTimeOriginal: '2026:11:30 12:00:00',
      );
      final PhotoExif restored = PhotoExif.fromJson(original.toJson());
      expect(restored.make, original.make);
      expect(restored.model, original.model);
      expect(restored.lensModel, original.lensModel);
      expect(restored.focalLength35mm, original.focalLength35mm);
      expect(restored.fNumber, original.fNumber);
      expect(restored.iso, original.iso);
      expect(restored.formattedDate, '2026.11.30 12:00');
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

      final List<String> nikonLines = resolveWatermarkTextLines(
        settings: wm,
        exif: nikon,
      );
      expect(nikonLines, <String>[
        '35mm  f/1.8  1/500s  ISO 100',
        'Nikon ℤ 5 II',
        'SOUTH COAST',
      ]);

      final List<String> sonyLines = resolveWatermarkTextLines(
        settings: wm,
        exif: sony,
      );
      expect(sonyLines, <String>[
        '50mm  f/1.4  1/1000s  ISO 200',
        'Sony α7C II',
        'SOUTH COAST',
      ]);

      // Missing EXIF model must remain empty rather than falling back to camera frame template.
      expect(
        resolveWatermarkFieldValue(
          field: WatermarkField.model,
          settings: wm,
          exif: PhotoExif.empty,
        ),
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

    test('renderWatermark outputs valid image with custom text color in blur and solid modes', () async {
      final Uint8List jpg = _buildJpegWithExif(width: 240, height: 160);
      final ui.Image photo = await _decodeUiImage(jpg);
      final PhotoExif exif = extractPhotoExif(jpg);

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
        final List<String> lines = resolveWatermarkTextLines(
          settings: wm,
          exif: exif,
        );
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
        final ByteData? rgba = await out.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        expect(rgba, isNotNull);
        expect(rgba!.lengthInBytes, out.width * out.height * 4);
        out.dispose();
      }
      photo.dispose();
    });
  });

  group('Controller & UI watermark integration', () {
    test('controller persists fieldOrder, textColor, customText, and exports unrestricted', () async {
      final Directory tmp = await Directory.systemTemp.createTemp('gearlab_wm_');
      try {
        final File photoFile = File('${tmp.path}/sample_nikon.jpg');
        await photoFile.writeAsBytes(_buildJpegWithExif());
        final Directory exportDir = Directory('${tmp.path}/out');
        final FakeAppPlatform platform = FakeAppPlatform(
          dataDirectory: '${tmp.path}/data',
          exportDirectory: exportDir.path,
        );

        final GearLabController controller = GearLabController(platform);
        await controller.initialize();
        await controller.addPaths(<String>[photoFile.path]);
        expect(controller.photos.length, 1);
        expect(controller.selectedPhoto!.exif.fullCameraTitle, 'Nikon ℤ 5 II');

        controller.setComposeMode(ComposeMode.watermark);
        controller.setWatermarkBgStyle(WatermarkBgStyle.blur);
        controller.moveWatermarkField(WatermarkField.params, -1);
        controller.setWatermarkFieldEnabled(WatermarkField.custom, true);
        controller.setWatermarkCustomText('BY GEARLAB');
        controller.setWatermarkTextColor(const Color(0xFFC9A96E));
        controller.saveExportSettings(
          width: 4096,
          quality: 85,
          scope: ExportScope.current,
        );
        await controller.persistNow();

        final ExportResult result = await controller.export(
          ExportOptions(
            scope: ExportScope.current,
            width: 0,
            format: ExportFormat.jpg,
            quality: 100,
            folder: exportDir.path,
          ),
        );
        expect(result.success, isTrue);
        expect(result.files.length, 1);
        expect(File(result.files.first).existsSync(), isTrue);
        final img.Image? exportedImg = img.decodeJpg(
          await File(result.files.first).readAsBytes(),
        );
        expect(exportedImg, isNotNull);
        expect(exportedImg!.width, greaterThanOrEqualTo(2160));
        controller.dispose();

        // Reload from state.json and verify order, customText & textColor
        final GearLabController reloaded = GearLabController(platform);
        await reloaded.initialize();
        expect(reloaded.currentStyle.mode, ComposeMode.watermark);
        expect(reloaded.currentStyle.watermark.fieldOrder.first, WatermarkField.params);
        expect(reloaded.currentStyle.watermark.customText, 'BY GEARLAB');
        expect(reloaded.currentStyle.watermark.textColor?.toARGB32(), 0xFFC9A96E);
        expect(reloaded.exportWidth, 4096);
        expect(reloaded.exportQuality, 85);
        expect(reloaded.exportScope, ExportScope.current);
        reloaded.dispose();
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    testWidgets('Scheme B Switch list, reordering, font color picker, and inline ExportDialog', (
      WidgetTester tester,
    ) async {
      final Uint8List jpg = _buildJpegWithExif(width: 200, height: 150);
      final PhotoExif exif = extractPhotoExif(jpg);

      final List<({Size size, bool touch})> viewports = <({Size size, bool touch})>[
        (size: const Size(1280, 760), touch: false),
        (size: const Size(390, 844), touch: true),
      ];

      for (final ({Size size, bool touch}) vp in viewports) {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ui.Image? decoded = await tester.runAsync<ui.Image>(
          () => _decodeUiImage(jpg),
        );
        expect(decoded, isNotNull);

        final FakeAppPlatform platform = FakeAppPlatform(
          isAndroid: vp.touch,
          isWindows: !vp.touch,
          usesGallery: vp.touch,
        );
        final GearLabController controller = GearLabController(platform);
        controller.photos.add(
          PhotoItem(
            path: 'coast.jpg',
            name: 'coast.jpg',
            image: decoded!,
            style: controller.currentStyle.clone(),
            exif: exif,
          ),
        );
        controller.selectedIndex = 0;

        await tester.pumpWidget(
          _wrapApp(EditorPage(controller: controller), touch: vp.touch),
        );
        await tester.pumpAndSettle();

        // Switch to watermark mode
        await tester.tap(find.text('水印'));
        await tester.pumpAndSettle();
        expect(controller.currentStyle.mode, ComposeMode.watermark);
        expect(tester.takeException(), isNull);

        if (vp.touch) {
          // Android Scheme 2: full-bleed preview initially, tap dock "文字" to open sheet.
          expect(find.text('照片'), findsOneWidget);
          await tester.tap(find.text('文字'));
          await tester.pumpAndSettle();
          expect(find.byTooltip('收起'), findsOneWidget);
        }

        // Redundant EXIF summary banner is removed on both platforms.
        expect(find.textContaining('已识别 EXIF'), findsNothing);

        // All 5 reorderable fields (4 EXIF + custom text) expose inline editing.
        expect(find.text('机型'), findsOneWidget);
        expect(find.text('拍摄参数'), findsOneWidget);
        expect(find.text('镜头'), findsOneWidget);
        expect(find.text('拍摄日期'), findsOneWidget);
        expect(find.text('自定义文字'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsNWidgets(5));

        // Move 拍摄参数 up to #1
        final Finder upButtons = find.byIcon(Icons.arrow_upward);
        await tester.ensureVisible(upButtons.at(1));
        await tester.pumpAndSettle();
        await tester.tap(upButtons.at(1));
        await tester.pumpAndSettle();
        expect(controller.currentStyle.watermark.fieldOrder.first, WatermarkField.params);

        // Font color section with hex badge
        await tester.ensureVisible(find.text('字体颜色'));
        await tester.pumpAndSettle();
        expect(find.text('字体颜色'), findsOneWidget);
        expect(find.textContaining('#F7F6F2'), findsOneWidget);

        // Pick a preset color and verify hex badge updates
        controller.setWatermarkTextColor(const Color(0xFFC9A96E));
        await tester.pumpAndSettle();
        expect(find.text('#C9A96E'), findsOneWidget);

        if (vp.touch) {
          await tester.tap(find.text('背景'));
          await tester.pumpAndSettle();
          expect(find.text('9:16'), findsOneWidget);
          expect(find.text('16:9'), findsOneWidget);
          await tester.tap(find.text('纯色印框'));
          await tester.pumpAndSettle();
          expect(controller.currentStyle.watermark.bgStyle, WatermarkBgStyle.solid);

          await tester.tap(find.text('样式'));
          await tester.pumpAndSettle();
          expect(find.text('主图占比'), findsOneWidget);

          // Collapse sheet returns to full-bleed preview
          await tester.tap(find.byTooltip('收起'));
          await tester.pumpAndSettle();
          expect(find.byTooltip('收起'), findsNothing);
        }

        // Switch to collage mode
        await tester.tap(find.text('拼图'));
        await tester.pumpAndSettle();
        expect(controller.currentStyle.mode, ComposeMode.collage);
        expect(controller.currentStyle.collage.template, CollageTemplate.grid9);
        expect(
          controller.currentStyle.collage.bgColor.toARGB32(),
          0xFFFFFFFF,
        );
        expect(tester.takeException(), isNull);
        if (vp.touch) {
          await tester.tap(find.text('模板'));
          await tester.pumpAndSettle();
        }
        expect(find.text('九宫格'), findsOneWidget);
        expect(find.text('编号九宫格'), findsOneWidget);
        expect(find.text('黑底九宫格'), findsNothing);
        expect(find.text('左右对比'), findsOneWidget);
        expect(
          find.text('导出拼图'),
          vp.touch ? findsOneWidget : findsNWidgets(2),
        );

        // Switch back to camera mode and test film camera category + hidden screen section
        await tester.tap(find.text('机身'));
        await tester.pumpAndSettle();
        expect(controller.currentStyle.mode, ComposeMode.camera);
        if (vp.touch) {
          // Mode change keeps sheet open at index 0 (camera section)
          expect(find.text('胶片相机'), findsOneWidget);
        }
        await tester.tap(find.text('胶片相机'));
        await tester.pumpAndSettle();
        expect(find.text('AE-1'), findsOneWidget);
        await tester.tap(find.text('AE-1'));
        await tester.pumpAndSettle();
        expect(controller.template.id, 'canon-ae1-film');
        expect(controller.template.isFilm, isTrue);
        if (vp.touch) {
          // Screen dock button is hidden for film cameras
          expect(find.text('屏幕'), findsNothing);
        } else {
          expect(find.text('胶卷型号'), findsNothing);
          expect(find.text('相机屏幕'), findsNothing);
        }
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
      }
    });

    test('CollagePlan, renderCollage, film renderPoster, and collage export work cleanly', () async {
      final Directory tmp = await Directory.systemTemp.createTemp('gearlab_col_');
      try {
        final File f1 = File('${tmp.path}/p1.jpg')
          ..writeAsBytesSync(_buildJpegWithExif(width: 240, height: 160));
        final File f2 = File('${tmp.path}/p2.jpg')
          ..writeAsBytesSync(_buildJpegWithExif(width: 160, height: 240));
        final ui.Image img1 = await _decodeUiImage(f1.readAsBytesSync());
        final ui.Image img2 = await _decodeUiImage(f2.readAsBytesSync());

        for (final CollageTemplate tpl in <CollageTemplate>[
          CollageTemplate.grid9Numbered,
          CollageTemplate.triptych,
          CollageTemplate.longVertical,
          CollageTemplate.beforeAfterH,
        ]) {
          final CollageSettings col = CollageSettings();
          applyCollageTemplateDefaults(col, tpl);
          final CollagePlan plan = CollagePlan.compute(
            outputWidth: 720,
            photoAspects: <double>[img1.width / img1.height, img2.width / img2.height],
            settings: col,
          );
          expect(plan.canvasWidth, 720);
          expect(plan.canvasHeight, greaterThan(0));
          expect(plan.cells, isNotEmpty);
          final ui.Image rendered = await renderCollage(
            plan: plan,
            settings: col,
            photos: <ui.Image>[img1, img2],
          );
          expect(rendered.width, plan.canvasWidth.round());
          expect(rendered.height, plan.canvasHeight.round());
          rendered.dispose();
        }

        // Film camera poster renders cleanly with no screen cutout
        final CameraTemplate filmTpl = CameraCatalog.find('canon-ae1-film');
        final StyleSettings filmStyle = StyleSettings(
          cameraId: filmTpl.id,
          subtitle: 'Kodak Portra 400',
        );
        final PosterPlan filmPlan = PosterPlan.forWidth(
          640,
          img1.width / img1.height,
        );
        final ui.Image filmPoster = await renderPoster(
          plan: filmPlan,
          style: filmStyle,
          template: filmTpl,
          photo: img1,
          camera: null,
        );
        expect(filmPoster.width, 640);
        expect(filmPoster.height, greaterThan(0));
        filmPoster.dispose();

        // Controller collage export writes a single valid JPEG
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: true,
          dataDirectory: '${tmp.path}/app',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.addPaths(<String>[f1.path, f2.path]);
        ctrl.setComposeMode(ComposeMode.collage);
        expect(ctrl.currentStyle.collage.showBeforeAfterLabels, isFalse);
        ctrl.setCollageTemplate(CollageTemplate.beforeAfterH);
        expect(ctrl.currentStyle.collage.showBeforeAfterLabels, isFalse);
        final ExportResult res = await ctrl.export(
          ExportOptions(
            scope: ExportScope.all,
            width: 1080,
            format: ExportFormat.jpg,
            quality: 92,
            folder: '${tmp.path}/exports',
          ),
        );
        expect(res.errors, isEmpty);
        expect(res.files.length, 1);
        expect(File(res.files.single).existsSync(), isTrue);
        img1.dispose();
        img2.dispose();
        ctrl.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    testWidgets('ExportDialog(executeInline: true) stays in one modal route through completion', (
      WidgetTester tester,
    ) async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_inline_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final File photoFile = File('${tmp.path}/inline.jpg')
        ..writeAsBytesSync(_buildJpegWithExif(width: 160, height: 120));
      final ui.Image? decoded = await tester.runAsync<ui.Image>(
        () => _decodeUiImage(photoFile.readAsBytesSync()),
      );
      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: true,
        supportsOpenFolder: true,
        exportDirectory: '${tmp.path}/exports',
      );
      final GearLabController controller = GearLabController(fake)
        ..exportFolder = '${tmp.path}/exports';
      controller.photos.add(
        PhotoItem(
          path: photoFile.path,
          name: 'inline.jpg',
          image: decoded!,
          style: StyleSettings(mode: ComposeMode.watermark),
          exif: extractPhotoExif(photoFile.readAsBytesSync()),
        ),
      );
      controller.selectedIndex = 0;
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          touch: false,
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => ExportDialog(
                      controller: controller,
                      executeInline: true,
                    ),
                  );
                },
                child: const Text('launch'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('launch'));
      await tester.pumpAndSettle();
      expect(find.text('开始导出'), findsOneWidget);
      expect(find.text('1440'), findsOneWidget);
      expect(find.text('2160'), findsOneWidget);
      expect(find.text('4096'), findsOneWidget);
      expect(find.text('1080'), findsNothing);
      expect(find.text('原图画质'), findsNothing);
      expect(find.text('PNG'), findsNothing);
      expect(find.text('90'), findsOneWidget);

      // Pick 1440 so test JPEG encode finishes rapidly, then start inline export.
      await tester.tap(find.text('1440'));
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.tap(find.text('开始导出'));
        for (int i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
          if (find.text('导出完成').evaluate().isNotEmpty) break;
        }
      });

      expect(find.text('导出完成'), findsOneWidget);
      expect(find.text('打开文件夹'), findsOneWidget);
    });

    test('cancelExport stops a multi-photo export batch cleanly', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_cancel_');
      try {
        final List<String> paths = <String>[];
        for (int i = 0; i < 4; i++) {
          final File f = File('${tmp.path}/photo_$i.jpg')
            ..writeAsBytesSync(_buildJpegWithExif(width: 120, height: 90));
          paths.add(f.path);
        }
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: true,
          dataDirectory: '${tmp.path}/app',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.addPaths(paths);
        ctrl.setComposeMode(ComposeMode.watermark);

        // Request cancellation as soon as the first photo starts processing.
        void onProgress() {
          if (ctrl.busy && ctrl.progress.total == 4 && !ctrl.exportCancelling) {
            ctrl.cancelExport();
          }
        }
        ctrl.exportProgress.addListener(onProgress);
        final ExportResult res = await ctrl.export(
          ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            format: ExportFormat.jpg,
            quality: 90,
            folder: '${tmp.path}/exports',
          ),
        );
        ctrl.exportProgress.removeListener(onProgress);

        expect(res.cancelled, isTrue);
        expect(res.files.length, lessThan(4));
        expect(ctrl.busy, isFalse);
        expect(ctrl.exportCancelling, isFalse);
        ctrl.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('longHorizontal collage fits all 9 photos inside canvas bounds without clipping', () {
      final CollageSettings col = CollageSettings();
      applyCollageTemplateDefaults(col, CollageTemplate.longHorizontal);
      final List<double> nineAspects = <double>[
        1.5, 1.5, 1.5, 1.5, 1.5, 0.667, 0.667, 0.667, 1.5,
      ];
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: 2000.0,
        photoAspects: nineAspects,
        settings: col,
      );
      expect(plan.cells.length, 9);
      expect(plan.canvasWidth, 2000.0);
      expect(plan.cells.first.rect.left, greaterThan(0));
      expect(plan.cells.last.rect.right, lessThanOrEqualTo(plan.canvasWidth));
      // Symmetric left/right padding inside canvas bounds
      final double leftPad = plan.cells.first.rect.left;
      final double rightPad = plan.canvasWidth - plan.cells.last.rect.right;
      expect((leftPad - rightPad).abs(), lessThan(1.0));
    });

    test('reorderPhoto reorders photos cleanly and preserves selection', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_reord_');
      try {
        final List<String> paths = <String>[];
        for (int i = 0; i < 3; i++) {
          final File f = File('${tmp.path}/p_$i.jpg')
            ..writeAsBytesSync(_buildJpegWithExif(width: 80, height: 60));
          paths.add(f.path);
        }
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: true,
          dataDirectory: '${tmp.path}/app',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.addPaths(paths);
        ctrl.selectPhoto(0); // p_0.jpg
        expect(ctrl.photos.map((PhotoItem e) => e.name).toList(), <String>[
          'p_0.jpg',
          'p_1.jpg',
          'p_2.jpg',
        ]);

        // Drag p_0 (index 0) to index 2 (onReorderItem adjusted index)
        ctrl.reorderPhoto(0, 2);
        expect(ctrl.photos.map((PhotoItem e) => e.name).toList(), <String>[
          'p_1.jpg',
          'p_2.jpg',
          'p_0.jpg',
        ]);
        expect(ctrl.selectedPhoto?.name, 'p_0.jpg');

        // Drag p_0 (index 2) back to index 0
        ctrl.reorderPhoto(2, 0);
        expect(ctrl.photos.map((PhotoItem e) => e.name).toList(), <String>[
          'p_0.jpg',
          'p_1.jpg',
          'p_2.jpg',
        ]);
        expect(ctrl.selectedIndex, 0);
        ctrl.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('EXIF overrides can be edited, persisted, and restored cleanly', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_exif_edit_');
      try {
        final File photoFile = File('${tmp.path}/film.jpg')
          ..writeAsBytesSync(
            _buildJpegWithExif(
              width: 160,
              height: 120,
              make: 'NIKON CORPORATION',
              model: 'NIKON Z 5_2',
              lensModel: 'NIKKOR Z 35mm f/1.8 S',
            ),
          );
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: true,
          dataDirectory: '${tmp.path}/data',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.initialize();
        await ctrl.addPaths(<String>[photoFile.path]);
        ctrl.setComposeMode(ComposeMode.watermark);
        ctrl.setWatermarkFieldEnabled(WatermarkField.lens, true);
        ctrl.setWatermarkFieldEnabled(WatermarkField.date, true);

        ctrl.setSelectedPhotoExifOverride(WatermarkField.model, 'Leica M6');
        ctrl.setSelectedPhotoExifOverride(
          WatermarkField.params,
          '35mm  f/2.0  1/250s  Portra 400',
        );
        ctrl.setSelectedPhotoExifOverride(
          WatermarkField.lens,
          'Summicron-M 35mm f/2',
        );
        ctrl.setSelectedPhotoExifOverride(
          WatermarkField.date,
          '2026.12.01 18:30',
        );

        final List<String> editedLines = resolveWatermarkTextLines(
          settings: ctrl.currentStyle.watermark,
          exif: ctrl.selectedPhoto!.exif,
        );
        expect(editedLines, <String>[
          'Leica M6',
          '35mm  f/2.0  1/250s  Portra 400',
          'Summicron-M 35mm f/2',
          '2026.12.01 18:30',
        ]);
        await ctrl.persistNow();
        ctrl.dispose();

        // Reload from disk and verify overrides survive restart.
        final GearLabController restored = GearLabController(fake);
        await restored.initialize();
        expect(restored.photos.length, 1);
        expect(restored.selectedPhoto!.exif.customModel, 'Leica M6');
        expect(
          restored.selectedPhoto!.exif.customParams,
          '35mm  f/2.0  1/250s  Portra 400',
        );
        expect(restored.selectedPhoto!.exif.customLens, 'Summicron-M 35mm f/2');
        expect(restored.selectedPhoto!.exif.customDate, '2026.12.01 18:30');

        // Clearing override restores original parsed EXIF.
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
        restored.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('painters only repaint when inputs actually change', () async {
      final ui.Image photoA = await _decodeUiImage(
        _buildJpegWithExif(width: 80, height: 60),
      );
      final ui.Image photoB = await _decodeUiImage(
        _buildJpegWithExif(width: 80, height: 60),
      );
      try {
        final WatermarkSettings wm = WatermarkSettings();
        final CameraTemplate tpl = CameraCatalog.all.first;
        const PhotoExif exif = PhotoExif(make: 'NIKON', model: 'Z 5_2');

        final WatermarkPainter wm1 = WatermarkPainter(
          settings: wm,
          exif: exif,
          photo: photoA,
        );
        final WatermarkPainter wmSame = WatermarkPainter(
          settings: wm,
          exif: exif,
          photo: photoA,
        );
        expect(wmSame.shouldRepaint(wm1), isFalse);

        wm.textScale = 1.25;
        final WatermarkPainter wmChanged = WatermarkPainter(
          settings: wm,
          exif: exif,
          photo: photoA,
        );
        expect(wmChanged.shouldRepaint(wm1), isTrue);

        final WatermarkPainter wmExifEdited = WatermarkPainter(
          settings: wm,
          exif: exif.copyWith(customModel: 'Leica M6'),
          photo: photoA,
        );
        expect(wmExifEdited.shouldRepaint(wmChanged), isTrue);

        final StyleSettings style = StyleSettings();
        final PosterPainter p1 = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        final PosterPainter pSame = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(pSame.shouldRepaint(p1), isFalse);

        style.title = 'Custom';
        final PosterPainter pChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(pChanged.shouldRepaint(p1), isTrue);

        style.cameraFont = WatermarkFont.editorial;
        final PosterPainter pFontChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(pFontChanged.shouldRepaint(pChanged), isTrue);

        style.portraitLayout = PortraitPosterLayout.sideWide169;
        final PosterPainter pPortraitLayoutChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(pPortraitLayoutChanged.shouldRepaint(pFontChanged), isTrue);

        style.portraitOrder = PortraitSplitOrder.cameraLeft;
        final PosterPainter pPortraitOrderChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pPortraitOrderChanged.shouldRepaint(pPortraitLayoutChanged),
          isTrue,
        );

        style.portraitCameraOrientation = PortraitCameraOrientation.ccw90;
        final PosterPainter pPortraitOrientChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pPortraitOrientChanged.shouldRepaint(pPortraitOrderChanged),
          isTrue,
        );

        style.landscapeLayout = LandscapePosterLayout.stackPortrait45;
        final PosterPainter pLandscapeLayoutChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pLandscapeLayoutChanged.shouldRepaint(pPortraitOrientChanged),
          isTrue,
        );

        style.titleScale = 1.3;
        final PosterPainter pTitleScaleChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pTitleScaleChanged.shouldRepaint(pLandscapeLayoutChanged),
          isTrue,
        );

        style.subtitleScale = 1.4;
        final PosterPainter pSubtitleScaleChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pSubtitleScaleChanged.shouldRepaint(pTitleScaleChanged),
          isTrue,
        );

        style.showSubtitle = false;
        final PosterPainter pShowSubtitleChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
        );
        expect(
          pShowSubtitleChanged.shouldRepaint(pSubtitleScaleChanged),
          isTrue,
        );

        final PosterPainter pExifChanged = PosterPainter(
          style: style,
          template: tpl,
          photo: photoA,
          camera: null,
          exif: const PhotoExif(focalLength35mm: 35, fNumber: 2.0, iso: 200),
        );
        expect(
          pExifChanged.shouldRepaint(pShowSubtitleChanged),
          isTrue,
        );

        final CollageSettings col = CollageSettings();
        final CollagePainter c1 = CollagePainter(
          settings: col,
          photos: <ui.Image>[photoA],
        );
        final CollagePainter cSame = CollagePainter(
          settings: col,
          photos: <ui.Image>[photoA],
        );
        expect(cSame.shouldRepaint(c1), isFalse);

        final CollagePainter cChanged = CollagePainter(
          settings: col,
          photos: <ui.Image>[photoA, photoB],
        );
        expect(cChanged.shouldRepaint(c1), isTrue);

        col.font = WatermarkFont.typewriter;
        final CollagePainter cFontChanged = CollagePainter(
          settings: col,
          photos: <ui.Image>[photoA, photoB],
        );
        expect(cFontChanged.shouldRepaint(cChanged), isTrue);
      } finally {
        photoA.dispose();
        photoB.dispose();
      }
    });

    test('split-bar watermark resolves left/right slots and renders cleanly', () async {
      final Uint8List jpg = _buildJpegWithExif(
        width: 300,
        height: 200,
        make: 'NIKON CORPORATION',
        model: 'NIKON Z 5_2',
        lensModel: 'NIKKOR Z 35mm f/1.8 S',
      );
      final ui.Image photo = await _decodeUiImage(jpg);
      try {
        final PhotoExif exif = extractPhotoExif(jpg);
        final WatermarkSettings wm = WatermarkSettings(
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
          settings: wm,
          exif: exif,
        );
        expect(split.leftPrimary, 'Nikon ℤ 5 II');
        expect(split.leftSecondary, '2026.11.30 15:37');
        expect(split.rightPrimary, contains('35mm'));
        expect(split.rightSecondary, 'NIKKOR Z 35mm f/1.8 S');

        // Render split bar across each bundled font.
        for (final WatermarkFont font in WatermarkFont.values) {
          wm.font = font;
          final int lineCount = resolveWatermarkEffectiveLineCount(
            settings: wm,
            exif: exif,
          );
          expect(lineCount, 2);
          final WatermarkPlan plan = WatermarkPlan.compute(
            outputWidth: 720,
            photoAspect: photo.width / photo.height,
            settings: wm,
            lineCount: lineCount,
          );
          final ui.Image rendered = await renderWatermark(
            plan: plan,
            settings: wm,
            exif: exif,
            photo: photo,
          );
          try {
            expect(rendered.width, 720);
            expect(rendered.height, plan.canvasHeight.round());
          } finally {
            rendered.dispose();
          }
        }
      } finally {
        photo.dispose();
      }
    });

    test('setWatermarkLayout(splitBar) and font selection persist cleanly', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_split_');
      try {
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: true,
          dataDirectory: '${tmp.path}/data',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.initialize();
        expect(ctrl.currentStyle.watermark.layout, WatermarkLayout.centered);

        ctrl.setWatermarkLayout(WatermarkLayout.splitBar);
        expect(ctrl.currentStyle.watermark.layout, WatermarkLayout.splitBar);

        ctrl.setWatermarkFont(WatermarkFont.serif);
        await ctrl.persistNow();
        ctrl.dispose();

        final GearLabController restored = GearLabController(fake);
        await restored.initialize();
        expect(restored.currentStyle.watermark.layout, WatermarkLayout.splitBar);
        expect(restored.currentStyle.watermark.font, WatermarkFont.serif);
        restored.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('selectPhoto preserves active ComposeMode when syncAll is false', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_mode_');
      try {
        final File p1 = File('${tmp.path}/a.jpg')
          ..writeAsBytesSync(_buildJpegWithExif(width: 120, height: 80));
        final File p2 = File('${tmp.path}/b.jpg')
          ..writeAsBytesSync(_buildJpegWithExif(width: 120, height: 80));
        final FakeAppPlatform fake = FakeAppPlatform(
          isWindows: false,
          dataDirectory: '${tmp.path}/data',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.initialize();
        ctrl.setSyncAll(false);
        await ctrl.addPaths(<String>[p1.path, p2.path]);

        // Simulate stale per-photo mode divergence on photo 1.
        ctrl.photos[0].style.mode = ComposeMode.camera;
        ctrl.photos[1].style.mode = ComposeMode.watermark;

        ctrl.setComposeMode(ComposeMode.camera);
        ctrl.selectPhoto(1);
        expect(ctrl.currentStyle.mode, ComposeMode.camera);

        ctrl.setComposeMode(ComposeMode.watermark);
        ctrl.photos[0].style.mode = ComposeMode.collage;
        ctrl.selectPhoto(0);
        expect(ctrl.currentStyle.mode, ComposeMode.watermark);

        ctrl.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('vintage bundled fonts resolve cleanly and custom fonts import, persist, and remove', () async {
      expect(
        resolveWatermarkFontFamily(WatermarkFont.typewriter),
        kFontFamilyTypewriter,
      );
      expect(
        resolveWatermarkFontFamily(WatermarkFont.editorial),
        kFontFamilyEditorial,
      );
      expect(
        resolveWatermarkFontFamily(WatermarkFont.script),
        kFontFamilyScript,
      );
      expect(
        resolveWatermarkFontFamily(WatermarkFont.retroMono),
        kFontFamilyRetroMono,
      );
      expect(
        resolveWatermarkFontFamily(
          WatermarkFont.system,
          customFontFamily: 'GearLabCustom_42',
        ),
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

      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_font_');
      try {
        final File sampleFont = File('assets/fonts/CourierPrime-Regular.ttf');
        expect(sampleFont.existsSync(), isTrue);
        final File pickedFont = File('${tmp.path}/MyRetro.ttf')
          ..writeAsBytesSync(sampleFont.readAsBytesSync());

        final FakeAppPlatform fake = FakeAppPlatform(
          dataDirectory: '${tmp.path}/data',
          exportDirectory: '${tmp.path}/exports',
        )..pickFontPathResult = pickedFont.path;

        final GearLabController ctrl = GearLabController(fake);
        await ctrl.initialize();
        final bool ok = await ctrl.importCustomFont();
        expect(ok, isTrue);
        expect(ctrl.customFonts.value.length, 1);
        final CustomFontEntry entry = ctrl.customFonts.value.first;
        expect(entry.name, 'MyRetro');
        expect(File(entry.path).existsSync(), isTrue);
        expect(ctrl.currentStyle.watermark.customFontFamily, entry.family);
        ctrl.setCameraFont(WatermarkFont.editorial);
        ctrl.setCameraCustomFont(entry.family);
        ctrl.setCollageFont(WatermarkFont.typewriter);
        ctrl.setCollageCustomFont(entry.family);
        await ctrl.persistNow();
        ctrl.dispose();

        // Reload controller from disk and verify custom font persists across all 3 modes.
        final GearLabController reloaded = GearLabController(fake);
        await reloaded.initialize();
        expect(reloaded.customFonts.value.length, 1);
        expect(reloaded.customFonts.value.first.family, entry.family);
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
        reloaded.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'FontPickerField uses anchored live-preview popover on desktop and bottom sheet on mobile',
      (WidgetTester tester) async {
        final Directory tmp = Directory.systemTemp.createTempSync(
          'gearlab_font_ui_',
        );
        addTearDown(() {
          if (tmp.existsSync()) tmp.deleteSync(recursive: true);
        });
        final FakeAppPlatform fake = FakeAppPlatform(
          dataDirectory: '${tmp.path}/data',
          exportDirectory: '${tmp.path}/exports',
        );
        final GearLabController ctrl = GearLabController(fake);
        addTearDown(ctrl.dispose);

        // 1. Desktop (1280x800): anchored popover (no Dialog) with live hover & Esc revert.
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _wrapApp(
            Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: 280,
                  child: AnimatedBuilder(
                    animation: ctrl,
                    builder: (BuildContext context, Widget? _) {
                      return FontPickerField(
                        controller: ctrl,
                        selectedFont: ctrl.currentStyle.cameraFont,
                        selectedCustomFontFamily:
                            ctrl.currentStyle.cameraCustomFontFamily,
                        onSelectFont: ctrl.setCameraFont,
                        onSelectCustomFont: ctrl.setCameraCustomFont,
                        applyMode: ComposeMode.camera,
                      );
                    },
                  ),
                ),
              ),
            ),
            touch: false,
          ),
        );
        await tester.pumpAndSettle();

        // Tap single-row trigger -> opens anchored popover (no centered Dialog).
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsNothing);
        expect(find.text('基础字体'), findsOneWidget);
        expect(find.text('复古精选'), findsOneWidget);
        expect(find.text('悬停或按 ↑↓ 键实时预览'), findsOneWidget);

        // Hover over "复古画册" -> immediately previews on canvas without committing.
        final TestGesture mouse = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.text('复古画册')));
        await tester.pump();
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.editorial);

        // Press Escape -> closes popover and reverts back to WatermarkFont.system.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('基础字体'), findsNothing);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.system);

        // Move pointer off the popover area before testing pure keyboard navigation.
        await mouse.moveTo(Offset.zero);
        await tester.pump();

        // Re-open, navigate with ArrowDown + Enter to commit WatermarkFont.sans.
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

        // 2. Mobile compact (390x844): Modal Bottom Sheet with 48dp touch rows.
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(
          _wrapApp(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340,
                  child: AnimatedBuilder(
                    animation: ctrl,
                    builder: (BuildContext context, Widget? _) {
                      return FontPickerField(
                        controller: ctrl,
                        selectedFont: ctrl.currentStyle.cameraFont,
                        selectedCustomFontFamily:
                            ctrl.currentStyle.cameraCustomFontFamily,
                        onSelectFont: ctrl.setCameraFont,
                        onSelectCustomFont: ctrl.setCameraCustomFont,
                        applyMode: ComposeMode.camera,
                      );
                    },
                  ),
                ),
              ),
            ),
            touch: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(find.text('选择字体'), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);

        // TalkBack / SemanticsAction.tap must be exposed on both trigger & font rows.
        final SemanticsHandle sem = tester.ensureSemantics();
        try {
          expect(
            tester.getSemantics(find.bySemanticsLabel('精选字体: 无衬线')),
            matchesSemantics(isButton: true, hasTapAction: true),
          );
          expect(
            tester.getSemantics(find.bySemanticsLabel('打字机')),
            matchesSemantics(
              isButton: true,
              hasSelectedState: true,
              hasTapAction: true,
            ),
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
        tester.view.physicalSize = const Size(1024, 768);
        await tester.pumpWidget(
          _wrapApp(
            Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: 320,
                  child: FontPickerField(
                    controller: ctrl,
                    selectedFont: ctrl.currentStyle.cameraFont,
                    selectedCustomFontFamily:
                        ctrl.currentStyle.cameraCustomFontFamily,
                    onSelectFont: ctrl.setCameraFont,
                    onSelectCustomFont: ctrl.setCameraCustomFont,
                    applyMode: ComposeMode.camera,
                  ),
                ),
              ),
            ),
            touch: true,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(find.text('选择字体'), findsOneWidget);
        expect(find.text('悬停或按 ↑↓ 键实时预览'), findsNothing);
        await tester.tap(find.byTooltip(MaterialLocalizations.of(
          tester.element(find.text('选择字体')),
        ).closeButtonLabel));
        await tester.pumpAndSettle();

        // 4. Unmounting desktop popover mid-preview cleanly restores font without throwing.
        await tester.pumpWidget(
          _wrapApp(
            Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: 280,
                  child: FontPickerField(
                    controller: ctrl,
                    selectedFont: ctrl.currentStyle.cameraFont,
                    selectedCustomFontFamily:
                        ctrl.currentStyle.cameraCustomFontFamily,
                    onSelectFont: ctrl.setCameraFont,
                    onSelectCustomFont: ctrl.setCameraCustomFont,
                    applyMode: ComposeMode.camera,
                  ),
                ),
              ),
            ),
            touch: false,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.editorial);
        // Unmount the entire tree while popover is open & previewing.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(ctrl.currentStyle.cameraFont, WatermarkFont.typewriter);
      },
    );

    test('importFontFile rejects invalid non-TTF/OTF file headers', () async {
      final Directory tmp = await Directory.systemTemp.createTemp(
        'gearlab_bad_font_',
      );
      addTearDown(() async {
        if (await tmp.exists()) await tmp.delete(recursive: true);
      });
      final File bogus = File('${tmp.path}/not_a_font.ttf');
      await bogus.writeAsString('definitely not a valid sfnt font header');
      final WorkspaceStore store = WorkspaceStore(
        FakeAppPlatform(dataDirectory: tmp.path, exportDirectory: tmp.path),
      );
      expect(await store.importFontFile(bogus.path), isNull);
    });
  });
}
