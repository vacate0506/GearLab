import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/canvas_utils.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/poster_renderer.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';

Future<ui.Image> _makeSolidImage(int w, int h, Color color) {
  return recordCanvasImage(w, h, (Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = color,
    );
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Camera catalog updates', () {
    test('lumix-s5ii displays as S5M2', () {
      final CameraTemplate s5m2 = CameraCatalog.find('lumix-s5ii');
      expect(s5m2.model, 'S5M2');
      expect(s5m2.displayName, 'Lumix S5M2');
    });

    test('sony-a7c2 black & silver screens extend +5% leftward', () {
      final CameraTemplate black = CameraCatalog.find('sony-a7c2');
      final CameraTemplate silver = CameraCatalog.find('sony-a7c2-s');
      expect(black.screen.left, closeTo(0.1295, 0.0005));
      expect(black.screen.width, closeTo(0.5017, 0.0005));
      expect(silver.screen.left, closeTo(0.1304, 0.0005));
      expect(silver.screen.width, closeTo(0.5025, 0.0005));
    });
  });

  group('PosterPlan portrait side-by-side layout', () {
    test('landscape uses top-camera / bottom-photo stacked split', () {
      final PosterPlan plan = PosterPlan.forWidth(1000, 1.5);
      expect(plan.isSideBySide, isFalse);
      expect(plan.cameraRect.top, 0);
      expect(plan.photoRect.top, greaterThan(0));
      expect(plan.cameraRect.width, plan.photoRect.width);
      expect(plan.cameraRect.height, plan.photoRect.height);
    });

    test('landscape supports 50/50, compact, 1:1 square, and 4:5 portrait layouts without cropping', () {
      // 1. Compact 38:62 stacked split
      final PosterPlan compact = PosterPlan.forWidth(
        1000,
        1.5,
        landscapeLayout: LandscapePosterLayout.stackCompact,
      );
      expect(compact.isSideBySide, isFalse);
      expect(compact.photoRect.width / compact.photoRect.height, closeTo(1.5, 0.003));
      expect(compact.cameraRect.height / compact.height, closeTo(0.38, 0.01));

      // 2. 1:1 square layout for 3:2 & 16:9 landscape -> exact 1:1 canvas, uncropped photo
      for (final double ratio in const <double>[1.5, 16.0 / 9.0]) {
        final PosterPlan square = PosterPlan.forWidth(
          1000,
          ratio,
          landscapeLayout: LandscapePosterLayout.stackSquare,
        );
        expect(square.isSideBySide, isFalse);
        expect(square.width / square.height, closeTo(1.0, 0.005));
        expect(
          square.photoRect.width / square.photoRect.height,
          closeTo(ratio, 0.003),
        );
      }

      // 3. 1:1 square layout on near-square 1:1 photo keeps >= 28% camera band height
      final PosterPlan square11 = PosterPlan.forWidth(
        1000,
        1.0,
        landscapeLayout: LandscapePosterLayout.stackSquare,
      );
      expect(square11.cameraRect.height, greaterThanOrEqualTo(280));
      expect(
        square11.photoRect.width / square11.photoRect.height,
        closeTo(1.0, 0.003),
      );

      // 4. 4:5 portrait layout across 4:3, 3:2, and 16:9 landscape -> exact 4:5, uncropped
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

    test('StyleSettings.resolvedSubtitle defaults to EXIF shooting params and respects overrides', () {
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

      final PhotoExif withCustomParams = exif.copyWith(
        customParams: '35mm · f/1.4 · 1/1000s · ISO 200',
      );
      expect(
        defaults.resolvedSubtitle(withCustomParams),
        '35mm · f/1.4 · 1/1000s · ISO 200',
      );

      final StyleSettings custom = StyleSettings(subtitle: 'Shanghai · 2026');
      expect(custom.resolvedSubtitle(exif), 'SHANGHAI · 2026');
    });

    test('PosterPlan.forWidth clamps extreme landscape aspect ratios safely across all landscape layouts', () {
      for (final double raw in const <double>[0.99, 1.0, 1.5, 2.39, 5.0, double.infinity]) {
        for (final LandscapePosterLayout layout in LandscapePosterLayout.values) {
          final PosterPlan plan = PosterPlan.forWidth(
            1000,
            raw,
            landscapeLayout: layout,
          );
          expect(plan.isSideBySide, isFalse, reason: '$raw/$layout');
          expect(plan.width.isFinite && plan.width > 0, isTrue, reason: '$raw/$layout');
          expect(plan.height.isFinite && plan.height > 0, isTrue, reason: '$raw/$layout');
          expect(plan.photoRect.width > 0 && plan.photoRect.height > 0, isTrue);
          expect(plan.cameraRect.width > 0 && plan.cameraRect.height > 0, isTrue);
        }
      }
    });

    test('portrait defaults to photo-left / camera-right and supports swapping', () {
      final PosterPlan photoLeft = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitOrder: PortraitSplitOrder.photoLeft,
      );
      expect(photoLeft.isSideBySide, isTrue);
      expect(photoLeft.photoRect.left, 0);
      expect(photoLeft.cameraRect.left, photoLeft.photoRect.right);

      final PosterPlan cameraLeft = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitOrder: PortraitSplitOrder.cameraLeft,
      );
      expect(cameraLeft.isSideBySide, isTrue);
      expect(cameraLeft.cameraRect.left, 0);
      expect(cameraLeft.photoRect.left, cameraLeft.cameraRect.right);
      // Default balanced split allocates 50% width to photo and 50% to camera.
      expect(photoLeft.photoRect.width, 500);
      expect(photoLeft.cameraRect.width, 500);
    });

    test('portrait supports 50/50, compact, 1:1 square, and 16:9 wide layouts without cropping', () {
      // 1. Compact 62:38 split
      final PosterPlan compact = PosterPlan.forWidth(
        1000,
        3.0 / 4.0,
        portraitLayout: PortraitPosterLayout.sideCompact,
      );
      expect(compact.isSideBySide, isTrue);
      expect(compact.photoRect.width, 620);
      expect(compact.cameraRect.width, 380);
      expect(compact.photoRect.width / compact.photoRect.height, closeTo(0.75, 0.002));

      // 2. 1:1 square layout for 2:3 portrait -> exact 1:1 canvas, uncropped photo
      final PosterPlan square23 = PosterPlan.forWidth(
        1000,
        2.0 / 3.0,
        portraitLayout: PortraitPosterLayout.sideSquare,
      );
      expect(square23.isSideBySide, isTrue);
      expect(square23.width / square23.height, closeTo(1.0, 0.005));
      expect(
        square23.photoRect.width / square23.photoRect.height,
        closeTo(2.0 / 3.0, 0.002),
      );

      // 3. 1:1 square layout on near-square 4:5 clamps camera share >= 32%
      final PosterPlan square45 = PosterPlan.forWidth(
        1000,
        4.0 / 5.0,
        portraitLayout: PortraitPosterLayout.sideSquare,
      );
      expect(square45.cameraRect.width, greaterThanOrEqualTo(320));
      expect(
        square45.photoRect.width / square45.photoRect.height,
        closeTo(0.8, 0.002),
      );

      // 4. 16:9 widescreen layout across 2:3 and 3:4 portraits -> exact 16:9, uncropped
      for (final double ratio in const <double>[2.0 / 3.0, 3.0 / 4.0, 4.0 / 5.0]) {
        final PosterPlan wide = PosterPlan.forWidth(
          1600,
          ratio,
          portraitLayout: PortraitPosterLayout.sideWide169,
        );
        expect(wide.isSideBySide, isTrue);
        expect(wide.width / wide.height, closeTo(16.0 / 9.0, 0.01));
        expect(
          wide.photoRect.width / wide.photoRect.height,
          closeTo(ratio, 0.003),
        );
      }
    });

    test('PosterPlan.forWidth clamps extreme and invalid aspect ratios safely across all portrait layouts', () {
      for (final double raw in const <double>[0.0, -1.0, double.nan, 0.2, 0.989]) {
        for (final PortraitPosterLayout layout in PortraitPosterLayout.values) {
          final PosterPlan plan = PosterPlan.forWidth(
            1000,
            raw,
            portraitLayout: layout,
          );
          expect(plan.width.isFinite && plan.width > 0, isTrue, reason: '$raw/$layout');
          expect(plan.height.isFinite && plan.height > 0, isTrue, reason: '$raw/$layout');
          expect(plan.photoRect.width > 0 && plan.photoRect.height > 0, isTrue);
          expect(plan.cameraRect.width > 0 && plan.cameraRect.height > 0, isTrue);
        }
      }
    });
  });

  group('Camera backdrop blur, image, and persistence', () {
    test('WorkspaceStore round-trips cameraBgStyle, blur, imagePath, and portraitOrder', () {
      final StyleSettings original = StyleSettings(
        mode: ComposeMode.camera,
        showSubtitle: false,
        titleScale: 1.35,
        subtitleScale: 1.50,
        cameraBgStyle: CameraBgStyle.blur,
        cameraBgBlur: 0.45,
        cameraBgImagePath: '/tmp/studio_bg.jpg',
        landscapeLayout: LandscapePosterLayout.stackPortrait45,
        portraitLayout: PortraitPosterLayout.sideWide169,
        portraitOrder: PortraitSplitOrder.cameraLeft,
      );
      final Map<String, dynamic> json = WorkspaceStore.styleToJson(original);
      final StyleSettings restored = WorkspaceStore.styleFromJson(json);

      expect(restored.showSubtitle, isFalse);
      expect(restored.titleScale, closeTo(1.35, 0.001));
      expect(restored.subtitleScale, closeTo(1.50, 0.001));
      expect(restored.cameraBgStyle, CameraBgStyle.blur);
      expect(restored.cameraBgBlur, closeTo(0.45, 0.001));
      expect(restored.cameraBgImagePath, '/tmp/studio_bg.jpg');
      expect(restored.landscapeLayout, LandscapePosterLayout.stackPortrait45);
      expect(restored.portraitLayout, PortraitPosterLayout.sideWide169);
      expect(restored.portraitOrder, PortraitSplitOrder.cameraLeft);

      final StyleSettings clamped = StyleSettings(
        titleScale: 9.9,
        subtitleScale: -2.0,
      )..clamp();
      expect(clamped.titleScale, closeTo(1.60, 0.001));
      expect(clamped.subtitleScale, closeTo(0.60, 0.001));
      expect(
        restored.portraitCameraOrientation,
        PortraitCameraOrientation.cw90,
      );

      original.portraitCameraOrientation = PortraitCameraOrientation.ccw90;
      final StyleSettings restoredCcw = WorkspaceStore.styleFromJson(
        WorkspaceStore.styleToJson(original),
      );
      expect(
        restoredCcw.portraitCameraOrientation,
        PortraitCameraOrientation.ccw90,
      );
    });

    test('renderPoster renders frosted blur and custom image backdrops cleanly', () async {
      final ui.Image photo = await _makeSolidImage(
        200,
        300,
        const Color(0xFF2B6CB0),
      );
      final ui.Image bgImg = await _makeSolidImage(
        300,
        200,
        const Color(0xFF9B2C2C),
      );
      try {
        final CameraTemplate template = CameraCatalog.find('sony-a7c2');
        final PosterPlan plan = PosterPlan.forWidth(
          400,
          2.0 / 3.0,
          portraitOrder: PortraitSplitOrder.photoLeft,
        );

        final ui.Image blurOut = await renderPoster(
          plan: plan,
          style: StyleSettings(
            cameraBgStyle: CameraBgStyle.blur,
            cameraBgBlur: 0.65,
          ),
          template: template,
          camera: null,
          photo: photo,
        );
        expect(blurOut.width, 400);
        blurOut.dispose();

        final ui.Image imgOut = await renderPoster(
          plan: plan,
          style: StyleSettings(
            cameraBgStyle: CameraBgStyle.image,
            cameraBgImagePath: 'custom.jpg',
          ),
          template: template,
          camera: null,
          photo: photo,
          bgImage: bgImg,
        );
        expect(imgOut.width, 400);
        imgOut.dispose();

        for (final PortraitCameraOrientation orientation
            in PortraitCameraOrientation.values) {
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

        // Independent subtitle-only rendering: hiding title still renders EXIF
        // shooting parameters cleanly without requiring showTitle=true.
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
        final subBytes = (await subtitleOnly.toByteData())!.buffer.asUint8List();
        final noneBytes = (await neitherText.toByteData())!.buffer.asUint8List();
        expect(subBytes, isNot(equals(noneBytes)));
        subtitleOnly.dispose();
        neitherText.dispose();

        // Panoramic 3:1 landscape under stackCompact renders camera + title +
        // subtitle without crashing or clipping even at max title scale.
        final ui.Image pano = await _makeSolidImage(
          600,
          200,
          const Color(0xFF1F4E78),
        );
        try {
          final PosterPlan panoPlan = PosterPlan.forWidth(
            600,
            3.0,
            landscapeLayout: LandscapePosterLayout.stackCompact,
          );
          final ui.Image panoOut = await renderPoster(
            plan: panoPlan,
            style: StyleSettings(
              title: 'Ricoh GR IV',
              titleScale: StyleSettings.kMaxTitleScale,
            ),
            template: template,
            camera: null,
            photo: pano,
            exif: exif,
          );
          expect(panoOut.width, 600);
          panoOut.dispose();
        } finally {
          pano.dispose();
        }
      } finally {
        photo.dispose();
        bgImg.dispose();
      }
    });
  });
}
