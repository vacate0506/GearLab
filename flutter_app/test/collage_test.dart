import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/platform/app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/export_service.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';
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

  group('Per-cell crop focus & custom Before/After labels', () {
    test('computeCoverSourceRect shifts crop smoothly across [-1, 1]', () {
      // Wide photo (200x100) into square cell (100x100) -> slack on X = 100
      final ui.Rect center = computeCoverSourceRect(
        const ui.Size(200, 100),
        const ui.Size(100, 100),
      );
      expect(center, const ui.Rect.fromLTWH(50, 0, 100, 100));

      final ui.Rect left = computeCoverSourceRect(
        const ui.Size(200, 100),
        const ui.Size(100, 100),
        align: const ui.Offset(-1, 0),
      );
      expect(left, const ui.Rect.fromLTWH(0, 0, 100, 100));

      final ui.Rect right = computeCoverSourceRect(
        const ui.Size(200, 100),
        const ui.Size(100, 100),
        align: const ui.Offset(1, 0),
      );
      expect(right, const ui.Rect.fromLTWH(100, 0, 100, 100));

      // Tall photo (100x200) into square cell (100x100) -> slack on Y = 100
      final ui.Rect top = computeCoverSourceRect(
        const ui.Size(100, 200),
        const ui.Size(100, 100),
        align: const ui.Offset(0, -1),
      );
      expect(top, const ui.Rect.fromLTWH(0, 0, 100, 100));

      final ui.Rect bottom = computeCoverSourceRect(
        const ui.Size(100, 200),
        const ui.Size(100, 100),
        align: const ui.Offset(0, 1),
      );
      expect(bottom, const ui.Rect.fromLTWH(0, 100, 100, 100));
    });

    test('panCropAlignment moves opposite to drag delta and clamps [-1, 1]', () {
      // 200x100 photo in 100x100 cell -> slackX = 100, slackY = 0
      // Dragging photo right (+25px) reveals left edge -> align.dx moves -0.5.
      final ui.Offset moved = panCropAlignment(
        current: ui.Offset.zero,
        dragDelta: const ui.Offset(25, 40),
        photoSize: const ui.Size(200, 100),
        cellSize: const ui.Size(100, 100),
      );
      expect(moved.dx, closeTo(-0.5, 0.001));
      expect(moved.dy, 0.0);

      final ui.Offset clamped = panCropAlignment(
        current: const ui.Offset(-0.8, 0),
        dragDelta: const ui.Offset(200, 0),
        photoSize: const ui.Size(200, 100),
        cellSize: const ui.Size(100, 100),
      );
      expect(clamped.dx, -1.0);
    });

    test('custom beforeLabel / afterLabel override defaults when non-empty', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.beforeAfterH);
      s.showBeforeAfterLabels = true;
      s.beforeLabel = 'RAW';
      s.afterLabel = 'Graded';
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: const <double>[1.5, 1.5],
        settings: s,
      );
      expect(plan.cells[0].badgeLabel, 'RAW');
      expect(plan.cells[1].badgeLabel, 'Graded');
    });

    test('WorkspaceStore persists cellCropAlign, custom labels, and slice templates', () {
      final StyleSettings style = StyleSettings(mode: ComposeMode.collage);
      applyCollageTemplateDefaults(style.collage, CollageTemplate.sliceGrid9);
      style.collage.beforeLabel = 'Film';
      style.collage.afterLabel = 'Digital';
      style.collage.cellCropAlign['/photos/a.jpg'] = const ui.Offset(0.35, -0.6);

      final Map<String, Object?> encoded = WorkspaceStore.styleToJson(style);
      final StyleSettings decoded = WorkspaceStore.styleFromJson(encoded);

      expect(decoded.mode, ComposeMode.collage);
      expect(decoded.collage.template, CollageTemplate.sliceGrid9);
      expect(decoded.collage.beforeLabel, 'Film');
      expect(decoded.collage.afterLabel, 'Digital');
      expect(
        decoded.collage.cropAlignFor('/photos/a.jpg').dx,
        closeTo(0.35, 0.001),
      );
      expect(
        decoded.collage.cropAlignFor('/photos/a.jpg').dy,
        closeTo(-0.6, 0.001),
      );
    });
  });

  group('Social slicing templates & multi-tile export', () {
    test('CollagePlan.compute builds seamless grids for sliceGrid9, sliceStrip3, sliceGrid4', () {
      for (final ({CollageTemplate tpl, int count, int cols, int rows}) entry
          in <({CollageTemplate tpl, int count, int cols, int rows})>[
            (tpl: CollageTemplate.sliceGrid9, count: 9, cols: 3, rows: 3),
            (tpl: CollageTemplate.sliceStrip3, count: 3, cols: 3, rows: 1),
            (tpl: CollageTemplate.sliceGrid4, count: 4, cols: 2, rows: 2),
          ]) {
        final CollageSettings s = CollageSettings();
        applyCollageTemplateDefaults(s, entry.tpl);
        expect(entry.tpl.isSlice, isTrue);
        expect(entry.tpl.supportsCellPan, isTrue);
        expect(entry.tpl.sliceCount, entry.count);

        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 900,
          photoAspects: const <double>[1.5],
          settings: s,
        );
        expect(plan.cells.length, entry.count);
        expect(plan.cells.first.photoIndex, 0);
        expect(plan.cells.first.numberLabel, '01');
        expect(
          plan.cells.last.numberLabel,
          entry.count.toString().padLeft(2, '0'),
        );
        // Zero spacing: adjacent horizontal cells meet cleanly.
        expect(plan.cells[1].rect.left, closeTo(plan.cells[0].rect.right, 0.01));
        expect(
          plan.cells.last.rect.right,
          closeTo(plan.canvasWidth, 0.01),
        );
        expect(
          plan.cells.last.rect.bottom,
          closeTo(plan.canvasHeight, 0.01),
        );
      }
    });

    test('renderSliceTile extracts exact quadrant colors without seam drift', () async {
      // Create a 200x200 4-quadrant color image:
      // TL = red, TR = green, BL = blue, BR = yellow.
      final img.Image raw = img.Image(width: 200, height: 200);
      for (int y = 0; y < 200; y++) {
        for (int x = 0; x < 200; x++) {
          final img.ColorRgb8 c = (x < 100 && y < 100)
              ? img.ColorRgb8(240, 20, 20)
              : (x >= 100 && y < 100)
              ? img.ColorRgb8(20, 220, 20)
              : (x < 100 && y >= 100)
              ? img.ColorRgb8(20, 40, 240)
              : img.ColorRgb8(240, 220, 20);
          raw.setPixel(x, y, c);
        }
      }
      final Uint8List png = Uint8List.fromList(img.encodePng(raw));
      final ui.Codec codec = await ui.instantiateImageCodec(png);
      final ui.Image source = (await codec.getNextFrame()).image;
      codec.dispose();

      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.sliceGrid4);

      Future<(int, int, int)> centerRgb(int tileIndex) async {
        final ui.Image tile = await renderSliceTile(
          photo: source,
          settings: s,
          cropAlign: ui.Offset.zero,
          tileIndex: tileIndex,
          tileWidth: 80,
        );
        try {
          expect(tile.width, 80);
          expect(tile.height, 80);
          final ByteData? bd = await tile.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final Uint8List px = bd!.buffer.asUint8List();
          final int off = (40 * 80 + 40) * 4;
          return (px[off], px[off + 1], px[off + 2]);
        } finally {
          tile.dispose();
        }
      }

      try {
        final (int r0, int g0, int b0) = await centerRgb(0);
        expect(r0, greaterThan(200));
        expect(g0, lessThan(60));
        expect(b0, lessThan(60));

        final (int r1, int g1, int b1) = await centerRgb(1);
        expect(g1, greaterThan(190));
        expect(r1, lessThan(60));

        final (int r2, int g2, int b2) = await centerRgb(2);
        expect(b2, greaterThan(200));
        expect(r2, lessThan(60));

        final (int r3, int g3, int b3) = await centerRgb(3);
        expect(r3, greaterThan(200));
        expect(g3, greaterThan(190));
        expect(b3, lessThan(60));
      } finally {
        source.dispose();
      }
    });

    test('ExportService exports 9 separate JPG tiles for sliceGrid9', () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'gearlab_slice_test_',
      );
      final ui.Image src = await _solidUiImage(360, 240, 120, 160, 200);
      final ui.Image thumb = await _solidUiImage(120, 80, 120, 160, 200);
      final File fakePhotoFile = File('${tempDir.path}/sunset.jpg');
      await fakePhotoFile.writeAsBytes(
        img.encodeJpg(img.Image(width: 360, height: 240)),
      );
      final PhotoItem item = PhotoItem(
        path: fakePhotoFile.path,
        name: 'sunset.jpg',
        image: src,
        thumbnail: thumb,
        sourceWidth: 360,
        sourceHeight: 240,
        style: StyleSettings(mode: ComposeMode.collage),
      );
      applyCollageTemplateDefaults(
        item.style.collage,
        CollageTemplate.sliceGrid9,
      );

      final List<ExportProgress> ticks = <ExportProgress>[];
      final ExportService exporter = ExportService(
        _TestAppPlatform(tempDir.path),
      );
      try {
        final ExportResult result = await exporter.exportCollage(
          items: <PhotoItem>[item],
          settings: item.style.collage,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1080,
            folder: tempDir.path,
          ),
          onProgress: ticks.add,
          isCancelled: () => false,
        );
        expect(result.cancelled, isFalse);
        expect(result.errors, isEmpty);
        expect(result.files.length, 9);
        for (int i = 0; i < 9; i++) {
          final String path = result.files[i];
          expect(File(path).existsSync(), isTrue);
          expect(path, endsWith('_0${i + 1}.jpg'));
        }
        expect(ticks.last.done, 9);
        expect(ticks.last.total, 9);
      } finally {
        item.dispose();
        await tempDir.delete(recursive: true);
      }
    });

    test('removePhoto and clearPhotos prune stale cellCropAlign entries', () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'gearlab_crop_prune_',
      );
      try {
        final File f1 = File('${tempDir.path}/p1.jpg');
        final File f2 = File('${tempDir.path}/p2.jpg');
        final Uint8List jpgBytes = Uint8List.fromList(
          img.encodeJpg(img.Image(width: 200, height: 120)),
        );
        await f1.writeAsBytes(jpgBytes);
        await f2.writeAsBytes(jpgBytes);

        final GearLabController ctrl = GearLabController(
          _TestAppPlatform(tempDir.path),
        );
        await ctrl.initialize();
        await ctrl.addPaths(<String>[f1.path, f2.path]);
        expect(ctrl.photos.length, 2);

        final String p1 = ctrl.photos[0].path;
        final String p2 = ctrl.photos[1].path;
        ctrl.setCollageCellCropAlign(p1, const ui.Offset(0.4, -0.2));
        ctrl.setCollageCellCropAlign(p2, const ui.Offset(-0.3, 0.5));
        expect(ctrl.currentStyle.collage.cellCropAlign.length, 2);

        ctrl.removePhoto(0);
        expect(ctrl.currentStyle.collage.cellCropAlign.containsKey(p1), isFalse);
        expect(ctrl.currentStyle.collage.cellCropAlign.containsKey(p2), isTrue);

        ctrl.clearPhotos();
        expect(ctrl.currentStyle.collage.cellCropAlign, isEmpty);
        ctrl.dispose();
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}

