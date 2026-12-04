import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/models.dart';
import 'package:image/image.dart' as img;

Future<ui.Image> _solidUiImage(int width, int height, int r, int g, int b) async {
  final img.Image raw = img.Image(width: width, height: height);
  img.fill(raw, color: img.ColorRgb8(r, g, b));
  final Uint8List png = Uint8List.fromList(img.encodePng(raw));
  final ui.Codec codec = await ui.instantiateImageCodec(png);
  final ui.FrameInfo frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('applyCollageTemplateDefaults', () {
    test('configures expected defaults for every template', () {
      for (final CollageTemplate tpl in CollageTemplate.values) {
        final CollageSettings s = CollageSettings();
        applyCollageTemplateDefaults(s, tpl);
        expect(s.template, tpl);
        expect(s.bgColor, const ui.Color(0xFFFFFFFF));
        expect(s.showNumbers, tpl == CollageTemplate.grid9Numbered);
        expect(s.showHeader, tpl == CollageTemplate.grid9Numbered);
        if (tpl == CollageTemplate.beforeAfterH ||
            tpl == CollageTemplate.beforeAfterV) {
          expect(s.showBeforeAfterLabels, isFalse);
        }
        if (tpl == CollageTemplate.longVertical ||
            tpl == CollageTemplate.longHorizontal) {
          expect(s.aspect, CollageAspect.auto);
        }
      }
    });
  });

  group('CollagePlan.compute', () {
    test('grid9 caps slots at 9 and adapts columns for smaller counts', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.grid9);

      final CollagePlan single = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: const <double>[1.5],
        settings: s,
      );
      expect(single.cells.length, 1);

      final CollagePlan four = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: const <double>[1.5, 1.5, 1.5, 1.5],
        settings: s,
      );
      expect(four.cells.length, 4);
      // 2x2 layout: first two cells share the same top coordinate.
      expect(four.cells[0].rect.top, closeTo(four.cells[1].rect.top, 0.01));
      expect(four.cells[2].rect.top, greaterThan(four.cells[0].rect.bottom));

      final CollagePlan overflow = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: List<double>.filled(12, 1.5),
        settings: s,
      );
      expect(overflow.cells.length, 9);
      expect(overflow.canvasWidth, 1000);
      expect(overflow.canvasHeight, 1000);
    });

    test('grid9Numbered adds 01-09 labels and optional header rect', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.grid9Numbered);

      // Empty title produces no header even when showHeader is true.
      final CollagePlan withoutTitle = CollagePlan.compute(
        outputWidth: 900,
        photoAspects: List<double>.filled(9, 1.5),
        settings: s,
      );
      expect(withoutTitle.headerRect, isNull);
      expect(withoutTitle.numberHeight, greaterThan(0));
      expect(withoutTitle.cells.first.numberLabel, '01');
      expect(withoutTitle.cells.last.numberLabel, '09');

      s.headerTitle = 'TOKYO AUTUMN';
      final CollagePlan withTitle = CollagePlan.compute(
        outputWidth: 900,
        photoAspects: List<double>.filled(9, 1.5),
        settings: s,
      );
      expect(withTitle.headerRect, isNotNull);
      expect(
        withTitle.cells.first.rect.top,
        greaterThan(withTitle.headerRect!.bottom),
      );
    });

    test('beforeAfterH and beforeAfterV toggle Before/After badges', () {
      for (final CollageTemplate tpl in <CollageTemplate>[
        CollageTemplate.beforeAfterH,
        CollageTemplate.beforeAfterV,
      ]) {
        final CollageSettings s = CollageSettings();
        applyCollageTemplateDefaults(s, tpl);
        final CollagePlan hidden = CollagePlan.compute(
          outputWidth: 1000,
          photoAspects: const <double>[1.5, 1.5, 1.5],
          settings: s,
        );
        expect(hidden.cells.length, 2);
        expect(hidden.cells[0].badgeLabel, isNull);
        expect(hidden.cells[1].badgeLabel, isNull);

        s.showBeforeAfterLabels = true;
        final CollagePlan shown = CollagePlan.compute(
          outputWidth: 1000,
          photoAspects: const <double>[1.5, 1.5],
          settings: s,
        );
        expect(shown.cells[0].badgeLabel, 'Before');
        expect(shown.cells[1].badgeLabel, 'After');
        if (tpl == CollageTemplate.beforeAfterH) {
          expect(shown.cells[1].rect.left, greaterThan(shown.cells[0].rect.right));
        } else {
          expect(shown.cells[1].rect.top, greaterThan(shown.cells[0].rect.bottom));
        }
      }
    });

    test('longVertical preserves every photo aspect without cropping', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.longVertical);
      s.showNumbers = true;

      final List<double> aspects = <double>[1.5, 0.75, 2.0, 1.0];
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: aspects,
        settings: s,
      );
      expect(plan.cells.length, aspects.length);
      for (int i = 0; i < aspects.length; i++) {
        final CollageCell cell = plan.cells[i];
        expect(cell.rect.width / cell.rect.height, closeTo(aspects[i], 0.02));
        expect(cell.numberLabel, (i + 1).toString().padLeft(2, '0'));
        if (i > 0) {
          expect(cell.rect.top, greaterThan(plan.cells[i - 1].rect.bottom));
        }
      }
      expect(plan.canvasHeight, greaterThan(plan.cells.last.rect.bottom));
    });

    test('longHorizontal keeps mixed orientations aligned in one non-clipping strip', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.longHorizontal);
      s.showHeader = true;
      s.headerTitle = 'PANORAMA';

      final List<double> aspects = <double>[1.5, 0.667, 1.333, 0.75, 1.5];
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: 2400,
        photoAspects: aspects,
        settings: s,
      );
      expect(plan.cells.length, aspects.length);
      expect(plan.headerRect, isNotNull);
      final double rowHeight = plan.cells.first.rect.height;
      for (int i = 0; i < aspects.length; i++) {
        final CollageCell cell = plan.cells[i];
        expect(cell.rect.height, closeTo(rowHeight, 0.01));
        expect(cell.rect.width / cell.rect.height, closeTo(aspects[i], 0.01));
        expect(cell.rect.left, greaterThanOrEqualTo(0));
        expect(cell.rect.right, lessThanOrEqualTo(plan.canvasWidth + 0.01));
      }
    });
  });

  group('renderCollage', () {
    test('renders off-screen image matching computed plan dimensions', () async {
      final ui.Image p1 = await _solidUiImage(180, 120, 210, 80, 60);
      final ui.Image p2 = await _solidUiImage(120, 180, 50, 140, 200);
      final ui.Image p3 = await _solidUiImage(160, 120, 70, 180, 110);
      try {
        final CollageSettings s = CollageSettings();
        applyCollageTemplateDefaults(s, CollageTemplate.triptych);
        s.showHeader = true;
        s.headerTitle = 'TRIPTYCH';
        s.showNumbers = true;

        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 480,
          photoAspects: <double>[
            p1.width / p1.height,
            p2.width / p2.height,
            p3.width / p3.height,
          ],
          settings: s,
        );
        final ui.Image rendered = await renderCollage(
          plan: plan,
          settings: s,
          photos: <ui.Image>[p1, p2, p3],
        );
        try {
          expect(rendered.width, plan.canvasWidth.round());
          expect(rendered.height, plan.canvasHeight.round());
        } finally {
          rendered.dispose();
        }
      } finally {
        p1.dispose();
        p2.dispose();
        p3.dispose();
      }
    });
  });
}
