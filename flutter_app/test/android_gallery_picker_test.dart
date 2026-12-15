import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/platform/app_platform.dart';
import 'package:gearlab/presentation/editor/android_gallery_picker.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/import_progress_overlay.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

Widget _pickerTrigger(
  FakeAppPlatform fake,
  ValueChanged<GalleryPickSelection?> onPicked,
) {
  return wrapTestApp(
    touch: true,
    Builder(
      builder: (BuildContext context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              onPicked(
                await AndroidGalleryPicker.pickSelection(context, platform: fake),
              );
            },
            child: const Text('OPEN'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    AndroidGalleryPicker.resetSessionMemory();
  });

  testWidgets(
    'AndroidGalleryPicker browse mode opens preview with single-import, and select mode supports multi-select, filter menu, and tray',
    (WidgetTester tester) async {
      final FakeAppPlatform fake = FakeAppPlatform.android(inAppGalleryEnabled: true)
        ..galleryPermission = GalleryPermissionState.granted
        ..galleryAlbums = const <GalleryAlbum>[
          GalleryAlbum(id: 'cam', name: 'Camera', count: 2),
        ]
        ..galleryAssets = const <GalleryAsset>[
          GalleryAsset(
            id: '101',
            name: 'DSC_2441.jpg',
            width: 4743,
            height: 3162,
            size: 4150478,
            dateModified: 1796640000,
            isMotionPhoto: false,
          ),
          GalleryAsset(
            id: '102',
            name: 'MVIMG_20261207_140846.jpg',
            width: 4096,
            height: 2304,
            size: 5229277,
            dateModified: 1796630000,
            isMotionPhoto: true,
          ),
        ]
        ..galleryThumbnails = <String, Uint8List>{
          '101': tinyPngBytes,
          '102': tinyPngBytes,
        };

      GalleryPickSelection? result;
      await tester.pumpWidget(_pickerTrigger(fake, (GalleryPickSelection? r) => result = r));

      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();

      expect(find.text('选择'), findsOneWidget);
      expect(find.text('导入 (0)'), findsNothing);

      // Sort popover switches from Date Added to Date Taken.
      await tester.tap(find.byIcon(Icons.tune_outlined));
      await tester.pumpAndSettle();
      expect(find.text('添加日期'), findsOneWidget);
      expect(find.text('拍摄日期'), findsOneWidget);
      await tester.tap(find.text('拍摄日期'));
      await tester.pumpAndSettle();
      expect(find.text('拍摄日期'), findsNothing);

      // Browse tap opens fullscreen preview -> "加入多选" enters selection mode.
      await tester.tap(find.bySemanticsLabel('DSC_2441.jpg 全屏预览'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('导入这张'), findsOneWidget);
      await tester.tap(find.text('加入多选'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Returning keeps selection mode; tapping tray removes the selected photo.
      expect(find.text('导入 (1)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('1 DSC_2441.jpg 移出已选'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (0)'), findsOneWidget);

      // Motion-only filter hides static photos and lets user pick the motion photo.
      await tester.tap(find.byIcon(Icons.tune_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅看实况'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('选择照片 DSC_2441.jpg'), findsNothing);
      await tester.tap(
        find.bySemanticsLabel('选择照片 MVIMG_20261207_140846.jpg 实况'),
      );
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.text('导入 (1)'));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.assets.map((GalleryAsset a) => a.id).toList(), const <String>['102']);
    },
  );

  testWidgets(
    'AndroidGalleryPicker returns null on denied permission, shows limited-access banner, enforces maxSelection, and exits selection mode on Back',
    (WidgetTester tester) async {
      final FakeAppPlatform denied = FakeAppPlatform.android(inAppGalleryEnabled: true)
        ..galleryPermission = GalleryPermissionState.denied;
      GalleryPickSelection? result = const GalleryPickSelection(assets: <GalleryAsset>[]);
      await tester.pumpWidget(_pickerTrigger(denied, (GalleryPickSelection? r) => result = r));
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
      expect(result, isNull);

      final FakeAppPlatform limited = FakeAppPlatform.android(inAppGalleryEnabled: true)
        ..galleryPermission = GalleryPermissionState.limited
        ..galleryAlbums = const <GalleryAlbum>[
          GalleryAlbum(id: 'cam', name: 'Camera', count: 2),
        ]
        ..galleryAssets = const <GalleryAsset>[
          GalleryAsset(
            id: '201',
            name: 'IMG_01.jpg',
            width: 3000,
            height: 2000,
            size: 2000000,
            dateModified: 1796640000,
            isMotionPhoto: false,
          ),
          GalleryAsset(
            id: '202',
            name: 'IMG_02.jpg',
            width: 3000,
            height: 2000,
            size: 2000000,
            dateModified: 1796630000,
            isMotionPhoto: false,
          ),
        ]
        ..galleryThumbnails = <String, Uint8List>{
          '201': tinyPngBytes,
          '202': tinyPngBytes,
        };

      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          brightness: Brightness.dark,
          AndroidGalleryPicker(
            platform: limited,
            initialPermission: GalleryPermissionState.limited,
            maxSelection: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('仅授权访问部分照片'), findsOneWidget);
      expect(find.text('管理授权'), findsOneWidget);

      await tester.tap(find.text('选择'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('选择照片 IMG_01.jpg'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('选择照片 IMG_02.jpg'));
      await tester.pumpAndSettle();
      expect(find.text('最多一次导入 1 张照片'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('选择'), findsOneWidget);
      expect(find.text('导入 (1)'), findsNothing);
    },
  );

  testWidgets(
    'ImportProgressOverlay honors anti-flicker delay, transitions across phases, and supports Cancel',
    (WidgetTester tester) async {
      final ValueNotifier<ImportProgress?> progress =
          ValueNotifier<ImportProgress?>(null);
      addTearDown(progress.dispose);
      int cancelTaps = 0;

      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          Scaffold(
            body: Stack(
              children: <Widget>[
                const Center(child: Text('STAGE')),
                Positioned.fill(
                  child: ImportProgressOverlay(
                    progressListenable: progress,
                    onCancel: () {
                      cancelTaps += 1;
                      final ImportProgress? cur = progress.value;
                      if (cur != null) {
                        progress.value = cur.copyWith(cancelling: true);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      progress.value = ImportProgress(
        phase: ImportPhase.reading,
        done: 0,
        total: 1,
        currentFile: 'FAST.jpg',
        previewThumb: tinyPngBytes,
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('正在读取原图'), findsNothing);
      progress.value = null;
      await tester.pumpAndSettle();
      expect(find.text('正在读取原图'), findsNothing);

      progress.value = ImportProgress(
        phase: ImportPhase.reading,
        done: 0,
        total: 9,
        currentFile: 'DSC_2441.jpg',
        previewThumb: tinyPngBytes,
        hasMotion: true,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('正在读取原图'), findsOneWidget);
      expect(find.text('共 9 张'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);

      progress.value = ImportProgress(
        phase: ImportPhase.processing,
        done: 4,
        total: 9,
        currentFile: 'DSC_2441.jpg',
        previewThumb: tinyPngBytes,
      );
      await tester.pump();
      expect(find.text('正在导入照片'), findsOneWidget);
      expect(find.text('DSC_2441.jpg · 读取 EXIF 信息'), findsOneWidget);
      expect(find.text('4 / 9 张'), findsOneWidget);

      await tester.tap(find.text('取消'));
      await tester.pump();
      expect(cancelTaps, 1);
      expect(find.text('正在取消导入'), findsOneWidget);
      expect(find.text('正在取消'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      progress.value = null;
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('正在取消导入'), findsNothing);
    },
  );

  test(
    'GearLabController.importGallerySelection supports cooperative cancel and recovers from empty import',
    () async {
      final Completer<List<String>> materializeGate = Completer<List<String>>();
      final FakeAppPlatform fake = FakeAppPlatform.android(inAppGalleryEnabled: true)
        ..onMaterializeGalleryAssets = (_) => materializeGate.future;

      final GearLabController controller = GearLabController(fake);
      addTearDown(controller.dispose);

      const List<GalleryAsset> assets = <GalleryAsset>[
        GalleryAsset(
          id: '301',
          name: 'IMG_01.jpg',
          width: 3000,
          height: 2000,
          size: 2000000,
          dateModified: 1796640000,
          isMotionPhoto: true,
        ),
      ];

      final Future<int> importFuture = controller.importGallerySelection(
        assets,
        previewThumb: tinyPngBytes,
      );
      expect(controller.importing, isTrue);
      expect(controller.importProgress.value?.phase, ImportPhase.reading);
      expect(controller.importProgress.value?.hasMotion, isTrue);

      controller.cancelImport();
      expect(controller.importProgress.value?.cancelling, isTrue);
      expect(fake.cancelGalleryMaterializeCalls, 1);

      materializeGate.complete(const <String>[]);
      expect(await importFuture, 0);
      expect(controller.lastImportCancelled, isTrue);
      expect(controller.importing, isFalse);
      expect(controller.importProgress.value, isNull);
      expect(controller.photos, isEmpty);

      // Empty materialization without cancellation recovers cleanly.
      fake.onMaterializeGalleryAssets = null;
      fake.materializedGalleryPaths = const <String>[];
      expect(await controller.importGallerySelection(assets), 0);
      expect(controller.lastImportCancelled, isFalse);
      expect(controller.importing, isFalse);
      expect(controller.importProgress.value, isNull);
    },
  );

  testWidgets(
    'AndroidGalleryPicker fullscreen browse bar survives narrow 360dp viewport at 1.5x English text scale',
    (WidgetTester tester) async {
      setViewport(tester, const Size(360, 720));
      final FakeAppPlatform fake = FakeAppPlatform.android(inAppGalleryEnabled: true)
        ..galleryAlbums = const <GalleryAlbum>[
          GalleryAlbum(id: 'cam', name: 'Camera', count: 1),
        ]
        ..galleryAssets = const <GalleryAsset>[
          GalleryAsset(
            id: '401',
            name: 'DSC_401.jpg',
            width: 3000,
            height: 2000,
            size: 2000000,
            dateModified: 1796640000,
            isMotionPhoto: false,
          ),
        ]
        ..galleryThumbnails = <String, Uint8List>{'401': tinyPngBytes};

      await tester.pumpWidget(
        wrapTestApp(
          touch: true,
          locale: const Locale('en'),
          textScaleFactor: 1.5,
          AndroidGalleryPicker(
            platform: fake,
            initialPermission: GalleryPermissionState.granted,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('DSC_401.jpg Preview photo'));
      await tester.pumpAndSettle();
      expect(find.text('Add to selection'), findsOneWidget);
      expect(find.text('Import photo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