class _TestAppPlatform implements AppPlatform {
  _TestAppPlatform(this._dir);
  final String _dir;

  @override
  bool get isAndroid => false;

  @override
  bool get isWindows => true;

  @override
  bool get usesGallery => false;

  @override
  bool get supportsShare => false;

  @override
  bool get supportsDrop => false;

  @override
  bool get supportsOpenFolder => false;

  @override
  Future<String> appDataDirectory() async => _dir;

  @override
  Future<String> defaultExportFolder() async => _dir;

  @override
  Future<bool> canWriteFolder(String path) async => true;

  @override
  Future<List<String>> pickImagePaths({String? dialogTitle}) async =>
      const <String>[];

  @override
  Future<String?> pickExportFolder({
    String? initialDirectory,
    String? dialogTitle,
  }) async => _dir;

  @override
  Future<void> listenForDrops(ValueChanged<List<String>> onPaths) async {}

  @override
  Future<int> saveToGallery(String path) async => 0;

  @override
  Future<void> shareFiles(
    List<String> paths, {
    required String subject,
    required String text,
  }) async {}

  @override
  Future<bool> openFolder(String path) async => false;

  @override
  Future<bool> openUrl(String url) async => false;

  @override
  Future<void> applyWindowAppearance({required bool dark}) async {}

  @override
  Future<void> applySystemBars({
    required ui.Brightness brightness,
    required bool edgeToEdge,
  }) async {}

  @override
  Future<bool> encodeRgbaToJpgFile({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
    required String path,
  }) async => false;

  @override
  Future<void> cleanupStaleCache() async {}
}
