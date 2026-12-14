import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/poster_renderer.dart';

import 'support/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PosterPlan layout math', () {
    test('landscape supports 50/50, compact, 1:1 square, and 4:5 portrait layouts without cropping', () {
      final PosterPlan split50 = PosterPlan.forWidth(1000, 1.5);
      expect(split50.isSideBySide, isFalse);
      expect(split50.cameraRect.top, 0);
      expect(split50.photoRect.top, greaterThan(0));
      expect(split50.cameraRect.width, split50.photoRect.width);
      expect(split50.cameraRect.height, split50.photoRect.height);

      final PosterPlan compact = PosterPlan.forWidth(
        1000,
        1.5,
        landscapeLayout: LandscapePosterLayout.stackCompact,
      );
      expect(compact.isSideBySide, isFalse);
      expect(compact.photoRect.width / compact.photoRect.height, closeTo(1.5, 0.003));
      expect(compact.cameraRect.height / compact.height, closeTo(0.38, 0.01));

      for (final double ratio in const <double>[1.5, 16.0 / 9.0]) {
        final PosterPlan square = PosterPlan.forWidth(
          1000,
          ratio,
          landscapeLayout: LandscapePosterLayout.stackSquare,
        );
        expect(square.isSideBySide, isFalse);
        expect(square.width / square.height, closeTo(1.0, 0.005));
        expect(square.photoRect.width / square.photoRect.height, closeTo(ratio, 0.003));
      }

      final PosterPlan square11 = PosterPlan.forWidth(
        1000,
        1.0,
        landscapeLayout: LandscapePosterLayout.stackSquare,
      );
      expect(square11.cameraRect.height, greaterThanOrEqualTo(280));
      expect(square11.photoRect.width / square11.photoRect.height, closeTo(1.0, 0.003));

      for (final double ratio in const <double>[4.0 / 3.0, 1.5, 16.0 / 9.0]) {
        final PosterPlan portrait45 = PosterPlan.forWidth(
          1080,
          ratio,
          landscapeLayout: LandscapePosterLayout.stackPortrait45,
        );
        expect(portrait45.isSideBySide, isFalse);
        expect(portrait45.width / portrait45.height, closeTo(4.0 / 5.0, 0.005));
        expect(
          portrait45.photoRect.width / portrait45.photoRect.height,
          closeTo(ratio, 0.003),
        );
      }
    });

    test('portrait supports 50/50 (with swapping), compact, 1:1 square, and 16:9 wide layouts without cropping', () {
      final PosterPlan photoLeft = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitOrder: PortraitSplitOrder.photoLeft,
      );
      expect(photoLeft.isSideBySide, isTrue);
      expect(photoLeft.photoRect.left, 0);
      expect(photoLeft.cameraRect.left, photoLeft.photoRect.right);
      expect(photoLeft.photoRect.width, 500);
      expect(photoLeft.cameraRect.width, 500);

      final PosterPlan cameraLeft = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitOrder: PortraitSplitOrder.cameraLeft,
      );
      expect(cameraLeft.cameraRect.left, 0);
      expect(cameraLeft.photoRect.left, cameraLeft.cameraRect.right);

      final PosterPlan compact = PosterPlan.forWidth(
        1000,
        3.0 / 4.0,
        portraitLayout: PortraitPosterLayout.sideCompact,
      );
      expect(compact.photoRect.width, 620);
      expect(compact.cameraRect.width, 380);
      expect(compact.photoRect.width / compact.photoRect.height, closeTo(0.75, 0.002));

      final PosterPlan square23 = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitLayout: PortraitPosterLayout.sideSquare,
      );
      expect(square23.width / square23.height, closeTo(1.0, 0.005));
      expect(square23.photoRect.width / square23.photoRect.height, closeTo(2.0 / 3.0, 0.002));

      final PosterPlan square45 = PosterPlan.forWidth(
        1000,
        4.0 / 5.0,
        portraitLayout: PortraitPosterLayout.sideSquare,
      );
      expect(square45.cameraRect.width, greaterThanOrEqualTo(320));
      expect(square45.photoRect.width / square45.photoRect.height, closeTo(0.8, 0.002));

      for (final double ratio in const <double>[2.0 / 3.0, 3.0 / 4.0, 4.0 / 5.0]) {
        final PosterPlan wide = PosterPlan.forWidth(
          1600,
          ratio,
          portraitLayout: PortraitPosterLayout.sideWide169,
        );
        expect(wide.width / wide.height, closeTo(16.0 / 9.0, 0.01));
        expect(wide.photoRect.width / wide.photoRect.height, closeTo(ratio, 0.003));
      }
    });

    test('clamps extreme/invalid aspect ratios safely across all landscape and portrait layouts', () {
      for (final double raw in const <double>[0.99, 1.0, 1.5, 2.39, 5.0, double.infinity]) {
        for (final LandscapePosterLayout layout in LandscapePosterLayout.values) {
          final PosterPlan plan = PosterPlan.forWidth(1000, raw, landscapeLayout: layout);
          expect(plan.isSideBySide, isFalse, reason: '$raw/$layout');
          expect(plan.width.isFinite && plan.width > 0, isTrue);
          expect(plan.height.isFinite && plan.height > 0, isTrue);
          expect(plan.photoRect.width > 0 && plan.photoRect.height > 0, isTrue);
          expect(plan.cameraRect.width > 0 && plan.cameraRect.height > 0, isTrue);
        }
      }
      for (final double raw in const <double>[0.0, -1.0, double.nan, 0.2, 0.989]) {
        for (final PortraitPosterLayout layout in PortraitPosterLayout.values) {
          final PosterPlan plan = PosterPlan.forWidth(1000, raw, portraitLayout: layout);
          expect(plan.width.isFinite && plan.width > 0, isTrue, reason: '$raw/$layout');
          expect(plan.height.isFinite && plan.height > 0, isTrue, reason: '$raw/$layout');
          expect(plan.photoRect.width > 0 && plan.photoRect.height > 0, isTrue);
          expect(plan.cameraRect.width > 0 && plan.cameraRect.height > 0, isTrue);
        }
      }
    });

    test('supports cameraOnly across all 5 SoloCameraAspect ratios', () {
      for (final SoloCameraAspect aspect in SoloCameraAspect.values) {
        final PosterPlan plan = PosterPlan.forWidth(
          1000,
          1.5,
          cameraOnly: true,
          soloCameraAspect: aspect,
        );
        expect(plan.isCameraOnly, isTrue);
        expect(plan.isSideBySide, isFalse);
        expect(plan.photoRect, Rect.zero);
        expect(plan.cameraRect, Rect.fromLTWH(0, 0, plan.width, plan.height));
        expect(plan.aspect, closeTo(aspect.ratio, 0.005));
      }
    });

    test('StyleSettings.resolvedSubtitle defaults to EXIF params and respects overrides', () {
      const PhotoExif exif = PhotoExif(
        focalLength: 28,
        focalLength35mm: 28,
        fNumber: 2.8,
        exposureTimeSeconds: 1 / 500,
        iso: 100,
      );
      final StyleSettings defaults = StyleSettings();
      expect(defaults.showSubtitle, isTrue);
      expect(defaults.resolvedSubtitle(exif), '28mm  f/2.8  1/500s  ISO 100');
      expect(defaults.resolvedSubtitle(null), '');

      final PhotoExif customParams = exif.copyWith(
        customParams: '35mm · f/1.4 · 1/1000s · ISO 200',
      );
      expect(defaults.resolvedSubtitle(customParams), '35mm · f/1.4 · 1/1000s · ISO 200');
      expect(StyleSettings(subtitle: 'Shanghai · 2026').resolvedSubtitle(exif), 'SHANGHAI · 2026');
    });
  });

  group('renderPoster off-screen rendering', () {
    test('renders blur/image backdrops, portrait orientations, subtitle-only, 3:1 panorama, and film body', () async {
      final ui.Image photo = await makeSolidImage(200, 300, const Color(0xFF2B6CB0));
      final ui.Image bgImg = await makeSolidImage(300, 200, const Color(0xFF9B2C2C));
      final ui.Image pano = await makeSolidImage(600, 200, const Color(0xFF1F4E78));
      try {
        final CameraTemplate template = CameraCatalog.find('sony-a7c2');
        final PosterPlan plan = PosterPlan.forWidth(
          400,
          2.0 / 3.0,
          portraitOrder: PortraitSplitOrder.photoLeft,
        );

        final ui.Image blurOut = await renderPoster(
          plan: plan,
          style: StyleSettings(cameraBgStyle: CameraBgStyle.blur, cameraBgBlur: 0.65),
          template: template,
          camera: null,
          photo: photo,
        );
        expect(blurOut.width, 400);
        blurOut.dispose();

        final ui.Image imgOut = await renderPoster(
          plan: plan,
          style: StyleSettings(cameraBgStyle: CameraBgStyle.image, cameraBgImagePath: 'custom.jpg'),
          template: template,
          camera: null,
          photo: photo,
          bgImage: bgImg,
        );
        expect(imgOut.width, 400);
        imgOut.dispose();

        for (final PortraitCameraOrientation orientation in PortraitCameraOrientation.values) {
          final ui.Image rotOut = await renderPoster(
            plan: plan,
            style: StyleSettings(portraitCameraOrientation: orientation),
            template: template,
            camera: bgImg,
            photo: photo,
          );
          expect(rotOut.width, 400);
          rotOut.dispose();
        }

        // Subtitle-only (showTitle: false) still paints EXIF pixels.
        const PhotoExif exif = PhotoExif(
          focalLength35mm: 35,
          fNumber: 2.0,
          exposureTimeSeconds: 1 / 250,
          iso: 100,
        );
        final ui.Image subtitleOnly = await renderPoster(
          plan: plan,
          style: StyleSettings(showTitle: false, showSubtitle: true),
          template: template,
          camera: null,
          photo: photo,
          exif: exif,
        );
        final ui.Image neitherText = await renderPoster(
          plan: plan,
          style: StyleSettings(showTitle: false, showSubtitle: false),
          template: template,
          camera: null,
          photo: photo,
          exif: exif,
        );
        expect(
          (await subtitleOnly.toByteData())!.buffer.asUint8List(),
          isNot(equals((await neitherText.toByteData())!.buffer.asUint8List())),
        );
        subtitleOnly.dispose();
        neitherText.dispose();

        // Panoramic 3:1 landscape under stackCompact at max title scale.
        final ui.Image panoOut = await renderPoster(
          plan: PosterPlan.forWidth(600, 3.0, landscapeLayout: LandscapePosterLayout.stackCompact),
          style: StyleSettings(title: 'Ricoh GR IV', titleScale: StyleSettings.kMaxTitleScale),
          template: template,
          camera: null,
          photo: pano,
          exif: exif,
        );
        expect(panoOut.width, 600);
        panoOut.dispose();

        // Film body (no screen cutout) in standard split mode.
        final CameraTemplate filmTpl = CameraCatalog.find('canon-ae1-film');
        final ui.Image filmPoster = await renderPoster(
          plan: PosterPlan.forWidth(640, 1.5),
          style: StyleSettings(cameraId: filmTpl.id, subtitle: 'Kodak Portra 400'),
          template: filmTpl,
          camera: null,
          photo: pano,
        );
        expect(filmPoster.width, 640);
        expect(filmPoster.height, greaterThan(0));
        filmPoster.dispose();
      } finally {
        photo.dispose();
        bgImg.dispose();
        pano.dispose();
      }
    });

    test('paints camera EXIF lens/date/location, respects field order, bold/italic, and solo camera mode', () async {
      final Uint8List jpg = buildJpegWithExif(
        lensModel: 'NIKKOR Z 24-200mm f/4-6.3 VR',
        dateTimeOriginal: '2026:06:04 14:59:00',
      );
      final PhotoExif exif = extractPhotoExif(jpg);
      final ui.Image photo = await decodeUiImage(jpg);
      try {
        final CameraTemplate template = CameraCatalog.find('ricoh-gr4');
        final PosterPlan plan = PosterPlan.forWidth(480, 4 / 3);

        Future<Uint8List> renderRgba(StyleSettings style) async {
          final ui.Image out = await renderPoster(
            plan: plan,
            style: style,
            template: template,
            camera: null,
            photo: photo,
            exif: exif,
          );
          final ByteData? data = await out.toByteData(format: ui.ImageByteFormat.rawRgba);
          out.dispose();
          return data!.buffer.asUint8List();
        }

        final StyleSettings base = StyleSettings(cameraId: 'ricoh-gr4', title: 'Ricoh GR IV');
        final StyleSettings rich = base.clone()
          ..showCameraLens = true
          ..showCameraDate = true
          ..showCameraLocation = true
          ..cameraLocation = 'Western Sichuan';
        final StyleSettings reordered = rich.clone()
          ..cameraFieldOrder = <CameraTextField>[
            CameraTextField.location,
            CameraTextField.date,
            CameraTextField.title,
            CameraTextField.lens,
            CameraTextField.params,
          ];
        final StyleSettings lightItalic = base.clone()
          ..cameraBold = false
          ..cameraItalic = true;

        final Uint8List baseBytes = await renderRgba(base);
        final Uint8List richBytes = await renderRgba(rich);
        final Uint8List reorderedBytes = await renderRgba(reordered);
        final Uint8List italicBytes = await renderRgba(lightItalic);

        expect(richBytes, isNot(equals(baseBytes)));
        expect(reorderedBytes, isNot(equals(richBytes)));
        expect(italicBytes, isNot(equals(baseBytes)));

        // Solo Camera mode across orientations, backdrops, and film bodies.
        final PosterPlan soloPlan = PosterPlan.forWidth(
          480,
          0.75,
          cameraOnly: true,
          soloCameraAspect: SoloCameraAspect.r3x4,
        );
        expect(soloPlan.height, 640);
        for (final PortraitCameraOrientation ori in PortraitCameraOrientation.values) {
          final ui.Image out = await renderPoster(
            plan: soloPlan,
            style: StyleSettings(
              cameraId: 'ricoh-gr4',
              cameraOnly: true,
              soloCameraAspect: SoloCameraAspect.r3x4,
              soloCameraOrientation: ori,
              cameraBgStyle: ori == PortraitCameraOrientation.cw90
                  ? CameraBgStyle.blur
                  : CameraBgStyle.solid,
            ),
            template: template,
            camera: null,
            photo: photo,
            exif: exif,
          );
          expect(out.width, 480);
          expect(out.height, 640);
          out.dispose();
        }

        final CameraTemplate filmBody = CameraCatalog.find('leica-m6-film');
        expect(filmBody.hasScreen, isFalse);
        for (final CameraBgStyle bg in <CameraBgStyle>[CameraBgStyle.solid, CameraBgStyle.blur]) {
          final ui.Image filmOut = await renderPoster(
            plan: soloPlan,
            style: StyleSettings(
              cameraId: filmBody.id,
              cameraOnly: true,
              soloCameraAspect: SoloCameraAspect.r3x4,
              cameraBgStyle: bg,
            ),
            template: filmBody,
            camera: null,
            photo: photo,
            exif: exif,
          );
          expect(filmOut.width, 480);
          expect(filmOut.height, 640);
          filmOut.dispose();
        }

        // Tall gimbal body (DJI Osmo Pocket 3) renders upright in both split and solo modes.
        final CameraTemplate pocket = CameraCatalog.find('dji-osmo-pocket-3');
        expect(pocket.isTallBody, isTrue);
        expect(pocket.hasScreen, isTrue);
        final ui.Image pocketSplit = await renderPoster(
          plan: PosterPlan.forWidth(
            480,
            0.75,
            portraitLayout: PortraitPosterLayout.sideBalanced,
          ),
          style: StyleSettings(
            cameraId: pocket.id,
            portraitLayout: PortraitPosterLayout.sideBalanced,
          ),
          template: pocket,
          camera: null,
          photo: photo,
          exif: exif,
        );
        expect(pocketSplit.width, 480);
        pocketSplit.dispose();
        final ui.Image pocketSolo = await renderPoster(
          plan: soloPlan,
          style: StyleSettings(
            cameraId: pocket.id,
            cameraOnly: true,
            soloCameraAspect: SoloCameraAspect.r3x4,
          ),
          template: pocket,
          camera: null,
          photo: photo,
          exif: exif,
        );
        expect(pocketSolo.width, 480);
        expect(pocketSolo.height, 640);
        pocketSolo.dispose();
      } finally {
        photo.dispose();
      }
    });
  });
}
