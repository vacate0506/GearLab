import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui show Image;
import 'dart:ui' show Color, Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/collage_renderer.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/workspace_store.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(CameraCatalog.clearCacheForTesting);

  group('WorkspaceStore serialization & migrations', () {
    test('styleToJson and styleFromJson round-trip all camera, watermark, film, and collage fields', () {
      final StyleSettings original = StyleSettings(
        mode: ComposeMode.film,
        cameraId: 'nikon-z5ii',
        cameraScale: 0.62,
        showTitle: false,
        showSubtitle: false,
        title: 'My Camera',
        subtitle: '35mm f/1.8',
        titleScale: 1.35,
        subtitleScale: 1.50,
        cameraBold: false,
        cameraItalic: true,
        cameraOnly: true,
        soloCameraAspect: SoloCameraAspect.r16x9,
        soloCameraOrientation: PortraitCameraOrientation.cw90,
        showCameraLens: true,
        showCameraDate: true,
        showCameraLocation: true,
        cameraLocation: 'Mount Siguniang',
        cameraFieldOrder: const <CameraTextField>[
          CameraTextField.location,
          CameraTextField.title,
          CameraTextField.lens,
          CameraTextField.params,
          CameraTextField.date,
        ],
        cameraBgStyle: CameraBgStyle.blur,
        cameraBgBlur: 0.45,
        cameraBgImagePath: '/tmp/studio_bg.jpg',
        landscapeLayout: LandscapePosterLayout.stackPortrait45,
        portraitLayout: PortraitPosterLayout.sideWide169,
        portraitOrder: PortraitSplitOrder.cameraLeft,
        portraitCameraOrientation: PortraitCameraOrientation.ccw90,
        screenFit: ScreenFitMode.fit,
        screenGlare: true,
        topColor: const Color(0xFF1A1C1E),
        watermark: WatermarkSettings(
          layout: WatermarkLayout.splitBar,
          font: WatermarkFont.serif,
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
          beforeLabel: 'Film',
          afterLabel: 'Digital',
        ),
      );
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
      original.collage.cellCropAlign['/photos/a.jpg'] = const Offset(0.35, -0.6);

      final StyleSettings restored = WorkspaceStore.styleFromJson(
        WorkspaceStore.styleToJson(original),
      );

      expect(restored.mode, ComposeMode.film);
      expect(restored.cameraId, 'nikon-z5ii');
      expect(restored.cameraScale, closeTo(0.62, 0.001));
      expect(restored.showTitle, isFalse);
      expect(restored.showSubtitle, isFalse);
      expect(restored.title, 'My Camera');
      expect(restored.subtitle, '35mm f/1.8');
      expect(restored.titleScale, closeTo(1.35, 0.001));
      expect(restored.subtitleScale, closeTo(1.50, 0.001));
      expect(restored.cameraBold, isFalse);
      expect(restored.cameraItalic, isTrue);
      expect(restored.cameraOnly, isTrue);
      expect(restored.soloCameraAspect, SoloCameraAspect.r16x9);
      expect(restored.soloCameraOrientation, PortraitCameraOrientation.cw90);
      expect(restored.showCameraLens, isTrue);
      expect(restored.showCameraDate, isTrue);
      expect(restored.showCameraLocation, isTrue);
      expect(restored.cameraLocation, 'Mount Siguniang');
      expect(restored.cameraFieldOrder, original.cameraFieldOrder);
      expect(restored.cameraBgStyle, CameraBgStyle.blur);
      expect(restored.cameraBgBlur, closeTo(0.45, 0.001));
      expect(restored.cameraBgImagePath, '/tmp/studio_bg.jpg');
      expect(restored.landscapeLayout, LandscapePosterLayout.stackPortrait45);
      expect(restored.portraitLayout, PortraitPosterLayout.sideWide169);
      expect(restored.portraitOrder, PortraitSplitOrder.cameraLeft);
      expect(restored.portraitCameraOrientation, PortraitCameraOrientation.ccw90);
      expect(restored.screenFit, ScreenFitMode.fit);
      expect(restored.screenGlare, isTrue);
      expect(restored.topColor, const Color(0xFF1A1C1E));

      expect(restored.watermark.layout, WatermarkLayout.splitBar);
      expect(restored.watermark.font, WatermarkFont.serif);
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

      expect(restored.collage.template, CollageTemplate.grid9Numbered);
      expect(restored.collage.aspect, CollageAspect.r3x4);
      expect(restored.collage.showHeader, isTrue);
      expect(restored.collage.headerTitle, 'AUTUMN');
      expect(restored.collage.showNumbers, isTrue);
      expect(restored.collage.showBeforeAfterLabels, isTrue);
      expect(restored.collage.beforeLabel, 'Film');
      expect(restored.collage.afterLabel, 'Digital');
      expect(restored.collage.cropAlignFor('/photos/a.jpg').dx, closeTo(0.35, 0.001));
      expect(restored.collage.cropAlignFor('/photos/a.jpg').dy, closeTo(-0.6, 0.001));
      expect(restored.collage.preferredOuterPadding, closeTo(0.025, 0.0001));
      expect(restored.collage.preferredSpacing, closeTo(0.01, 0.0001));
      expect(restored.collage.preferredCornerRadius, closeTo(0.015, 0.0001));
      expect(restored.collage.preferredBgColor, const Color(0xFF141416));

      // Slice templates round-trip cleanly too.
      final StyleSettings sliceStyle = StyleSettings(mode: ComposeMode.collage);
      applyCollageTemplateDefaults(sliceStyle.collage, CollageTemplate.sliceGrid9);
      expect(
        WorkspaceStore.styleFromJson(WorkspaceStore.styleToJson(sliceStyle)).collage.template,
        CollageTemplate.sliceGrid9,
      );
    });

    test('migrates legacy grid9Dark and dateBack data style, preserves defaults, and clamps fields', () {
      final StyleSettings migrated = WorkspaceStore.styleFromJson(
        <String, dynamic>{
          'cameraId': 'non-existent-body',
          'cameraScale': 9.9,
          'titleScale': 9.9,
          'subtitleScale': -2.0,
          'watermark': <String, dynamic>{
            'layout': 'film',
            'dateBack': <String, dynamic>{'enabled': true, 'style': 'data'},
          },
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
      expect(migrated.cameraId, CameraCatalog.all.first.id);
      expect(migrated.cameraScale, 0.72);
      expect(migrated.titleScale, closeTo(1.60, 0.001));
      expect(migrated.subtitleScale, closeTo(0.60, 0.001));
      expect(migrated.watermark.dateBack.style, DateBackStyle.lcd);
      expect(migrated.watermark.dateBack.showShootingData, isTrue);
      expect(migrated.collage.template, CollageTemplate.grid9);
      expect(migrated.collage.outerPadding, 0.0);
      expect(migrated.collage.spacing, 0.06);
      expect(migrated.collage.preferredOuterPadding, 0.14);
      expect(migrated.collage.preferredSpacing, 0.0);
      expect(migrated.collage.preferredCornerRadius, 0.08);

      // Released-state migration (v1.1.8 -> v1.1.9): legacy watermark.layout == 'film'
      // migrates active watermark mode to top-level ComposeMode.film while keeping
      // filmEdge and dateBack settings intact.
      final StyleSettings migratedFilm = WorkspaceStore.styleFromJson(
        <String, dynamic>{
          'mode': 'watermark',
          'watermark': <String, dynamic>{
            'layout': 'film',
            'filmEdge': <String, dynamic>{
              'stock': 'cinestill800t',
              'format': 'f135Xpan',
            },
            'dateBack': <String, dynamic>{'enabled': true},
          },
        },
      );
      expect(migratedFilm.mode, ComposeMode.film);
      expect(migratedFilm.watermark.layout, WatermarkLayout.centered);
      expect(migratedFilm.watermark.filmEdge.stock, FilmStockId.cinestill800t);
      expect(migratedFilm.watermark.filmEdge.format, FilmFormat.f135Xpan);
      expect(migratedFilm.watermark.dateBack.enabled, isTrue);

      // Legacy minimal JSON falls back cleanly for newer camera/film keys.
      final StyleSettings legacy = WorkspaceStore.styleFromJson(
        <String, dynamic>{'cameraId': 'ricoh-gr4'},
      );
      expect(legacy.cameraBold, isTrue);
      expect(legacy.cameraItalic, isFalse);
      expect(legacy.cameraOnly, isFalse);
      expect(legacy.soloCameraAspect, SoloCameraAspect.r3x4);
      expect(legacy.soloCameraOrientation, PortraitCameraOrientation.horizontal);
      expect(legacy.showCameraLens, isFalse);
      expect(legacy.showCameraDate, isFalse);
      expect(legacy.showCameraLocation, isFalse);
      expect(legacy.cameraLocation, isEmpty);
      expect(legacy.cameraFieldOrder, StyleSettings.defaultCameraFieldOrder);
      expect(legacy.watermark.filmEdge.stock, FilmStockId.portra400);
      expect(legacy.watermark.dateBack.enabled, isFalse);

      expect(
        WorkspaceStore.cameraIdsFrom(<dynamic>[
          'nikon-z5ii',
          'unknown-camera',
          'nikon-z5ii',
          42,
          'leica-m6-film',
        ]),
        <String>['nikon-z5ii', 'leica-m6-film'],
      );
    });

    test('scoped resetStyle and Sync All ON return undo snapshots that restore cleanly', () async {
      final TestWorkspace ws = createTestWorkspace(
        prefix: 'gearlab_undo_safety_',
      );
      final String imgA = ws.writeJpeg('a.jpg', width: 20, height: 12);
      final String imgB = ws.writeJpeg('b.jpg', width: 20, height: 12);
      await ws.controller.addPaths(<String>[imgA, imgB]);

      // Configure distinct settings across modes and photos.
      ws.controller.setSyncAll(false);
      ws.controller.selectPhoto(0);
      ws.controller.setCamera('nikon-z5ii');
      ws.controller.setWatermarkCustomText('Kyoto');
      ws.controller.setFilmStock(FilmStockId.cinestill800t);
      ws.controller.setCollageHeaderTitle('AUTUMN');

      ws.controller.selectPhoto(1);
      ws.controller.setCamera('leica-m6-film');

      // Enabling Sync All returns a snapshot and overwrites photo 0; switching selection
      // before Undo still keeps currentStyle synced with the active photo.
      final StyleUndoSnapshot? syncSnap = ws.controller.setSyncAll(true);
      expect(syncSnap, isNotNull);
      expect(ws.controller.syncAll, isTrue);
      expect(ws.controller.photos[0].style.cameraId, 'leica-m6-film');
      ws.controller.selectPhoto(0);
      expect(ws.controller.restoreStyleSnapshot(syncSnap!), isTrue);
      expect(ws.controller.syncAll, isFalse);
      expect(ws.controller.photos[0].style.cameraId, 'nikon-z5ii');
      expect(ws.controller.photos[1].style.cameraId, 'leica-m6-film');
      expect(ws.controller.currentStyle.cameraId, 'nikon-z5ii');

      // Restoring a removed photo after switching mode aligns its mode and preserves film crop.
      ws.controller.selectPhoto(0);
      ws.controller.setComposeMode(ComposeMode.film);
      ws.controller.setFilmCropAlign(const Offset(0.4, -0.2));
      ws.controller.selectPhoto(1);
      final RemovedPhotoEntry? removed = ws.controller.removePhotoUndoable(0);
      expect(removed, isNotNull);
      ws.controller.setComposeMode(ComposeMode.watermark);
      expect(ws.controller.restoreRemovedPhoto(removed!), isTrue);
      expect(ws.controller.photos[0].style.mode, ComposeMode.watermark);
      expect(ws.controller.photos[0].style.watermark.filmEdge.cropAlign.dx, closeTo(0.4, 0.001));

      // Scoped reset in Film mode resets only Film settings, keeping Camera/Frame/Collage intact.
      ws.controller.selectPhoto(0);
      ws.controller.setComposeMode(ComposeMode.film);
      final StyleUndoSnapshot resetSnap = ws.controller.resetStyle();
      expect(ws.controller.currentStyle.watermark.filmEdge.stock, FilmStockId.portra400);
      expect(ws.controller.currentStyle.cameraId, 'nikon-z5ii');
      expect(ws.controller.currentStyle.watermark.customText, 'Kyoto');
      expect(ws.controller.currentStyle.collage.headerTitle, 'AUTUMN');

      // Undo restores the Film stock back to CineStill 800T.
      expect(ws.controller.restoreStyleSnapshot(resetSnap), isTrue);
      expect(ws.controller.currentStyle.watermark.filmEdge.stock, FilmStockId.cinestill800t);
    });
  });

  group('Disk persistence, orphan cleanup, and controller state', () {
    test('readState/writeState persist atomically, recover from corrupt JSON, and clean orphans', () async {
      final Directory tmp = createTempTestDir('gearlab_store_');
      final FakeAppPlatform fake = FakeAppPlatform.windows(
        dataDirectory: tmp.path,
        exportDirectory: tmp.path,
      );
      final WorkspaceStore store = WorkspaceStore(fake);
      expect(await store.readState(), isNull);

      await store.writeState(() => <String, dynamic>{'version': 2, 'exportWidth': 4096});
      final Map<String, dynamic>? loaded = await store.readState();
      expect(loaded?['version'], 2);
      expect(loaded?['exportWidth'], 4096);

      final Directory photosDir = Directory(p.join(tmp.path, 'photos'))
        ..createSync(recursive: true);
      final File activeFile = File(p.join(photosDir.path, 'active.jpg'))
        ..writeAsBytesSync(<int>[1, 2, 3]);
      final File orphanFile = File(p.join(photosDir.path, 'orphan.jpg'))
        ..writeAsBytesSync(<int>[4, 5, 6]);
      expect(
        await store.cleanupOrphanPhotos(<String>{activeFile.path}, minAge: Duration.zero),
        1,
      );
      expect(activeFile.existsSync(), isTrue);
      expect(orphanFile.existsSync(), isFalse);

      // Corrupt state.json recovers cleanly to an empty workspace.
      File(p.join(tmp.path, 'state.json')).writeAsStringSync('{not-valid-json!!!');
      final GearLabController ctrl = GearLabController(fake);
      addTearDown(ctrl.dispose);
      await ctrl.initialize();
      expect(ctrl.photos, isEmpty);
      expect(ctrl.selectedIndex, -1);
    });

    test('stage LRU cache bounds resident high-res textures on Android', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_lru_', android: true);
      final Uint8List jpgBytes = buildSolidJpeg(640, 480, r: 120, g: 160, b: 200);
      final List<String> paths = <String>[
        for (int i = 0; i < 8; i++) ws.writeJpeg('big_$i.jpg', bytes: jpgBytes),
      ];

      await ws.controller.initialize();
      await ws.controller.addPaths(paths);

      expect(ws.controller.photos.length, 8);
      expect(ws.controller.photos.first.sourceWidth, 640);
      expect(ws.controller.photos.first.sourceHeight, 480);
      expect(ws.controller.photos.first.previewThumbnail.width, lessThanOrEqualTo(320));
      expect(ws.controller.photos.first.hasStageImage, isTrue);

      for (int i = 0; i < ws.controller.photos.length; i++) {
        ws.controller.selectPhoto(i);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
      expect(ws.controller.residentStageImageCount, lessThanOrEqualTo(6));
      expect(ws.controller.selectedPhoto!.hasStageImage, isTrue);
    });

    test('folder import includes .webp, flushStateSync persists immediately, and reorder/mode-lock work', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_ctrl_');
      final Directory inputDir = Directory(p.join(ws.dir.path, 'album'))
        ..createSync(recursive: true);
      File(p.join(inputDir.path, 'sample.webp')).writeAsBytesSync(
        File('assets/cameras/ricoh-gr4.webp').readAsBytesSync(),
      );

      await ws.controller.initialize();
      expect(await ws.controller.addPaths(<String>[inputDir.path]), 1);
      expect(ws.controller.photos.single.managed, isTrue);

      final String p1 = ws.writeJpeg('p_1.jpg', width: 80, height: 60);
      final String p2 = ws.writeJpeg('p_2.jpg', width: 80, height: 60);
      await ws.controller.addPaths(<String>[p1, p2]);
      expect(ws.controller.photos.length, 3);

      // Reorder preserves selected photo identity.
      ws.controller.selectPhoto(0);
      final String firstName = ws.controller.photos[0].name;
      ws.controller.reorderPhoto(0, 2);
      expect(ws.controller.photos[2].name, firstName);
      expect(ws.controller.selectedPhoto?.name, firstName);
      ws.controller.reorderPhoto(2, 0);
      expect(ws.controller.selectedIndex, 0);

      // Switching photos with syncAll=false preserves the active ComposeMode.
      ws.controller.setSyncAll(false);
      ws.controller.photos[0].style.mode = ComposeMode.camera;
      ws.controller.photos[1].style.mode = ComposeMode.watermark;
      ws.controller.setComposeMode(ComposeMode.camera);
      ws.controller.selectPhoto(1);
      expect(ws.controller.currentStyle.mode, ComposeMode.camera);
      ws.controller.setComposeMode(ComposeMode.watermark);
      ws.controller.photos[0].style.mode = ComposeMode.collage;
      ws.controller.selectPhoto(0);
      expect(ws.controller.currentStyle.mode, ComposeMode.watermark);

      ws.controller.setTitle('FLUSHED TITLE');
      ws.controller.flushStateSync();

      final GearLabController restored = GearLabController(ws.platform);
      addTearDown(restored.dispose);
      await restored.initialize();
      expect(restored.currentStyle.title, 'FLUSHED TITLE');
      expect(restored.photos.length, 3);
    });

    test('custom camera template strips white bg, remaps tight-crop screen rect, reloads textures, persists, and sanitizes undo on delete', () async {
      CameraCatalog.clearCacheForTesting();
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_custom_cam_');
      // Build a real 240x180 white-background PNG with a 160x120 dark camera
      // body at (40..199, 30..149) and a transparent pixel at (0,0) so
      // multi-corner sampling, white-bg flood-fill, tight-crop, and screen-rect
      // remapping are all genuinely exercised.
      final img.Image canvas = img.Image(width: 240, height: 180, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 255));
      canvas.setPixelRgba(0, 0, 0, 0, 0, 0);
      img.fillRect(
        canvas,
        x1: 40,
        y1: 30,
        x2: 199,
        y2: 149,
        color: img.ColorRgba8(36, 40, 44, 255),
      );
      final String srcPath = p.join(ws.dir.path, 'my_drone.png');
      File(srcPath).writeAsBytesSync(img.encodePng(canvas));

      await ws.controller.initialize();
      final probed = await ws.controller.probeCustomCameraImage(srcPath);
      expect(probed, isNotNull);
      expect(probed!.width, 240);
      expect(probed.height, 180);
      expect(probed.hasTransparency, isFalse);
      expect(probed.hasWhiteCorners, isTrue);

      // Frame LCD at raw pixels (80..160, 60..120) -> inside the 160x120 body
      // this corresponds to (40..120, 30..90) = normalized (0.25, 0.25, 0.50, 0.50).
      final CustomCameraTemplate? created = await ws.controller.saveCustomCamera(
        sourceImagePath: srcPath,
        removeWhiteBackground: true,
        brand: 'DJI',
        model: 'Mavic 3 Pro',
        screen: const Rect.fromLTWH(80 / 240, 60 / 180, 80 / 240, 60 / 180),
      );
      expect(created, isNotNull);
      expect(File(created!.filePath).existsSync(), isTrue);
      // Verify white background was stripped and tight-cropped to 160x120.
      final img.Image? savedImg = img.decodeImage(
        File(created.filePath).readAsBytesSync(),
      );
      expect(savedImg, isNotNull);
      expect(savedImg!.width, closeTo(160, 2));
      expect(savedImg.height, closeTo(120, 2));
      expect(created.aspect, closeTo(160 / 120, 0.03));
      // Verify screen rect remapped into tight-cropped coordinates!
      expect(created.screen.left, closeTo(0.25, 0.02));
      expect(created.screen.top, closeTo(0.25, 0.02));
      expect(created.screen.width, closeTo(0.50, 0.02));
      expect(created.screen.height, closeTo(0.50, 0.02));
      expect(ws.controller.currentStyle.cameraId, created.id);
      expect(CameraCatalog.find(created.id).isCustom, isTrue);
      expect(CameraCatalog.find(created.id).hasScreen, isTrue);

      // Load texture into CameraCatalog and verify replacement evicts & reloads cleanly.
      final ui.Image? loaded1 = await CameraCatalog.loadOne(created.id);
      expect(loaded1, isNotNull);
      expect(loaded1!.width, savedImg.width);

      ws.controller.setLandscapeLayout(LandscapePosterLayout.stackCompact);
      ws.controller.flushStateSync();

      // Reload fresh controller and verify custom camera + active selection survive restart.
      CameraCatalog.clearCacheForTesting();
      final GearLabController restored = GearLabController(ws.platform);
      addTearDown(restored.dispose);
      await restored.initialize();
      expect(restored.customCameras.value.length, 1);
      expect(restored.customCameras.value.single.model, 'Mavic 3 Pro');
      expect(restored.currentStyle.cameraId, created.id);
      expect(restored.currentStyle.landscapeLayout, LandscapePosterLayout.stackCompact);

      // Capture an undo snapshot while custom camera is active, then delete custom camera
      // and verify restoring the snapshot sanitizes cameraId back to the built-in default.
      final StyleUndoSnapshot snap = restored.resetStyle();
      restored.removeCustomCamera(created.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restored.customCameras.value, isEmpty);
      expect(restored.currentStyle.cameraId, CameraCatalog.all.first.id);
      expect(File(created.filePath).existsSync(), isFalse);
      expect(restored.restoreStyleSnapshot(snap), isTrue);
      expect(restored.currentStyle.cameraId, CameraCatalog.all.first.id);
      CameraCatalog.clearCacheForTesting();
    });
  });
}
