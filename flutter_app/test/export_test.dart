import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/export_naming.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/platform/macos_app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

void main() {
  group('Export naming contract', () {
    test('exportFileStem, safeFilePart, and uniqueExportFileName preserve product contract', () {
      expect(
        exportFileStem(
          index: 0,
          photoName: 'DSC_2441_Gold_200_Portra_Endura3.jpg',
          cameraModel: 'Fujifilm X-M5',
        ),
        'GearLab_01_DSC_2441_Gold_200_Portra_Endura3_FujifilmX-M5',
      );
      expect(
        exportFileStem(index: 9, photoName: 'a.png', cameraModel: 'Lumix S9'),
        'GearLab_10_a_LumixS9',
      );
      expect(safeFilePart('a/b:c*?'), 'a_b_c__');
      expect(safeFilePart('   '), 'photo');
      expect(
        exportFileStem(index: 2, photoName: '', cameraModel: ''),
        'GearLab_03_photo_photo',
      );

      final Set<String> existing = <String>{
        'GearLab_01_a_S9.jpg',
        'GearLab_01_a_S9_2.jpg',
      };
      expect(
        uniqueExportFileName(
          stem: 'GearLab_01_a_S9',
          extension: 'jpg',
          exists: existing.contains,
        ),
        'GearLab_01_a_S9_3.jpg',
      );
    });
  });

  group('Export folder, platform guards, and batch cancellation', () {
    test('chooseExportFolder and openExportFolder honor platform capabilities and cancellations', () async {
      final FakeAppPlatform win = FakeAppPlatform.windows()
        ..pickExportFolderResult = r'D:\Photos\Exports';
      final GearLabController ctrl = GearLabController(win)
        ..exportFolder = r'D:\GearLab\exports';
      addTearDown(ctrl.dispose);

      expect(
        await ctrl.chooseExportFolder(dialogTitle: 'Choose export folder'),
        isTrue,
      );
      expect(ctrl.exportFolder, r'D:\Photos\Exports');
      expect(win.lastPickInitialDirectory, r'D:\GearLab\exports');
      expect(win.lastPickDialogTitle, 'Choose export folder');

      win.pickExportFolderResult = null;
      expect(await ctrl.chooseExportFolder(), isFalse);
      expect(ctrl.exportFolder, r'D:\Photos\Exports');

      expect(await ctrl.openExportFolder(r'D:\Result\Exports'), isTrue);
      expect(win.openedFolders, contains(r'D:\Result\Exports'));

      final FakeAppPlatform android = FakeAppPlatform.android()
        ..pickExportFolderResult = '/should/be/ignored';
      final GearLabController androidCtrl = GearLabController(android);
      addTearDown(androidCtrl.dispose);
      expect(await androidCtrl.chooseExportFolder(), isFalse);
      expect(androidCtrl.exportFolder, isEmpty);
    });

    test('MacosAppPlatform probes writable folders cleanly and rejects unsafe URLs/paths', () async {
      final Directory tmp = createTempTestDir('gearlab_macos_');
      final MacosAppPlatform platform = MacosAppPlatform();
      final String nested = p.join(tmp.path, 'exports', 'nested');

      expect(await platform.canWriteFolder(''), isFalse);
      expect(await platform.canWriteFolder(nested), isTrue);
      expect(Directory(nested).existsSync(), isTrue);
      expect(Directory(nested).listSync(), isEmpty);

      expect(await platform.openFolder(''), isFalse);
      expect(await platform.openFolder('/nonexistent/gearlab/path/xyz'), isFalse);
      expect(await platform.openUrl('file:///etc/passwd'), isFalse);
      expect(await platform.openUrl('javascript:alert(1)'), isFalse);
    });

    test('cancelExport stops a multi-photo export batch cleanly', () async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_cancel_');
      final List<String> paths = <String>[
        for (int i = 0; i < 4; i++)
          ws.writeJpeg(
            'photo_$i.jpg',
            bytes: buildJpegWithExif(width: 120, height: 90),
          ),
      ];
      await ws.controller.addPaths(paths);
      ws.controller.setComposeMode(ComposeMode.watermark);

      void onProgress() {
        if (ws.controller.busy &&
            ws.controller.progress.total == 4 &&
            !ws.controller.exportCancelling) {
          ws.controller.cancelExport();
        }
      }

      ws.controller.exportProgress.addListener(onProgress);
      final ExportResult res = await ws.controller.export(
        ExportOptions(
          scope: ExportScope.all,
          width: 1440,
          format: ExportFormat.jpg,
          quality: 90,
          folder: ws.exportDir,
        ),
      );
      ws.controller.exportProgress.removeListener(onProgress);

      expect(res.cancelled, isTrue);
      expect(res.files.length, lessThan(4));
      expect(ws.controller.busy, isFalse);
      expect(ws.controller.exportCancelling, isFalse);
    });
  });

  group('ExportDialog & ExportResultDialog UI', () {
    testWidgets('ExportDialog changes folder on Windows and hides folder change on Android', (
      WidgetTester tester,
    ) async {
      final FakeAppPlatform win = FakeAppPlatform.windows()
        ..pickExportFolderResult = r'D:\Custom\Output';
      final GearLabController winCtrl = GearLabController(win)
        ..exportFolder = r'D:\GearLab\exports';
      addTearDown(winCtrl.dispose);

      ExportOptions? submitted;
      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () async {
                  submitted = await showDialog<ExportOptions>(
                    context: context,
                    builder: (_) => ExportDialog(controller: winCtrl),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text(r'D:\GearLab\exports'), findsOneWidget);
      await tester.tap(find.text('更改'));
      await tester.pumpAndSettle();
      expect(find.text(r'D:\Custom\Output'), findsOneWidget);

      await tester.tap(find.text('开始导出'));
      await tester.pumpAndSettle();
      expect(submitted, isNotNull);
      expect(submitted!.folder, r'D:\Custom\Output');
      expect(submitted!.width, 2160);
      expect(submitted!.quality, 90);
      expect(submitted!.format, ExportFormat.jpg);

      final GearLabController androidCtrl = GearLabController(
        FakeAppPlatform.android(),
      );
      addTearDown(androidCtrl.dispose);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          Scaffold(body: ExportDialog(controller: androidCtrl)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('更改'), findsNothing);
      expect(find.text('系统相册 · GearLab'), findsOneWidget);
    });

    testWidgets('ExportDialog(executeInline: true) stays in one modal route through completion', (
      WidgetTester tester,
    ) async {
      final TestWorkspace ws = createTestWorkspace(prefix: 'gearlab_inline_');
      final Uint8List jpgBytes = buildJpegWithExif(width: 160, height: 120);
      final String photoPath = ws.writeJpeg('inline.jpg', bytes: jpgBytes);
      final ui.Image? decoded = await tester.runAsync<ui.Image>(
        () => decodeUiImage(jpgBytes),
      );
      ws.controller.exportFolder = ws.exportDir;
      ws.controller.photos.add(
        PhotoItem(
          path: photoPath,
          name: 'inline.jpg',
          image: decoded!,
          style: StyleSettings(mode: ComposeMode.watermark),
          exif: extractPhotoExif(jpgBytes),
        ),
      );
      ws.controller.selectedIndex = 0;

      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => ExportDialog(
                      controller: ws.controller,
                      executeInline: true,
                    ),
                  );
                },
                child: const Text('launch'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('launch'));
      await tester.pumpAndSettle();
      expect(find.text('开始导出'), findsOneWidget);

      await tester.tap(find.text('1440'));
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        // Rapid double-tap on Start Export must be guarded against re-entrancy
        // (never flashing a false "export already in progress" result dialog).
        await tester.tap(find.text('开始导出'));
        await tester.tap(find.text('开始导出'), warnIfMissed: false);
        for (int i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
          if (find.text('导出完成').evaluate().isNotEmpty) break;
        }
      });

      expect(find.text('导出完成'), findsOneWidget);
      expect(find.text('已有导出任务正在进行'), findsNothing);
      expect(find.text('打开文件夹'), findsOneWidget);
    });

    testWidgets('ExportResultDialog handles Open Folder on Windows and Material share/errors on Android', (
      WidgetTester tester,
    ) async {
      final FakeAppPlatform win = FakeAppPlatform.windows();
      final GearLabController winCtrl = GearLabController(win);
      addTearDown(winCtrl.dispose);

      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          Scaffold(
            body: ExportResultDialog(
              controller: winCtrl,
              result: ExportResult(
                files: <String>[r'D:\Custom\Output\01.jpg'],
                folder: r'D:\Custom\Output',
                errors: <String>[],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开文件夹'));
      await tester.pumpAndSettle();
      expect(win.openedFolders, <String>[r'D:\Custom\Output']);

      // Failure to open folder shows inline error text inside the dialog.
      win.openFolderResult = false;
      await tester.tap(find.text('打开文件夹'));
      await tester.pumpAndSettle();
      expect(find.text('打开文件夹失败，请手动前往该目录'), findsOneWidget);

      // Post-export calm GitHub Star invite appears for unstarred users,
      // hides in-place after tap, and persists clicked state so repeat exports
      // never nag again.
      expect(find.text('点 Star'), findsOneWidget);
      await tester.tap(find.text('点 Star'));
      await tester.pumpAndSettle();
      expect(winCtrl.hasClickedGitHubStar, isTrue);
      expect(find.text('点 Star'), findsNothing);

      // Android bottom sheet: stays hidden once user already starred; for a
      // fresh unstarred user, dismissing permanently suppresses future banners.
      final FakeAppPlatform andStarredPlatform = FakeAppPlatform.android(
        supportShare: true,
      );
      final GearLabController andStarredCtrl = GearLabController(
        andStarredPlatform,
      )..markReleasePromptSeen(clickedStar: true);
      addTearDown(andStarredCtrl.dispose);

      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          Scaffold(
            body: ExportResultDialog(
              controller: andStarredCtrl,
              asBottomSheet: true,
              result: ExportResult(
                files: const <String>['/cache/01.jpg'],
                folder: 'GearLab',
                errors: const <String>[],
                gallerySaved: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('点 Star'), findsNothing);

      final FakeAppPlatform andFreshPlatform = FakeAppPlatform.android(
        supportShare: true,
      );
      final GearLabController andFreshCtrl = GearLabController(
        andFreshPlatform,
      );
      addTearDown(andFreshCtrl.dispose);
      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          Scaffold(
            body: ExportResultDialog(
              controller: andFreshCtrl,
              asBottomSheet: true,
              result: ExportResult(
                files: const <String>['/cache/01.jpg'],
                folder: 'GearLab',
                errors: const <String>[],
                gallerySaved: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('点 Star'), findsOneWidget);
      await tester.tap(find.byTooltip('不再提示'));
      await tester.pumpAndSettle();
      expect(andFreshCtrl.hasDismissedExportStarInvite, isTrue);
      expect(find.text('点 Star'), findsNothing);

      // Android error case: hides Open Folder, uses Material share icon (not iOS share), localizes errors.
      final GearLabController androidCtrl = GearLabController(
        FakeAppPlatform.android(supportShare: true),
      );
      addTearDown(androidCtrl.dispose);

      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          Scaffold(
            body: ExportResultDialog(
              controller: androidCtrl,
              result: ExportResult(
                files: const <String>['/cache/01.jpg'],
                folder: 'GearLab',
                errors: const <String>['DSC_01.jpg: gallery save failed'],
                gallerySaved: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('打开文件夹'), findsNothing);
      expect(find.byIcon(Icons.share_outlined), findsOneWidget);
      expect(find.byIcon(Icons.ios_share), findsNothing);
      expect(find.text('DSC_01.jpg: 保存到系统相册失败'), findsOneWidget);
      expect(find.text('部分导出失败'), findsOneWidget);

      // All-failed export uses failure title (never "导出完成"), localizes raw
      // exceptions, summarizes overflow beyond 4 errors, hides Open Folder,
      // and wires the Retry button.
      int retryTaps = 0;
      await tester.pumpWidget(
        wrapTestApp(
          touch: false,
          Scaffold(
            body: ExportResultDialog(
              controller: winCtrl,
              onRetry: () => retryTaps++,
              result: ExportResult(
                files: const <String>[],
                folder: r'D:\Custom\Output',
                errors: const <String>[
                  'IMG_01.jpg: Bad state: synthetic render error',
                  'IMG_02.jpg: TimeoutException after 30s',
                  'IMG_03.jpg: FileSystemException disk full',
                  'IMG_04.jpg: StateError boom',
                  'IMG_05.jpg: StateError fifth',
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('导出失败'), findsOneWidget);
      expect(find.text('导出完成'), findsNothing);
      expect(find.text('打开文件夹'), findsNothing);
      expect(find.textContaining('Bad state'), findsNothing);
      expect(find.text('另有 1 条错误'), findsOneWidget);
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(retryTaps, 1);
    });
  });
}
