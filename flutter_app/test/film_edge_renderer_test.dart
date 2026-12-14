import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/canvas_utils.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/film_edge_renderer.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/film_stock_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('FilmStockCatalog contains all 25 presets across 3 categories', () {
    expect(FilmStockCatalog.all.length, FilmStockId.values.length);
    expect(FilmStockCatalog.all.length, 25);
    expect(FilmStockCatalog.byCategory(FilmStockCategory.slide).length, 4);
    expect(FilmStockCatalog.byCategory(FilmStockCategory.negative).length, 17);
    expect(FilmStockCatalog.byCategory(FilmStockCategory.bw).length, 4);
    for (final FilmStockId id in FilmStockId.values) {
      expect(FilmStockCatalog.of(id).id, id);
    }
  });

  group('FilmEdgePlan.compute', () {
    test('135 strip auto-orients landscape/portrait and enforces Half-frame & XPan crops', () {
      final FilmEdgePlan landscape = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(format: FilmFormat.f135, viewMode: FilmViewMode.strip),
      );
      expect(landscape.isVerticalStrip, isFalse);
      expect(landscape.showSprockets, isTrue);
      expect(landscape.forcedCropAspect, isNull);
      expect(landscape.photoRect.width / landscape.photoRect.height, closeTo(1.5, 0.01));

      final FilmEdgePlan portrait = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 2.0 / 3.0,
        settings: FilmEdgeSettings(format: FilmFormat.f135, viewMode: FilmViewMode.strip),
      );
      expect(portrait.isVerticalStrip, isTrue);
      expect(portrait.showSprockets, isTrue);
      expect(portrait.canvasHeight, greaterThan(portrait.canvasWidth));

      final FilmEdgePlan half = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(format: FilmFormat.f135Half),
      );
      expect(half.isVerticalStrip, isFalse);
      expect(half.showSprockets, isTrue);
      expect(half.forcedCropAspect, closeTo(0.75, 0.001));
      expect(half.photoRect.width / half.photoRect.height, closeTo(0.75, 0.01));

      final FilmEdgePlan xpan = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.5,
        settings: FilmEdgeSettings(format: FilmFormat.f135Xpan),
      );
      expect(xpan.forcedCropAspect, closeTo(65.0 / 24.0, 0.001));
      expect(xpan.photoRect.width / xpan.photoRect.height, closeTo(65.0 / 24.0, 0.02));
    });

    test('120 medium format and frame view mode hide sprockets with tighter margins', () {
      final FilmEdgePlan f120 = FilmEdgePlan.compute(
        outputWidth: 1000,
        photoAspect: 1.0,
        settings: FilmEdgeSettings(format: FilmFormat.f120),
      );
      expect(f120.showSprockets, isFalse);
      expect(f120.forcedCropAspect, isNull);
      expect(f120.rebateMm, closeTo(2.8, 0.01));
      expect(f120.photoRect.width / f120.photoRect.height, closeTo(1.0, 0.01));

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
    test('frameNumber auto-increments, honors manual override, and wraps 135 (1..36) / 120 (1..16)', () {
      final FilmEdgeSettings auto = FilmEdgeSettings(frameNumber: 0);
      expect(resolveEffectiveFilmFrameNumber(settings: auto, frameIndex: 0), 1);
      expect(resolveEffectiveFilmFrameNumber(settings: auto, frameIndex: 11), 12);
      expect(
        resolveEffectiveFilmFrameNumber(
          settings: FilmEdgeSettings(frameNumber: 0, frameSeed: 4),
          frameIndex: 0,
        ),
        4,
      );
      expect(
        resolveEffectiveFilmFrameNumber(
          settings: FilmEdgeSettings(frameNumber: 24),
          frameIndex: 0,
        ),
        24,
      );
      expect(
        resolveEffectiveFilmFrameNumber(
          settings: FilmEdgeSettings(format: FilmFormat.f135, frameNumber: 0, frameSeed: 37),
          frameIndex: 0,
        ),
        1,
      );
      expect(
        resolveEffectiveFilmFrameNumber(
          settings: FilmEdgeSettings(format: FilmFormat.f120, frameNumber: 0, frameSeed: 17),
          frameIndex: 0,
        ),
        1,
      );
    });

    test('formats YMD/MDY/custom date back text and EXIF shooting data', () {
      const PhotoExif exif = PhotoExif(
        dateTimeOriginal: '2026:11:30 15:37:00',
        exposureTimeSeconds: 1 / 500,
        fNumber: 2.8,
        focalLength35mm: 50,
      );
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
      expect(
        resolveDateBackText(
          settings: DateBackSettings(
            enabled: true,
            style: DateBackStyle.lcd,
            customText: 'tokyo 26',
          ),
          exif: exif,
        ),
        'TOKYO 26',
      );

      expect(resolveShootingDataText(exif: exif), '1/500 F2.8 50mm');
      expect(resolveShootingDataText(exif: const PhotoExif(fNumber: 4.0)), 'F4');
      expect(resolveShootingDataText(exif: PhotoExif.empty), '');
    });
  });

  group('Off-screen rendering & picker UI', () {
    test('renders 135 strip with white vs black sprockets and date back', () async {
      final ui.Image photo = await makeSolidImage(300, 200, const Color(0xFF336699));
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

    test('renders all FilmFormats with inter-frame data back and long 1.60x custom text cleanly', () async {
      final ui.Image photo = await makeSolidImage(300, 200, const Color(0xFF445566));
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

        for (final FilmFormat format in <FilmFormat>[FilmFormat.f135Half, FilmFormat.f120]) {
          final FilmEdgeSettings film = FilmEdgeSettings(
            stock: FilmStockId.vision3_500t,
            format: format,
            customEdgeText: 'LONG CUSTOM FILM REBATE TEXT 48 CHARS TEST 1234',
          );
          final ui.Image img = await renderFilmEdge(
            plan: FilmEdgePlan.compute(outputWidth: 480, photoAspect: 4.0 / 3.0, settings: film),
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

    test('Half-frame cropAlign shifts sampled source region cleanly', () async {
      final ui.Image splitPhoto = await recordCanvasImage(400, 200, (Canvas canvas) {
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

        final Uint8List leftBytes = await imageToBytes(
          await renderFilmEdge(
            plan: plan,
            film: leftFilm,
            dateBack: DateBackSettings(),
            exif: PhotoExif.empty,
            photo: splitPhoto,
          ),
          format: ui.ImageByteFormat.rawRgba,
        );
        final Uint8List rightBytes = await imageToBytes(
          await renderFilmEdge(
            plan: plan,
            film: rightFilm,
            dateBack: DateBackSettings(),
            exif: PhotoExif.empty,
            photo: splitPhoto,
          ),
          format: ui.ImageByteFormat.rawRgba,
        );

        final int cx = plan.photoRect.center.dx.round();
        final int cy = plan.photoRect.center.dy.round();
        final int idx = (cy * plan.canvasWidth.round() + cx) * 4;
        expect(leftBytes[idx], greaterThan(leftBytes[idx + 2] + 80));
        expect(rightBytes[idx + 2], greaterThan(rightBytes[idx] + 80));
      } finally {
        splitPhoto.dispose();
      }
    });

    testWidgets('FilmStockPicker survives 300dp split-screen height and exposes TalkBack semantics', (
      WidgetTester tester,
    ) async {
      setViewport(tester, const Size(520, 300));
      FilmStockId selected = FilmStockId.provia100f;
      final SemanticsHandle sem = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          wrapTestApp(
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
  });
}
