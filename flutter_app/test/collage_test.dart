import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/platform/app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/export_service.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

PhotoItem _makeLivePhotoItem({
  required Directory dir,
  required ui.Image image,
  String name = 'MVIMG_live.jpg',
  String videoName = 'live.mp4',
  bool hasAudio = true,
  bool motionChecked = false,
}) {
  final File video = File(p.join(dir.path, videoName))
    ..writeAsBytesSync(List<int>.filled(1024, 0x42));
  return PhotoItem(
    path: p.join(dir.path, name),
    name: name,
    image: image,
    sourceWidth: image.width,
    sourceHeight: image.height,
    style: StyleSettings(mode: ComposeMode.collage),
    motionPhoto: MotionPhotoData(
      videoPath: video.path,
      presentationTimestampUs: 1000000,
      durationMs: 2200,
      width: 1080,
      height: 1920,
      hasAudio: hasAudio,
    ),
    motionChecked: motionChecked,
  );
}

void _installMotionExtractor(
  FakeAppPlatform fake, {
  VoidCallback? onExtract,
  bool hasAudio = true,
}) {
  fake.onExtractMotionPhoto = (String src, String outVideo) {
    onExtract?.call();
    File(outVideo)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List<int>.filled(512, 1));
    return MotionPhotoData(
      videoPath: outVideo,
      presentationTimestampUs: 1000000,
      durationMs: 2200,
      width: 1080,
      height: 1920,
      hasAudio: hasAudio,
    );
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(CameraCatalog.clearCacheForTesting);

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
        if (tpl.isSlice) {
          expect(s.outerPadding, 0.0);
          expect(s.spacing, 0.0);
        } else if (tpl == CollageTemplate.grid9Numbered) {
          expect(s.outerPadding, 0.03);
          expect(s.spacing, 0.01);
        } else if (tpl == CollageTemplate.triptych) {
          expect(s.outerPadding, 0.04);
          expect(s.spacing, 0.01);
        } else {
          expect(s.outerPadding, 0.01);
          expect(s.spacing, 0.005);
        }
      }
    });

    test('preserves user style overrides across template switches and resets cleanly', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_collage_pref_');
      final GearLabController ctrl = ws.controller;
      await ctrl.initialize();
      ctrl.setComposeMode(ComposeMode.collage);

      expect(ctrl.currentStyle.collage.outerPadding, 0.01);
      expect(ctrl.currentStyle.collage.spacing, 0.005);
      expect(ctrl.hasCustomCollageLayout, isFalse);

      ctrl.setCollageTemplate(CollageTemplate.triptych);
      expect(ctrl.currentStyle.collage.outerPadding, 0.04);
      expect(ctrl.currentStyle.collage.spacing, 0.01);
      expect(ctrl.hasCustomCollageLayout, isFalse);

      ctrl.setCollageOuterPadding(0.025);
      ctrl.setCollageSpacing(0.012);
      ctrl.setCollageCornerRadius(0.02);
      ctrl.setCollageBgColor(const ui.Color(0xFF141416));
      expect(ctrl.hasCustomCollageLayout, isTrue);

      ctrl.setCollageTemplate(CollageTemplate.grid9Numbered);
      expect(ctrl.currentStyle.collage.showHeader, isTrue);
      expect(ctrl.currentStyle.collage.showNumbers, isTrue);
      expect(ctrl.currentStyle.collage.outerPadding, 0.025);
      expect(ctrl.currentStyle.collage.spacing, 0.012);
      expect(ctrl.currentStyle.collage.cornerRadius, 0.02);
      expect(ctrl.currentStyle.collage.bgColor, const ui.Color(0xFF141416));

      // Slice template enforces zero margins without losing saved preferences.
      ctrl.setCollageTemplate(CollageTemplate.sliceGrid9);
      expect(ctrl.currentStyle.collage.outerPadding, 0.0);
      expect(ctrl.currentStyle.collage.spacing, 0.0);
      expect(ctrl.currentStyle.collage.cornerRadius, 0.02);

      // Returning restores saved user padding & spacing.
      ctrl.setCollageTemplate(CollageTemplate.grid4);
      expect(ctrl.currentStyle.collage.aspect, CollageAspect.r1x1);
      expect(ctrl.currentStyle.collage.outerPadding, 0.025);
      expect(ctrl.currentStyle.collage.spacing, 0.012);
      expect(ctrl.currentStyle.collage.cornerRadius, 0.02);
      expect(ctrl.currentStyle.collage.bgColor, const ui.Color(0xFF141416));

      ctrl.setCollageAspect(CollageAspect.r9x16);
      ctrl.resetCollageLayoutToDefaults();
      expect(ctrl.currentStyle.collage.aspect, CollageAspect.r1x1);
      expect(ctrl.currentStyle.collage.outerPadding, 0.01);
      expect(ctrl.currentStyle.collage.spacing, 0.005);
      expect(ctrl.currentStyle.collage.cornerRadius, 0.0);
      expect(ctrl.hasCustomCollageLayout, isFalse);

      ctrl.setCollageTemplate(CollageTemplate.triptych);
      expect(ctrl.currentStyle.collage.outerPadding, 0.04);
      expect(ctrl.currentStyle.collage.spacing, 0.01);
      expect(ctrl.currentStyle.collage.bgColor, const ui.Color(0xFF141416));
    });
  });

  group('CollagePlan.compute & renderCollage', () {
    test('grid9 caps slots at 9, adapts columns, and grid9Numbered adds 01-09 & header', () {
      final CollageSettings s = CollageSettings();
      applyCollageTemplateDefaults(s, CollageTemplate.grid9);

      expect(
        CollagePlan.compute(outputWidth: 1000, photoAspects: const <double>[1.5], settings: s)
            .cells
            .length,
        1,
      );

      final CollagePlan four = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: const <double>[1.5, 1.5, 1.5, 1.5],
        settings: s,
      );
      expect(four.cells.length, 4);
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

      applyCollageTemplateDefaults(s, CollageTemplate.grid9Numbered);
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
      expect(withTitle.cells.first.rect.top, greaterThan(withTitle.headerRect!.bottom));
    });

    test('beforeAfterH and beforeAfterV toggle default and custom Before/After badges', () {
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

        s
          ..beforeLabel = 'RAW'
          ..afterLabel = 'Graded';
        final CollagePlan custom = CollagePlan.compute(
          outputWidth: 1000,
          photoAspects: const <double>[1.5, 1.5],
          settings: s,
        );
        expect(custom.cells[0].badgeLabel, 'RAW');
        expect(custom.cells[1].badgeLabel, 'Graded');
      }
    });

    test('longVertical and longHorizontal preserve every aspect cleanly without clipping', () {
      final CollageSettings v = CollageSettings();
      applyCollageTemplateDefaults(v, CollageTemplate.longVertical);
      v.showNumbers = true;

      const List<double> vAspects = <double>[1.5, 0.75, 2.0, 1.0];
      final CollagePlan vPlan = CollagePlan.compute(
        outputWidth: 1000,
        photoAspects: vAspects,
        settings: v,
      );
      expect(vPlan.cells.length, vAspects.length);
      for (int i = 0; i < vAspects.length; i++) {
        final CollageCell cell = vPlan.cells[i];
        expect(cell.rect.width / cell.rect.height, closeTo(vAspects[i], 0.02));
        expect(cell.numberLabel, (i + 1).toString().padLeft(2, '0'));
        if (i > 0) {
          expect(cell.rect.top, greaterThan(vPlan.cells[i - 1].rect.bottom));
        }
      }
      expect(vPlan.canvasHeight, greaterThan(vPlan.cells.last.rect.bottom));

      // 9-photo mixed orientation horizontal strip fits symmetrically within bounds.
      final CollageSettings h = CollageSettings();
      applyCollageTemplateDefaults(h, CollageTemplate.longHorizontal);
      h
        ..showHeader = true
        ..headerTitle = 'PANORAMA';
      const List<double> hAspects = <double>[
        1.5, 0.667, 1.333, 0.75, 1.5, 1.0, 0.8, 1.5, 0.667,
      ];
      final CollagePlan hPlan = CollagePlan.compute(
        outputWidth: 2400,
        photoAspects: hAspects,
        settings: h,
      );
      expect(hPlan.cells.length, hAspects.length);
      expect(hPlan.headerRect, isNotNull);
      final double rowHeight = hPlan.cells.first.rect.height;
      for (int i = 0; i < hAspects.length; i++) {
        final CollageCell cell = hPlan.cells[i];
        expect(cell.rect.height, closeTo(rowHeight, 0.01));
        expect(cell.rect.width / cell.rect.height, closeTo(hAspects[i], 0.01));
        expect(cell.rect.left, greaterThanOrEqualTo(0));
        expect(cell.rect.right, lessThanOrEqualTo(hPlan.canvasWidth + 0.01));
      }
      final double leftPad = hPlan.cells.first.rect.left;
      final double rightPad = hPlan.canvasWidth - hPlan.cells.last.rect.right;
      expect((leftPad - rightPad).abs(), lessThan(1.0));
    });

    test('renderCollage matches computed plan dimensions and controller exports single JPEG', () async {
      final ui.Image p1 = await makeSolidImage(180, 120, const Color(0xFFD2503C));
      final ui.Image p2 = await makeSolidImage(120, 180, const Color(0xFF328CC8));
      final ui.Image p3 = await makeSolidImage(160, 120, const Color(0xFF46B46E));
      try {
        final CollageSettings s = CollageSettings();
        applyCollageTemplateDefaults(s, CollageTemplate.triptych);
        s
          ..showHeader = true
          ..headerTitle = 'TRIPTYCH'
          ..showNumbers = true;

        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 480,
          photoAspects: <double>[1.5, 2 / 3, 4 / 3],
          settings: s,
        );
        final ui.Image rendered = await renderCollage(
          plan: plan,
          settings: s,
          photos: <ui.Image>[p1, p2, p3],
        );
        expect(rendered.width, plan.canvasWidth.round());
        expect(rendered.height, plan.canvasHeight.round());
        rendered.dispose();
      } finally {
        p1.dispose();
        p2.dispose();
        p3.dispose();
      }

      // Controller-level collage export writes one valid JPEG.
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_col_export_');
      final String f1 = ws.writeJpeg('p1.jpg', width: 240, height: 160);
      final String f2 = ws.writeJpeg('p2.jpg', width: 160, height: 240);
      await ws.controller.addPaths(<String>[f1, f2]);
      ws.controller.setComposeMode(ComposeMode.collage);
      ws.controller.setCollageTemplate(CollageTemplate.beforeAfterH);
      final ExportResult res = await ws.controller.export(
        ExportOptions(
          scope: ExportScope.all,
          width: 1080,
          format: ExportFormat.jpg,
          quality: 92,
          folder: ws.exportDir,
        ),
      );
      expect(res.errors, isEmpty);
      expect(res.files.length, 1);
      expect(File(res.files.single).existsSync(), isTrue);
    });
  });

  group('Per-cell crop focus & stageRevision isolation', () {
    test('computeCoverSourceRect and panCropAlignment shift and clamp within [-1, 1]', () {
      expect(
        computeCoverSourceRect(const ui.Size(200, 100), const ui.Size(100, 100)),
        const ui.Rect.fromLTWH(50, 0, 100, 100),
      );
      expect(
        computeCoverSourceRect(
          const ui.Size(200, 100),
          const ui.Size(100, 100),
          align: const ui.Offset(-1, 0),
        ),
        const ui.Rect.fromLTWH(0, 0, 100, 100),
      );
      expect(
        computeCoverSourceRect(
          const ui.Size(200, 100),
          const ui.Size(100, 100),
          align: const ui.Offset(1, 0),
        ),
        const ui.Rect.fromLTWH(100, 0, 100, 100),
      );
      expect(
        computeCoverSourceRect(
          const ui.Size(100, 200),
          const ui.Size(100, 100),
          align: const ui.Offset(0, -1),
        ),
        const ui.Rect.fromLTWH(0, 0, 100, 100),
      );
      expect(
        computeCoverSourceRect(
          const ui.Size(100, 200),
          const ui.Size(100, 100),
          align: const ui.Offset(0, 1),
        ),
        const ui.Rect.fromLTWH(0, 100, 100, 100),
      );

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

    test('setCollageCellCropAlign updates stageRevision without spamming root listeners', () {
      final GearLabController controller = GearLabController(FakeAppPlatform.windows());
      addTearDown(controller.dispose);

      int rootNotifies = 0;
      int stageTicks = 0;
      controller.addListener(() => rootNotifies++);
      controller.stageRevision.addListener(() => stageTicks++);

      controller.setCollageCellCropAlign('/a.jpg', const Offset(0.1, 0.0));
      expect(rootNotifies, 1);
      expect(stageTicks, 1);

      controller.setCollageCellCropAlign('/a.jpg', const Offset(0.2, 0.1));
      controller.setCollageCellCropAlign('/a.jpg', const Offset(0.3, 0.2));
      expect(rootNotifies, 1);
      expect(stageTicks, 3);
    });

    test('removePhoto and clearPhotos prune stale cellCropAlign entries', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_crop_prune_');
      final String f1 = ws.writeJpeg('p1.jpg', width: 200, height: 120);
      final String f2 = ws.writeJpeg('p2.jpg', width: 200, height: 120);

      await ws.controller.initialize();
      await ws.controller.addPaths(<String>[f1, f2]);
      final String p1 = ws.controller.photos[0].path;
      final String p2 = ws.controller.photos[1].path;
      ws.controller.setCollageCellCropAlign(p1, const ui.Offset(0.4, -0.2));
      ws.controller.setCollageCellCropAlign(p2, const ui.Offset(-0.3, 0.5));
      expect(ws.controller.currentStyle.collage.cellCropAlign.length, 2);

      ws.controller.removePhoto(0);
      expect(ws.controller.currentStyle.collage.cellCropAlign.containsKey(p1), isFalse);
      expect(ws.controller.currentStyle.collage.cellCropAlign.containsKey(p2), isTrue);

      ws.controller.clearPhotos();
      expect(ws.controller.currentStyle.collage.cellCropAlign, isEmpty);
    });
  });

  group('Social slicing, collage window & Motion Photo', () {
    test('CollagePlan.compute builds seamless grids for sliceGrid9, sliceStrip3, sliceGrid4', () {
      for (final ({CollageTemplate tpl, int count}) entry in const <({CollageTemplate tpl, int count})>[
        (tpl: CollageTemplate.sliceGrid9, count: 9),
        (tpl: CollageTemplate.sliceStrip3, count: 3),
        (tpl: CollageTemplate.sliceGrid4, count: 4),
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
        expect(plan.cells.last.numberLabel, entry.count.toString().padLeft(2, '0'));
        expect(plan.cells[1].rect.left, closeTo(plan.cells[0].rect.right, 0.01));
        expect(plan.cells.last.rect.right, closeTo(plan.canvasWidth, 0.01));
        expect(plan.cells.last.rect.bottom, closeTo(plan.canvasHeight, 0.01));
      }
    });

    test('renderSliceTile extracts exact quadrant colors without seam drift', () async {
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
      final ui.Image source = await decodeUiImage(Uint8List.fromList(img.encodePng(raw)));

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
          final ByteData? bd = await tile.toByteData(format: ui.ImageByteFormat.rawRgba);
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
        expect(b1, lessThan(60));

        final (int r2, int g2, int b2) = await centerRgb(2);
        expect(b2, greaterThan(200));
        expect(r2, lessThan(60));
        expect(g2, lessThan(80));

        final (int r3, int g3, int b3) = await centerRgb(3);
        expect(r3, greaterThan(200));
        expect(g3, greaterThan(190));
        expect(b3, lessThan(60));
      } finally {
        source.dispose();
      }
    });

    test('ExportService exports 9 separate JPG tiles for sliceGrid9 and honors mid-slice cancel', () async {
      final Directory tempDir = createTempTestDir('gearlab_slice_test_');
      final ui.Image src = await makeSolidImage(360, 240, const Color(0xFF78A0C8));
      final ui.Image thumb = await makeSolidImage(120, 80, const Color(0xFF78A0C8));
      final String photoPath = p.join(tempDir.path, 'sunset.jpg');
      File(photoPath).writeAsBytesSync(buildSolidJpeg(360, 240));
      final PhotoItem item = PhotoItem(
        path: photoPath,
        name: 'sunset.jpg',
        image: src,
        thumbnail: thumb,
        sourceWidth: 360,
        sourceHeight: 240,
        style: StyleSettings(mode: ComposeMode.collage),
      );
      applyCollageTemplateDefaults(item.style.collage, CollageTemplate.sliceGrid9);

      final ExportService exporter = ExportService(
        FakeAppPlatform.windows(dataDirectory: tempDir.path, exportDirectory: tempDir.path),
      );
      try {
        final List<ExportProgress> ticks = <ExportProgress>[];
        final ExportResult result = await exporter.exportCollage(
          items: <PhotoItem>[item],
          settings: item.style.collage,
          options: ExportOptions(scope: ExportScope.all, width: 1080, folder: tempDir.path),
          onProgress: ticks.add,
          isCancelled: () => false,
        );
        expect(result.cancelled, isFalse);
        expect(result.errors, isEmpty);
        expect(result.files.length, 9);
        for (int i = 0; i < 9; i++) {
          expect(File(result.files[i]).existsSync(), isTrue);
          expect(result.files[i], endsWith('_0${i + 1}.jpg'));
        }
        expect(ticks.last.done, 9);
        expect(ticks.last.total, 9);

        bool cancelled = false;
        final ExportResult aborted = await exporter.exportCollage(
          items: <PhotoItem>[item],
          settings: item.style.collage,
          options: ExportOptions(scope: ExportScope.all, width: 1080, folder: tempDir.path),
          onProgress: (ExportProgress p) {
            if (p.done >= 2) cancelled = true;
          },
          isCancelled: () => cancelled,
        );
        expect(aborted.cancelled, isTrue);
        expect(aborted.files.length, lessThan(9));
      } finally {
        item.dispose();
      }
    });

    test('collage window starts from clicked photo (Scheme A forward slice)', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_collage_window_');
      final GearLabController ctrl = ws.controller;
      final List<String> paths = <String>[
        for (int i = 1; i <= 8; i++) ws.writeJpeg('p0$i.jpg', width: 200, height: 150),
      ];
      await ctrl.initialize();
      await ctrl.addPaths(paths);
      ctrl.setComposeMode(ComposeMode.collage);
      ctrl.setCollageTemplate(CollageTemplate.grid4);

      List<String> names() => ctrl.collagePhotos.map((PhotoItem p) => p.name).toList();

      expect(ctrl.hasCollageWindowMode, isTrue);
      expect(ctrl.collageStartPhotoIndex, 0);
      expect(names(), <String>['p01.jpg', 'p02.jpg', 'p03.jpg', 'p04.jpg']);

      ctrl.setCollageStartIndex(3);
      expect(ctrl.collageStartPhotoIndex, 3);
      expect(names(), <String>['p04.jpg', 'p05.jpg', 'p06.jpg', 'p07.jpg']);

      ctrl.setCollageStartIndex(6);
      expect(names(), <String>['p07.jpg', 'p08.jpg']);

      ctrl.setCollageTemplate(CollageTemplate.grid6);
      expect(names(), <String>['p07.jpg', 'p08.jpg']);
      ctrl.setCollageStartIndex(1);
      expect(names(), <String>['p02.jpg', 'p03.jpg', 'p04.jpg', 'p05.jpg', 'p06.jpg', 'p07.jpg']);

      ctrl.setCollageTemplate(CollageTemplate.longVertical);
      expect(ctrl.hasCollageWindowMode, isFalse);
      expect(ctrl.collageStartPhotoIndex, isNull);
      expect(ctrl.collagePhotos.length, 8);

      ctrl.setCollageTemplate(CollageTemplate.grid4);
      ctrl.setCollageStartIndex(2);
      expect(names(), <String>['p03.jpg', 'p04.jpg', 'p05.jpg', 'p06.jpg']);

      // Adding a 5th photo via circle toggle reports slotLimitReached and stays in window mode.
      expect(
        ctrl.toggleCollagePhoto(7),
        CollageToggleResult.slotLimitReached,
      );
      expect(ctrl.collageStartPhotoIndex, 2);

      // Unselecting one slot materializes manual mode and lets a different photo toggle in.
      expect(ctrl.toggleCollagePhoto(3), CollageToggleResult.toggled);
      expect(ctrl.collageStartPhotoIndex, isNull);
      expect(names(), <String>['p03.jpg', 'p05.jpg', 'p06.jpg']);
      expect(ctrl.toggleCollagePhoto(7), CollageToggleResult.toggled);
      expect(names(), <String>['p03.jpg', 'p05.jpg', 'p06.jpg', 'p08.jpg']);

      // Removing last manual photo recovers cleanly and Undo restores manual state.
      expect(ctrl.toggleCollagePhoto(2), CollageToggleResult.toggled);
      expect(ctrl.toggleCollagePhoto(4), CollageToggleResult.toggled);
      expect(ctrl.toggleCollagePhoto(5), CollageToggleResult.toggled);
      expect(names(), <String>['p08.jpg']);
      expect(ctrl.toggleCollagePhoto(7), CollageToggleResult.minOneRequired);
      final RemovedPhotoEntry? removedLastManual = ctrl.removePhotoUndoable(7);
      expect(removedLastManual, isNotNull);
      expect(ctrl.collageStartPhotoIndex, 2);
      expect(names(), <String>['p03.jpg', 'p04.jpg', 'p05.jpg', 'p06.jpg']);
      expect(ctrl.restoreRemovedPhoto(removedLastManual!), isTrue);
      expect(ctrl.collageStartPhotoIndex, isNull);
      expect(names(), <String>['p08.jpg']);

      // Clicking a photo re-enters window mode; undoable removal before start keeps same start photo.
      ctrl.setCollageStartIndex(4);
      expect(names(), <String>['p05.jpg', 'p06.jpg', 'p07.jpg', 'p08.jpg']);
      final RemovedPhotoEntry? removed = ctrl.removePhotoUndoable(0);
      expect(removed, isNotNull);
      expect(ctrl.collageStartPhotoIndex, 3);
      expect(ctrl.restoreRemovedPhoto(removed!), isTrue);
      expect(ctrl.collageStartPhotoIndex, 4);
    });

    testWidgets('clicking a library photo shifts collage start window on desktop and Android', (
      WidgetTester tester,
    ) async {
      final Directory tempDir = createTempTestDir('gearlab_collage_click_ui_');
      final Uint8List jpgBytes = buildSolidJpeg(240, 180);
      final List<String> paths = <String>[
        for (int i = 1; i <= 6; i++)
          (File(p.join(tempDir.path, 'p0$i.jpg'))..writeAsBytesSync(jpgBytes)).path,
      ];

      // Desktop wide layout: clicking p04 shifts window to p04..p06 (3/4).
      setViewport(tester, const Size(1280, 800));
      final GearLabController desktopCtrl = GearLabController(
        FakeAppPlatform.windows(
          dataDirectory: p.join(tempDir.path, 'desktop_data'),
          exportDirectory: p.join(tempDir.path, 'desktop_exports'),
        ),
      );
      addTearDown(desktopCtrl.dispose);

      await tester.runAsync(() async {
        await desktopCtrl.initialize();
        await desktopCtrl.addPaths(paths);
        desktopCtrl.setComposeMode(ComposeMode.collage);
        desktopCtrl.setCollageTemplate(CollageTemplate.grid4);
        await desktopCtrl.persistNow();
      });

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: desktopCtrl), touch: false),
      );
      await tester.pump();
      expect(find.text('已拼 4/4'), findsOneWidget);
      expect(find.text('起点'), findsOneWidget);

      await tester.tap(find.text('p04.jpg'));
      await tester.pump();
      expect(desktopCtrl.collageStartPhotoIndex, 3);
      expect(
        desktopCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
        <String>['p04.jpg', 'p05.jpg', 'p06.jpg'],
      );
      expect(find.text('已拼 3/4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Android Direct-Toggle Contact Sheet: 1-tap exclude/include + Manage quick delete.
      setViewport(tester, const Size(390, 844), registerReset: false);
      final GearLabController androidCtrl = GearLabController(
        FakeAppPlatform.android(
          dataDirectory: p.join(tempDir.path, 'android_data'),
          exportDirectory: p.join(tempDir.path, 'android_exports'),
        ),
      );
      addTearDown(androidCtrl.dispose);

      await tester.runAsync(() async {
        await androidCtrl.initialize();
        await androidCtrl.addPaths(paths);
        androidCtrl.setComposeMode(ComposeMode.collage);
        androidCtrl.setCollageTemplate(CollageTemplate.grid4);
        await androidCtrl.persistNow();
      });

      await tester.pumpWidget(
        wrapTestApp(EditorPage(controller: androidCtrl), touch: true),
      );
      await tester.pump();
      await tester.tap(find.text('照片'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('已拼 4/4'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<PhotoItem>(androidCtrl.photos[2])));
      await tester.pump();
      expect(
        androidCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
        <String>['p01.jpg', 'p02.jpg', 'p04.jpg'],
      );
      expect(find.text('已拼 3/4'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<PhotoItem>(androidCtrl.photos[4])));
      await tester.pump();
      expect(
        androidCtrl.collagePhotos.map((PhotoItem p) => p.name).toList(),
        <String>['p01.jpg', 'p02.jpg', 'p04.jpg', 'p05.jpg'],
      );

      await tester.tap(find.text('管理'));
      await tester.pump();
      expect(find.text('完成'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pump();
      expect(androidCtrl.photos.length, 5);
      final SnackBar undoBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(undoBar.persist, isFalse);
      expect(undoBar.duration, const Duration(milliseconds: 5000));
      expect(tester.takeException(), isNull);

      // Narrow 320x640 @ 1.5x text scale survives normal and manage photo sheet cleanly.
      setViewport(tester, const Size(320, 640), registerReset: false);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          textScaleFactor: 1.5,
          EditorPage(key: const ValueKey<String>('collage_320'), controller: androidCtrl),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('照片'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('管理'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    test('Motion Photo collage and slice export call native composer and fall back gracefully', () async {
      final Directory tempDir = createTempTestDir('gearlab_motion_collage_');
      final ui.Image photoA = await makeSolidImage(360, 270, const Color(0xFFD25A3C));
      final ui.Image photoB = await makeSolidImage(360, 270, const Color(0xFF3C8CD2));
      final PhotoItem liveItem = _makeLivePhotoItem(
        dir: tempDir,
        image: photoA,
        name: 'MVIMG_live_a.jpg',
        videoName: 'live_a.mp4',
      );
      final PhotoItem staticItem = PhotoItem(
        path: p.join(tempDir.path, 'static_b.jpg'),
        name: 'static_b.jpg',
        image: photoB,
        style: StyleSettings(mode: ComposeMode.collage),
        sourceWidth: 360,
        sourceHeight: 270,
      );

      final FakeAppPlatform fakePlatform = FakeAppPlatform.android(
        supportsMotionPhoto: true,
        dataDirectory: tempDir.path,
        exportDirectory: tempDir.path,
      );
      bool succeedCompose = true;
      fakePlatform.onComposeCollageMotionPhoto = (String coverJpgPath, String outJpgPath) {
        if (!succeedCompose) return false;
        File(outJpgPath).writeAsBytesSync(File(coverJpgPath).readAsBytesSync());
        return true;
      };
      fakePlatform.onComposeSliceMotionPhoto = (String coverJpgPath, String outJpgPath) {
        File(outJpgPath).writeAsBytesSync(File(coverJpgPath).readAsBytesSync());
        return true;
      };

      final ExportService exporter = ExportService(fakePlatform);
      try {
        // 1. Mixed live + static collage exports as MVIMG Motion Photo.
        final CollageSettings gridSettings = collageDefaultsFor(CollageTemplate.grid4)
          ..cornerRadius = 0.03;
        final ExportResult collageRes = await exporter.exportCollage(
          items: <PhotoItem>[liveItem, staticItem],
          settings: gridSettings,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
            keepMotionAudio: false,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        expect(collageRes.errors, isEmpty);
        expect(collageRes.files.single, contains('MVIMG_GearLab_'));
        expect(fakePlatform.motionComposeCalls, 1);
        expect(fakePlatform.motionGallerySaves.length, 1);

        // 2. Native composer failure falls back gracefully to static JPG without error.
        succeedCompose = false;
        final ExportResult fallbackRes = await exporter.exportCollage(
          items: <PhotoItem>[liveItem, staticItem],
          settings: gridSettings,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        expect(fallbackRes.errors, isEmpty);
        expect(fallbackRes.files.length, 1);
        expect(fallbackRes.files.single, isNot(contains('MVIMG_')));
        expect(fakePlatform.motionComposeCalls, 2);
        expect(fakePlatform.motionGallerySaves.length, 1);

        // 3. Single-photo 2x2 slice exports 4 MVIMG Motion Photo tiles.
        final ExportResult sliceRes = await exporter.exportCollage(
          items: <PhotoItem>[liveItem],
          settings: collageDefaultsFor(CollageTemplate.sliceGrid4)..cornerRadius = 0.02,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
            keepMotionAudio: true,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        expect(sliceRes.errors, isEmpty);
        expect(sliceRes.files.length, 4);
        expect(fakePlatform.sliceMotionComposeCalls, 4);
        expect(fakePlatform.motionGallerySaves.length, 5);

        // 4. Long strip stays static without invoking motion composer.
        final ExportResult longRes = await exporter.exportCollage(
          items: <PhotoItem>[liveItem, staticItem],
          settings: collageDefaultsFor(CollageTemplate.longVertical),
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        expect(longRes.errors, isEmpty);
        expect(fakePlatform.motionComposeCalls, 2);
      } finally {
        liveItem.dispose();
        staticItem.dispose();
      }
    });

    test('Motion Photo extraction runs only in Collage mode and play-once preview auto-completes', () async {
      final TestWorkspace ws = createTestWorkspace(
        prefix: 'gearlab_motion_mode_',
        android: true,
        supportsMotionPhoto: true,
      );
      final String f1 = ws.writeJpeg('MVIMG_camera.jpg', width: 240, height: 180);
      final String f2 = ws.writeJpeg('MVIMG_collage.jpg', width: 240, height: 180);
      int extractCalls = 0;
      _installMotionExtractor(ws.platform, onExtract: () => extractCalls += 1);

      await ws.controller.initialize();
      ws.controller.setComposeMode(ComposeMode.camera);
      await ws.controller.addPaths(<String>[f1]);
      expect(extractCalls, 0);
      expect(ws.controller.photos.single.isMotionPhoto, isFalse);
      expect(ws.controller.photos.single.motionChecked, isFalse);

      ws.controller.setComposeMode(ComposeMode.collage);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(extractCalls, 1);
      expect(ws.controller.photos.single.isMotionPhoto, isTrue);
      expect(ws.controller.activeCollageHasMotionPhoto, isTrue);

      ws.controller.setComposeMode(ComposeMode.watermark);
      ws.controller.setComposeMode(ComposeMode.collage);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(extractCalls, 1);

      await ws.controller.addPaths(<String>[f2]);
      expect(extractCalls, 2);
      expect(ws.controller.photos.last.isMotionPhoto, isTrue);

      final String videoPath = ws.controller.photos.last.motionPhoto!.videoPath;
      ws.platform.startMotionPreviewResult = MotionPreviewSession(
        textureIds: <String, int>{videoPath: 42},
        sizes: <String, ui.Size>{videoPath: const ui.Size(1080, 1920)},
      );
      expect(ws.controller.activeCollageLiveCount, 2);
      await ws.controller.toggleMotionPreview();
      expect(ws.controller.isMotionPreviewPlaying, isTrue);

      ws.platform.simulateMotionPreviewCompleted();
      expect(ws.controller.isMotionPreviewPlaying, isFalse);
    });

    test('in-flight motion preview priming is aborted cleanly on template switch and photo toggle', () async {
      final TestWorkspace ws = createTestWorkspace(
        prefix: 'gearlab_motion_race_',
        android: true,
        supportsMotionPhoto: true,
      );
      final String f1 = ws.writeJpeg('MVIMG_a.jpg', width: 240, height: 180);
      final String f2 = ws.writeJpeg('MVIMG_b.jpg', width: 240, height: 180);
      _installMotionExtractor(ws.platform, hasAudio: false);

      Completer<MotionPreviewSession> pending = Completer<MotionPreviewSession>();
      ws.platform.onStartMotionPreview = (_, _) => pending.future;

      await ws.controller.initialize();
      ws.controller.setComposeMode(ComposeMode.collage);
      await ws.controller.addPaths(<String>[f1, f2]);

      final Future<void> firstStart = ws.controller.toggleMotionPreview();
      expect(ws.controller.isMotionPreviewActive, isTrue);
      expect(ws.controller.isMotionPreviewPlaying, isFalse);

      ws.controller.setCollageTemplate(CollageTemplate.grid4);
      final String videoPath = ws.controller.photos.first.motionPhoto!.videoPath;
      pending.complete(
        MotionPreviewSession(
          textureIds: <String, int>{videoPath: 101},
          sizes: <String, ui.Size>{videoPath: const ui.Size(1080, 1920)},
        ),
      );
      await firstStart;
      expect(ws.controller.isMotionPreviewPlaying, isFalse);
      expect(ws.controller.isMotionPreviewActive, isFalse);
      expect(ws.platform.stopMotionPreviewCalls, greaterThanOrEqualTo(2));

      final int stopsBeforeToggle = ws.platform.stopMotionPreviewCalls;
      pending = Completer<MotionPreviewSession>();
      final Future<void> secondStart = ws.controller.toggleMotionPreview();
      ws.controller.toggleCollagePhoto(1);
      pending.complete(
        MotionPreviewSession(
          textureIds: <String, int>{videoPath: 102},
          sizes: <String, ui.Size>{videoPath: const ui.Size(1080, 1920)},
        ),
      );
      await secondStart;
      expect(ws.controller.isMotionPreviewPlaying, isFalse);
      expect(
        ws.platform.stopMotionPreviewCalls,
        greaterThanOrEqualTo(stopsBeforeToggle + 2),
      );
    });

    test('MVIMG motion collage avoids filename collisions and cleans up partial files on cancel', () async {
      final Directory tempDir = createTempTestDir('gearlab_motion_export_cleanup_');
      final ui.Image liveImg = await makeSolidImage(320, 240, const Color(0xFFC86450));
      final PhotoItem liveItem = _makeLivePhotoItem(
        dir: tempDir,
        image: liveImg,
        videoName: 'sample.mp4',
        hasAudio: false,
        motionChecked: true,
      );

      final FakeAppPlatform fakePlatform = FakeAppPlatform(
        isAndroid: true,
        isWindows: false,
        usesGallery: false,
        supportsMotionPhoto: true,
        dataDirectory: tempDir.path,
        exportDirectory: tempDir.path,
      );
      bool cancelDuringCompose = false;
      bool cancelled = false;
      fakePlatform.onComposeCollageMotionPhoto = (String coverJpgPath, String outJpgPath) {
        File(outJpgPath).writeAsBytesSync(File(coverJpgPath).readAsBytesSync());
        if (cancelDuringCompose) cancelled = true;
        return true;
      };

      final ExportService exporter = ExportService(fakePlatform);
      try {
        final CollageSettings gridSettings = collageDefaultsFor(CollageTemplate.grid4);
        final ExportResult first = await exporter.exportCollage(
          items: <PhotoItem>[liveItem],
          settings: gridSettings,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        final ExportResult second = await exporter.exportCollage(
          items: <PhotoItem>[liveItem],
          settings: gridSettings,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
          ),
          isCancelled: () => false,
          onProgress: (_) {},
        );
        expect(first.files.length, 1);
        expect(second.files.length, 1);
        expect(second.files.first, isNot(equals(first.files.first)));
        expect(File(first.files.first).existsSync(), isTrue);
        expect(File(second.files.first).existsSync(), isTrue);

        final Set<String> filesBeforeCancel = tempDir
            .listSync()
            .map((FileSystemEntity e) => e.path)
            .toSet();
        cancelDuringCompose = true;
        cancelled = false;
        final ExportResult aborted = await exporter.exportCollage(
          items: <PhotoItem>[liveItem],
          settings: gridSettings,
          options: ExportOptions(
            scope: ExportScope.all,
            width: 1440,
            folder: tempDir.path,
            preserveMotionPhoto: true,
          ),
          isCancelled: () => cancelled,
          onProgress: (_) {},
        );
        expect(aborted.cancelled, isTrue);
        expect(aborted.files, isEmpty);
        expect(
          tempDir.listSync().map((FileSystemEntity e) => e.path).toSet(),
          equals(filesBeforeCancel),
        );
      } finally {
        liveItem.dispose();
      }
    });
  });
}
