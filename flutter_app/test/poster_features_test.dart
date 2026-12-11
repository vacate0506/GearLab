import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/canvas_utils.dart';
import 'package:gearlab/domain/catalog.dart';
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
    });
  });

  group('Camera backdrop blur, image, and persistence', () {
    test('WorkspaceStore round-trips cameraBgStyle, blur, imagePath, and portraitOrder', () {
      final StyleSettings original = StyleSettings(
        mode: ComposeMode.camera,
        cameraBgStyle: CameraBgStyle.blur,
        cameraBgBlur: 0.45,
        cameraBgImagePath: '/tmp/studio_bg.jpg',
        portraitOrder: PortraitSplitOrder.cameraLeft,
      );
      final Map<String, dynamic> json = WorkspaceStore.styleToJson(original);
      final StyleSettings restored = WorkspaceStore.styleFromJson(json);

      expect(restored.cameraBgStyle, CameraBgStyle.blur);
      expect(restored.cameraBgBlur, closeTo(0.45, 0.001));
      expect(restored.cameraBgImagePath, '/tmp/studio_bg.jpg');
      expect(restored.portraitOrder, PortraitSplitOrder.cameraLeft);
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
      } finally {
        photo.dispose();
        bgImg.dispose();
      }
    });
  });
}
