import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/canvas_utils.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/film_edge_renderer.dart';
import 'package:gearlab/domain/models.dart';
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

  group('FilmStockCatalog', () {
    test('contains all 25 presets matching FilmStockId.values and 3 categories', () {
      expect(FilmStockCatalog.all.length, FilmStockId.values.length);
      expect(FilmStockCatalog.all.length, 25);
      expect(FilmStockCatalog.byCategory(FilmStockCategory.slide).length, 4);
      expect(FilmStockCatalog.byCategory(FilmStockCategory.negative).length, 17);
      expect(FilmStockCatalog.byCategory(FilmStockCategory.bw).length, 4);
      for (final FilmStockId id in FilmStockId.values) {
        expect(FilmStockCatalog.of(id).id, id);
      }
    });
  });

  group('FilmEdgePlan.compute', () {
    test('135 landscape uses horizontal strip with sprockets', () {
      final FilmEdgePlan plan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(
          format: FilmFormat.f135,
          viewMode: FilmViewMode.strip,
        ),
      );
      expect(plan.isVerticalStrip, isFalse);
      expect(plan.showSprockets, isTrue);
      expect(plan.forcedCropAspect, isNull);
      expect(plan.photoRect.width / plan.photoRect.height, closeTo(1.5, 0.01));
    });

    test('135 portrait automatically switches to vertical strip', () {
      final FilmEdgePlan plan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 2.0 / 3.0,
        settings: FilmEdgeSettings(
          format: FilmFormat.f135,
          viewMode: FilmViewMode.strip,
        ),
      );
      expect(plan.isVerticalStrip, isTrue);
      expect(plan.showSprockets, isTrue);
      expect(plan.canvasHeight, greaterThan(plan.canvasWidth));
    });

    test('135 Half-frame enforces 18x24 portrait crop on horizontal strip', () {
      final FilmEdgePlan plan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(format: FilmFormat.f135Half),
      );
      expect(plan.isVerticalStrip, isFalse);
      expect(plan.showSprockets, isTrue);
      expect(plan.forcedCropAspect, closeTo(0.75, 0.001));
      expect(plan.photoRect.width / plan.photoRect.height, closeTo(0.75, 0.01));
    });

    test('135 XPan enforces 65x24 panoramic crop on horizontal strip', () {
      final FilmEdgePlan plan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(format: FilmFormat.f135Xpan),
      );
      expect(plan.isVerticalStrip, isFalse);
      expect(plan.showSprockets, isTrue);
      expect(plan.forcedCropAspect, closeTo(65.0 / 24.0, 0.001));
      expect(
        plan.photoRect.width / plan.photoRect.height,
        closeTo(65.0 / 24.0, 0.02),
      );
    });

    test('120 medium format disables sprockets and preserves aspect', () {
      final FilmEdgePlan plan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.0,
        settings: FilmEdgeSettings(format: FilmFormat.f120),
      );
      expect(plan.showSprockets, isFalse);
      expect(plan.forcedCropAspect, isNull);
      expect(plan.rebateMm, closeTo(2.8, 0.01));
      expect(plan.photoRect.width / plan.photoRect.height, closeTo(1.0, 0.01));
    });

    test('frame view mode hides sprockets and uses tighter margins', () {
      final FilmEdgePlan strip = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(viewMode: FilmViewMode.strip),
      );
      final FilmEdgePlan frame = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(viewMode: FilmViewMode.frame),
      );
      expect(frame.showSprockets, isFalse);
      expect(frame.rebateMm, lessThan(strip.rebateMm));
    });
  });

  group('Frame number & Date Back text resolution', () {
    test('frameNumber 0 increments with batch index; >0 uses manual value', () {
      final FilmEdgeSettings auto = FilmEdgeSettings(frameNumber: 0);
      expect(
        resolveEffectiveFilmFrameNumber(settings: auto, frameIndex: 0),
        1,
      );
      expect(
        resolveEffectiveFilmFrameNumber(settings: auto, frameIndex: 11),
        12,
      );
      final FilmEdgeSettings advanced = FilmEdgeSettings(
        frameNumber: 0,
        frameSeed: 4,
      );
      expect(
        resolveEffectiveFilmFrameNumber(settings: advanced, frameIndex: 0),
        4,
      );
      final FilmEdgeSettings manual = FilmEdgeSettings(frameNumber: 24);
      expect(
        resolveEffectiveFilmFrameNumber(settings: manual, frameIndex: 0),
        24,
      );
      // 135 wraps cleanly within 1..36 (never 60 / 99); 120 wraps within 1..16.
      final FilmEdgeSettings wrap135 = FilmEdgeSettings(
        format: FilmFormat.f135,
        frameNumber: 0,
        frameSeed: 37,
      );
      expect(
        resolveEffectiveFilmFrameNumber(settings: wrap135, frameIndex: 0),
        1,
      );
      final FilmEdgeSettings wrap120 = FilmEdgeSettings(
        format: FilmFormat.f120,
        frameNumber: 0,
        frameSeed: 17,
      );
      expect(
        resolveEffectiveFilmFrameNumber(settings: wrap120, frameIndex: 0),
        1,
      );
    });

    test('formats YMD and MDY dates from EXIF dateTimeOriginal', () {
      const PhotoExif exif = PhotoExif(dateTimeOriginal: '2026:11:30 15:37:00');
      expect(
        resolveDateBackText(
          settings: DateBackSettings(
            enabled: true,
            style: DateBackStyle.lcd,
            dateOrder: DateBackOrder.ymd,
          ),
          exif: exif,
        ),
        "'26 11 30",
      );
      expect(
        resolveDateBackText(
          settings: DateBackSettings(
            enabled: true,
            style: DateBackStyle.dotMatrix,
            dateOrder: DateBackOrder.mdy,
          ),
          exif: exif,
        ),
        "11 30 '26",
      );
      expect(
        resolveDateBackText(
          settings: DateBackSettings(
            enabled: true,
            style: DateBackStyle.lcd,
            dateOrder: DateBackOrder.ymd,
          ),
          exif: const PhotoExif(customDate: '12/08/2026'),
        ),
        "'26 12 08",
      );
    });

    test('formats EXIF shooting data and omits missing fields', () {
      const PhotoExif fullExif = PhotoExif(
        exposureTimeSeconds: 1 / 500,
        fNumber: 2.8,
        focalLength35mm: 50,
      );
      expect(
        resolveShootingDataText(exif: fullExif),
        '1/500 F2.8 50mm',
      );

      const PhotoExif partialExif = PhotoExif(fNumber: 4.0);
      expect(
        resolveShootingDataText(exif: partialExif),
        'F4',
      );

      expect(resolveShootingDataText(exif: PhotoExif.empty), '');
    });

    test('custom text overrides EXIF and uppercases', () {
      expect(
        resolveDateBackText(
          settings: DateBackSettings(
            enabled: true,
            style: DateBackStyle.lcd,
            customText: 'tokyo 26',
          ),
          exif: const PhotoExif(dateTimeOriginal: '2026:11:30 15:37:00'),
        ),
        'TOKYO 26',
      );
    });
  });

  group('WorkspaceStore persistence', () {
    test('round-trips FilmEdgeSettings and DateBackSettings', () {
      final StyleSettings original = StyleSettings(mode: ComposeMode.watermark);
      original.watermark.layout = WatermarkLayout.film;
      original.watermark.filmEdge
        ..stock = FilmStockId.vision3_250d
        ..format = FilmFormat.f135Xpan
        ..viewMode = FilmViewMode.strip
        ..sprocketBg = FilmSprocketBg.black
        ..frameNumber = 18
        ..edgeFog = 0.85
        ..lightLeak = 0.45
        ..cameraSeed = 777
        ..frameSeed = 9
        ..customEdgeText = 'GEARLAB 250D'
        ..cropAlign = const Offset(0.45, -0.35);
      original.watermark.dateBack
        ..enabled = true
        ..style = DateBackStyle.dotMatrix
        ..dateOrder = DateBackOrder.mdy
        ..position = DateBackPosition.interFrame
        ..corner = DateBackCorner.topLeft
        ..showShootingData = true
        ..scale = 1.25
        ..intensity = 4.5
        ..customText = 'DEC 08';

      final Map<String, dynamic> json = WorkspaceStore.styleToJson(original);
      final StyleSettings restored = WorkspaceStore.styleFromJson(json);

      expect(restored.watermark.layout, WatermarkLayout.film);
      expect(restored.watermark.filmEdge.stock, FilmStockId.vision3_250d);
      expect(restored.watermark.filmEdge.format, FilmFormat.f135Xpan);
      expect(restored.watermark.filmEdge.sprocketBg, FilmSprocketBg.black);
      expect(restored.watermark.filmEdge.frameNumber, 18);
      expect(restored.watermark.filmEdge.edgeFog, closeTo(0.85, 0.001));
      expect(restored.watermark.filmEdge.lightLeak, closeTo(0.45, 0.001));
      expect(restored.watermark.filmEdge.cameraSeed, 777);
      expect(restored.watermark.filmEdge.frameSeed, 9);
      expect(restored.watermark.filmEdge.customEdgeText, 'GEARLAB 250D');
      expect(restored.watermark.filmEdge.cropAlign.dx, closeTo(0.45, 0.001));
      expect(restored.watermark.filmEdge.cropAlign.dy, closeTo(-0.35, 0.001));

      expect(restored.watermark.dateBack.enabled, isTrue);
      expect(restored.watermark.dateBack.style, DateBackStyle.dotMatrix);
      expect(restored.watermark.dateBack.dateOrder, DateBackOrder.mdy);
      expect(restored.watermark.dateBack.position, DateBackPosition.interFrame);
      expect(restored.watermark.dateBack.corner, DateBackCorner.topLeft);
      expect(restored.watermark.dateBack.showShootingData, isTrue);
      expect(restored.watermark.dateBack.scale, closeTo(1.25, 0.001));
      expect(restored.watermark.dateBack.intensity, closeTo(4.5, 0.001));
      expect(restored.watermark.dateBack.customText, 'DEC 08');
    });

    test('gracefully defaults when legacy JSON lacks filmEdge/dateBack', () {
      final StyleSettings restored = WorkspaceStore.styleFromJson(
        <String, dynamic>{
          'mode': 'watermark',
          'watermark': <String, dynamic>{'layout': 'centered'},
        },
      );
      expect(restored.watermark.layout, WatermarkLayout.centered);
      expect(restored.watermark.filmEdge.stock, FilmStockId.portra400);
      expect(restored.watermark.dateBack.enabled, isFalse);

      // Legacy style=='data' migrates cleanly to style==lcd + showShootingData==true.
      final StyleSettings migrated = WorkspaceStore.styleFromJson(
        <String, dynamic>{
          'mode': 'watermark',
          'watermark': <String, dynamic>{
            'layout': 'film',
            'dateBack': <String, dynamic>{'enabled': true, 'style': 'data'},
          },
        },
      );
      expect(migrated.watermark.dateBack.style, DateBackStyle.lcd);
      expect(migrated.watermark.dateBack.showShootingData, isTrue);
    });
  });

  group('Off-screen rendering', () {
    test('renders 135 strip with white vs black sprockets and date back', () async {
      final ui.Image photo = await _makeSolidImage(
        300,
        200,
        const Color(0xFF336699),
      );
      try {
        final FilmEdgeSettings whiteFilm = FilmEdgeSettings(
          stock: FilmStockId.portra400,
          format: FilmFormat.f135,
          viewMode: FilmViewMode.strip,
          sprocketBg: FilmSprocketBg.white,
          edgeFog: 0.5,
          lightLeak: 0.6,
        );
        final FilmEdgeSettings blackFilm = whiteFilm.clone()
          ..sprocketBg = FilmSprocketBg.black;
        final DateBackSettings dateBack = DateBackSettings(
          enabled: true,
          style: DateBackStyle.lcd,
          intensity: 4.0,
        );
        final FilmEdgePlan plan = FilmEdgePlan.compute(
          outputWidth: 400,
          photoAspect: 1.5,
          settings: whiteFilm,
        );

        final ui.Image imgWhite = await renderFilmEdge(
          plan: plan,
          film: whiteFilm,
          dateBack: dateBack,
          exif: const PhotoExif(dateTimeOriginal: '2026:12:08 15:00:00'),
          photo: photo,
        );
        final ui.Image imgBlack = await renderFilmEdge(
          plan: plan,
          film: blackFilm,
          dateBack: dateBack,
          exif: const PhotoExif(dateTimeOriginal: '2026:12:08 15:00:00'),
          photo: photo,
        );

        final Uint8List bytesWhite = await imageToBytes(
          imgWhite,
          format: ui.ImageByteFormat.rawRgba,
        );
        final Uint8List bytesBlack = await imageToBytes(
          imgBlack,
          format: ui.ImageByteFormat.rawRgba,
        );

        expect(bytesWhite.length, bytesBlack.length);
        // White sprockets must produce noticeably brighter sum in top rebate.
        final int rebateRows = (plan.rebateMm * plan.pxPerMm).floor();
        int sumWhite = 0;
        int sumBlack = 0;
        final int rowBytes = plan.canvasWidth.round() * 4;
        for (int y = 0; y < rebateRows; y++) {
          final int base = y * rowBytes;
          for (int x = 0; x < rowBytes; x += 4) {
            sumWhite += bytesWhite[base + x];
            sumBlack += bytesBlack[base + x];
          }
        }
        expect(sumWhite, greaterThan(sumBlack));
      } finally {
        photo.dispose();
      }
    });

    test('renders Half-frame, XPan, 120, and inter-frame data back cleanly', () async {
      final ui.Image photo = await _makeSolidImage(
        300,
        200,
        const Color(0xFF445566),
      );
      try {
        for (final FilmFormat format in FilmFormat.values) {
          final FilmEdgeSettings film = FilmEdgeSettings(
            stock: FilmStockId.hp5Plus,
            format: format,
          );
          final FilmEdgePlan plan = FilmEdgePlan.compute(
            outputWidth: 320,
            photoAspect: 1.5,
            settings: film,
          );
          final ui.Image rendered = await renderFilmEdge(
            plan: plan,
            film: film,
            dateBack: DateBackSettings(
              enabled: true,
              style: DateBackStyle.lcd,
              position: DateBackPosition.interFrame,
              showShootingData: true,
            ),
            exif: const PhotoExif(
              exposureTimeSeconds: 1 / 250,
              fNumber: 2.0,
              focalLength35mm: 35,
            ),
            photo: photo,
          );
          expect(rendered.width, plan.canvasWidth.round());
          expect(rendered.height, plan.canvasHeight.round());
          rendered.dispose();
        }
      } finally {
        photo.dispose();
      }
    });

    test('Half-frame cropAlign shifts sampled source region cleanly', () async {
      // Left half red, right half blue on a 400x200 landscape image.
      final ui.Image splitPhoto = await recordCanvasImage(400, 200, (
        Canvas canvas,
      ) {
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 200, 200),
          Paint()..color = const Color(0xFFDD2222),
        );
        canvas.drawRect(
          const Rect.fromLTWH(200, 0, 200, 200),
          Paint()..color = const Color(0xFF2244DD),
        );
      });
      try {
        final FilmEdgeSettings leftFilm = FilmEdgeSettings(
          format: FilmFormat.f135Half,
          edgeFog: 0.0,
          cropAlign: const Offset(-1.0, 0.0),
        );
        final FilmEdgeSettings rightFilm = leftFilm.clone()
          ..cropAlign = const Offset(1.0, 0.0);
        final FilmEdgePlan plan = FilmEdgePlan.compute(
          outputWidth: 240,
          photoAspect: 2.0,
          settings: leftFilm,
        );

        final ui.Image leftImg = await renderFilmEdge(
          plan: plan,
          film: leftFilm,
          dateBack: DateBackSettings(),
          exif: PhotoExif.empty,
          photo: splitPhoto,
        );
        final ui.Image rightImg = await renderFilmEdge(
          plan: plan,
          film: rightFilm,
          dateBack: DateBackSettings(),
          exif: PhotoExif.empty,
          photo: splitPhoto,
        );

        final Uint8List leftBytes = await imageToBytes(
          leftImg,
          format: ui.ImageByteFormat.rawRgba,
        );
        final Uint8List rightBytes = await imageToBytes(
          rightImg,
          format: ui.ImageByteFormat.rawRgba,
        );

        final int cx = plan.photoRect.center.dx.round();
        final int cy = plan.photoRect.center.dy.round();
        final int idx = (cy * plan.canvasWidth.round() + cx) * 4;
        // Left-aligned crop samples red side; right-aligned crop samples blue side.
        expect(leftBytes[idx], greaterThan(leftBytes[idx + 2] + 80));
        expect(rightBytes[idx + 2], greaterThan(rightBytes[idx] + 80));
      } finally {
        splitPhoto.dispose();
      }
    });

    test('2160px export with Data + DotMatrix inter-frame finishes promptly', () async {
      final ui.Image photo = await _makeSolidImage(
        600,
        400,
        const Color(0xFF223344),
      );
      try {
        for (final DateBackStyle style in DateBackStyle.values) {
          final FilmEdgeSettings film = FilmEdgeSettings(
            stock: FilmStockId.portra400,
            format: FilmFormat.f135,
            edgeFog: 0.45,
          );
          final FilmEdgePlan plan = FilmEdgePlan.compute(
            outputWidth: 2160,
            photoAspect: 1.5,
            settings: film,
          );
          final Stopwatch sw = Stopwatch()..start();
          final ui.Image rendered = await renderFilmEdge(
            plan: plan,
            film: film,
            dateBack: DateBackSettings(
              enabled: true,
              style: style,
              position: DateBackPosition.interFrame,
              showShootingData: true,
              intensity: 3.5,
            ),
            exif: const PhotoExif(
              exposureTimeSeconds: 1 / 200,
              fNumber: 7.1,
              focalLength35mm: 200,
              dateTimeOriginal: '2026:10:20 12:00:00',
            ),
            photo: photo,
          ).timeout(const Duration(seconds: 5));
          sw.stop();
          expect(rendered.width, 2160);
          rendered.dispose();
        }
      } finally {
        photo.dispose();
      }
    });

    test('renders narrow Half-frame, 120 custom text, and 40-char 1.60x date back without overflow', () async {
      final ui.Image photo = await _makeSolidImage(
        400,
        300,
        const Color(0xFF334455),
      );
      try {
        for (final FilmFormat format in <FilmFormat>[
          FilmFormat.f135Half,
          FilmFormat.f120,
        ]) {
          final FilmEdgeSettings film = FilmEdgeSettings(
            stock: FilmStockId.vision3_500t,
            format: format,
            customEdgeText: 'LONG CUSTOM FILM REBATE TEXT 48 CHARS TEST 1234',
          );
          final FilmEdgePlan plan = FilmEdgePlan.compute(
            outputWidth: 480,
            photoAspect: 4.0 / 3.0,
            settings: film,
          );
          final ui.Image img = await renderFilmEdge(
            plan: plan,
            film: film,
            dateBack: DateBackSettings(
              enabled: true,
              style: DateBackStyle.dotMatrix,
              position: DateBackPosition.interFrame,
              scale: 1.60,
              customText: 'VERY LONG CUSTOM DATE BACK STAMP 40 CHARS',
            ),
            exif: PhotoExif.empty,
            photo: photo,
          );
          expect(img.width, 480);
          img.dispose();
        }
      } finally {
        photo.dispose();
      }
    });
  });
}
