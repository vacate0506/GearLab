import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

void main() {
  group('WorkspaceStore serialization', () {
    test('styleToJson and styleFromJson round-trip all modes and clamp values', () {
      final StyleSettings original = StyleSettings(
        mode: ComposeMode.watermark,
        cameraId: 'nikon-z5ii',
        cameraScale: 0.62,
        showTitle: false,
        title: 'My Camera',
        subtitle: '35mm f/1.8',
        screenFit: ScreenFitMode.fit,
        screenGlare: true,
        topColor: const Color(0xFF1A1C1E),
        watermark: WatermarkSettings(
          bgStyle: WatermarkBgStyle.solid,
          bgColor: const Color(0xFFF5F2EC),
          bgBlur: 0.65,
          aspect: WatermarkAspect.r4x5,
          photoWidthRatio: 0.84,
          showRadius: false,
          cornerRadius: 3.2,
          showShadow: false,
          shadowBlur: 4.5,
          fieldOrder: const <WatermarkField>[
            WatermarkField.params,
            WatermarkField.model,
            WatermarkField.custom,
            WatermarkField.lens,
            WatermarkField.date,
          ],
          enabledFields: const <WatermarkField>{
            WatermarkField.params,
            WatermarkField.custom,
          },
          customText: 'Shot in Kyoto',
          textColor: const Color(0xFFC9A96E),
          use35mmFocal: false,
          textScale: 1.2,
          bold: false,
          italic: true,
        ),
        collage: CollageSettings(
          template: CollageTemplate.grid9Numbered,
          aspect: CollageAspect.r3x4,
          bgColor: const Color(0xFFFAF7F2),
          outerPadding: 0.06,
          spacing: 0.02,
          cornerRadius: 0.03,
          preferredOuterPadding: 0.025,
          preferredSpacing: 0.01,
          preferredCornerRadius: 0.015,
          preferredBgColor: const Color(0xFF141416),
          showHeader: true,
          headerTitle: 'AUTUMN',
          showNumbers: true,
          showBeforeAfterLabels: true,
        ),
      );

      final Map<String, dynamic> encoded = WorkspaceStore.styleToJson(original);
      final StyleSettings restored = WorkspaceStore.styleFromJson(encoded);

      expect(restored.mode, ComposeMode.watermark);
      expect(restored.cameraId, 'nikon-z5ii');
      expect(restored.cameraScale, closeTo(0.62, 0.001));
      expect(restored.showTitle, isFalse);
      expect(restored.title, 'My Camera');
      expect(restored.subtitle, '35mm f/1.8');
      expect(restored.screenFit, ScreenFitMode.fit);
      expect(restored.screenGlare, isTrue);
      expect(restored.topColor, const Color(0xFF1A1C1E));

      expect(restored.watermark.bgStyle, WatermarkBgStyle.solid);
      expect(restored.watermark.bgColor, const Color(0xFFF5F2EC));
      expect(restored.watermark.aspect, WatermarkAspect.r4x5);
      expect(restored.watermark.fieldOrder.first, WatermarkField.params);
      expect(restored.watermark.enabledFields, <WatermarkField>{
        WatermarkField.params,
        WatermarkField.custom,
      });
      expect(restored.watermark.customText, 'Shot in Kyoto');
      expect(restored.watermark.textColor, const Color(0xFFC9A96E));
      expect(restored.watermark.use35mmFocal, isFalse);
      expect(restored.watermark.bold, isFalse);
      expect(restored.watermark.italic, isTrue);

      expect(restored.collage.template, CollageTemplate.grid9Numbered);
      expect(restored.collage.aspect, CollageAspect.r3x4);
      expect(restored.collage.showHeader, isTrue);
      expect(restored.collage.headerTitle, 'AUTUMN');
      expect(restored.collage.showNumbers, isTrue);
      expect(restored.collage.showBeforeAfterLabels, isTrue);
      expect(restored.collage.preferredOuterPadding, closeTo(0.025, 0.0001));
      expect(restored.collage.preferredSpacing, closeTo(0.01, 0.0001));
      expect(restored.collage.preferredCornerRadius, closeTo(0.015, 0.0001));
      expect(restored.collage.preferredBgColor, const Color(0xFF141416));
    });

    test('migrates legacy grid9Dark template and clamps out-of-range fields', () {
      final StyleSettings restored = WorkspaceStore.styleFromJson(
        <String, dynamic>{
          'cameraId': 'non-existent-body',
          'cameraScale': 9.9,
          'collage': <String, dynamic>{
            'template': 'grid9Dark',
            'outerPadding': -1.0,
            'spacing': 5.0,
            'preferredOuterPadding': 9.0,
            'preferredSpacing': -0.5,
            'preferredCornerRadius': 3.0,
          },
        },
      );
      expect(restored.cameraId, CameraCatalog.all.first.id);
      expect(restored.cameraScale, 0.72);
      expect(restored.collage.template, CollageTemplate.grid9);
      expect(restored.collage.outerPadding, 0.0);
      expect(restored.collage.spacing, 0.06);
      expect(restored.collage.preferredOuterPadding, 0.14);
      expect(restored.collage.preferredSpacing, 0.0);
      expect(restored.collage.preferredCornerRadius, 0.08);
    });

    test('cameraIdsFrom keeps only known unique IDs', () {
      final List<String> ids = WorkspaceStore.cameraIdsFrom(<dynamic>[
        'nikon-z5ii',
        'unknown-camera',
        'nikon-z5ii',
        42,
        'leica-m6-film',
      ]);
      expect(ids, <String>['nikon-z5ii', 'leica-m6-film']);
    });

    test('readState and writeState persist atomically to disk', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_store_');
      try {
        final FakeAppPlatform fake = FakeAppPlatform(
          dataDirectory: tmp.path,
          exportDirectory: tmp.path,
        );
        final WorkspaceStore store = WorkspaceStore(fake);
        expect(await store.readState(), isNull);

        await store.writeState(
          () => <String, dynamic>{'version': 2, 'exportWidth': 4096},
        );
        final Map<String, dynamic>? loaded = await store.readState();
        expect(loaded, isNotNull);
        expect(loaded!['version'], 2);
        expect(loaded['exportWidth'], 4096);
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('cleanupOrphanPhotos deletes stale unreferenced managed files only', () async {
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_orphan_');
      try {
        final FakeAppPlatform fake = FakeAppPlatform(
          dataDirectory: tmp.path,
          exportDirectory: tmp.path,
        );
        final WorkspaceStore store = WorkspaceStore(fake);
        await store.readState();

        final Directory photosDir = Directory(p.join(tmp.path, 'photos'))
          ..createSync(recursive: true);
        final File activeFile = File(p.join(photosDir.path, 'active.jpg'))
          ..writeAsBytesSync(<int>[1, 2, 3]);
        final File orphanFile = File(p.join(photosDir.path, 'orphan.jpg'))
          ..writeAsBytesSync(<int>[4, 5, 6]);

        final int removed = await store.cleanupOrphanPhotos(
          <String>{activeFile.path},
          minAge: Duration.zero,
        );
        expect(removed, 1);
        expect(activeFile.existsSync(), isTrue);
        expect(orphanFile.existsSync(), isFalse);
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('stage LRU cache bounds resident high-res textures on Android', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_lru_');
      try {
        final img.Image raw = img.Image(width: 640, height: 480);
        img.fill(raw, color: img.ColorRgb8(120, 160, 200));
        final Uint8List jpgBytes = Uint8List.fromList(img.encodeJpg(raw));

        final List<String> paths = <String>[];
        for (int i = 0; i < 8; i++) {
          final File f = File(p.join(tmp.path, 'big_$i.jpg'))
            ..writeAsBytesSync(jpgBytes);
          paths.add(f.path);
        }

        final FakeAppPlatform androidFake = FakeAppPlatform(
          isAndroid: true,
          isWindows: false,
          usesGallery: true,
          dataDirectory: p.join(tmp.path, 'data'),
          exportDirectory: p.join(tmp.path, 'exports'),
        );
        final GearLabController ctrl = GearLabController(androidFake);
        await ctrl.initialize();
        await ctrl.addPaths(paths);

        expect(ctrl.photos.length, 8);
        expect(ctrl.photos.first.sourceWidth, 640);
        expect(ctrl.photos.first.sourceHeight, 480);
        expect(ctrl.photos.first.previewThumbnail.width, lessThanOrEqualTo(320));
        expect(ctrl.photos.first.hasStageImage, isTrue);

        // Selecting all 8 photos one by one keeps resident stage textures <= 6.
        for (int i = 0; i < ctrl.photos.length; i++) {
          ctrl.selectPhoto(i);
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
        expect(ctrl.residentStageImageCount, lessThanOrEqualTo(6));
        expect(ctrl.selectedPhoto!.hasStageImage, isTrue);
        ctrl.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });

    test('folder import includes .webp and flushStateSync saves pending edits immediately', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final Directory tmp = Directory.systemTemp.createTempSync('gearlab_flush_');
      try {
        final Directory inputDir = Directory(p.join(tmp.path, 'album'))
          ..createSync(recursive: true);
        final Uint8List webpBytes = File(
          'assets/cameras/ricoh-gr4.webp',
        ).readAsBytesSync();
        File(p.join(inputDir.path, 'sample.webp')).writeAsBytesSync(webpBytes);

        final FakeAppPlatform fake = FakeAppPlatform(
          dataDirectory: p.join(tmp.path, 'data'),
          exportDirectory: p.join(tmp.path, 'exports'),
        );
        final GearLabController ctrl = GearLabController(fake);
        await ctrl.initialize();
        final int imported = await ctrl.addPaths(<String>[inputDir.path]);
        expect(imported, 1);
        expect(ctrl.photos.single.managed, isTrue);

        ctrl.setTitle('FLUSHED TITLE');
        ctrl.flushStateSync();
        ctrl.dispose();

        final GearLabController restored = GearLabController(fake);
        await restored.initialize();
        expect(restored.currentStyle.title, 'FLUSHED TITLE');
        expect(restored.photos.length, 1);
        restored.dispose();
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });
  });
}
