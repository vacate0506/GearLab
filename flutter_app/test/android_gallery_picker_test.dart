import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/platform/app_platform.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/android_gallery_picker.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/import_progress_overlay.dart';
import 'package:material_ui/material_ui.dart';

// Valid 1x1 transparent PNG for widget preview tests.
final Uint8List _tinyPngBytes = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  setUp(() {
    AndroidGalleryPicker.resetSessionMemory();
  });

  testWidgets(
    'AndroidGalleryPicker browse mode opens preview with single-import, and select mode supports multi-select, filter menu, and tray',
    (WidgetTester tester) async {
      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: false,
        dataDirectory: '/tmp/data',
        exportDirectory: '/tmp/exports',
      )
        ..inAppGalleryEnabled = true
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
          '101': _tinyPngBytes,
          '102': _tinyPngBytes,
        }
        ..materializedGalleryPaths = const <String>[
          '/tmp/picked/MVIMG_20261207_140846.jpg',
        ];

      List<String>? result;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: GlTheme.build(brightness: Brightness.light, touch: true),
          home: Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await AndroidGalleryPicker.pick(
                        context,
                        platform: fake,
                      );
                    },
                    child: const Text('OPEN'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();

      // Default browse mode: "选择" pill visible, bottom bar hidden.
      expect(find.text('选择'), findsOneWidget);
      expect(find.text('导入 (0)'), findsNothing);

      // Open filter popover menu and switch sort from "添加日期" to "拍摄日期".
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('添加日期'), findsOneWidget);
      expect(find.text('拍摄日期'), findsOneWidget);
      await tester.tap(find.text('拍摄日期'));
      await tester.pumpAndSettle();
      expect(find.text('拍摄日期'), findsNothing);

      // Tap photo in browse mode -> opens clean fullscreen preview with single-import & add-to-selection.
      await tester.tap(find.bySemanticsLabel('DSC_2441.jpg 全屏预览'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('导入这张'), findsOneWidget);
      expect(find.text('加入多选'), findsOneWidget);

      // Tap "加入多选" -> enters selection mode inside preview & selects photo.
      await tester.tap(find.text('加入多选'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Returning to grid keeps selection mode & selected photo; tapping tray removes it.
      expect(find.text('导入 (1)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('1 DSC_2441.jpg 移出已选'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (0)'), findsOneWidget);

      // Open filter popover and check "仅看实况" -> static photo hidden, motion photo remains.
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅看实况'));
      await tester.pumpAndSettle();
      expect(find.text('仅看实况'), findsNothing);
      expect(find.bySemanticsLabel('选择照片 DSC_2441.jpg'), findsNothing);
      expect(
        find.bySemanticsLabel('选择照片 MVIMG_20261207_140846.jpg 实况'),
        findsOneWidget,
      );

      // In selection mode, tapping the tile directly selects it.
      await tester.tap(
        find.bySemanticsLabel('选择照片 MVIMG_20261207_140846.jpg 实况'),
      );
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.text('导入 (1)'));
      await tester.pumpAndSettle();
      expect(result, const <String>['/tmp/picked/MVIMG_20261207_140846.jpg']);
    },
  );

  testWidgets(
    'AndroidGalleryPicker.pick returns null when gallery permission is denied',
    (WidgetTester tester) async {
      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: false,
        dataDirectory: '/tmp/data',
        exportDirectory: '/tmp/exports',
      )
        ..inAppGalleryEnabled = true
        ..galleryPermission = GalleryPermissionState.denied;

      List<String>? result = const <String>['sentinel'];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: GlTheme.build(brightness: Brightness.light, touch: true),
          home: Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await AndroidGalleryPicker.pick(
                        context,
                        platform: fake,
                      );
                    },
                    child: const Text('OPEN'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    },
  );

  testWidgets(
    'AndroidGalleryPicker shows limited-access banner, enforces maxSelection, exits selection mode on Back, and recovers from empty import',
    (WidgetTester tester) async {
      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: false,
        dataDirectory: '/tmp/data',
        exportDirectory: '/tmp/exports',
      )
        ..inAppGalleryEnabled = true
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
          '201': _tinyPngBytes,
          '202': _tinyPngBytes,
        }
        ..materializedGalleryPaths = const <String>[];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: GlTheme.build(brightness: Brightness.dark, touch: true),
          home: AndroidGalleryPicker(
            platform: fake,
            initialPermission: GalleryPermissionState.limited,
            maxSelection: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Inline Android 14+ limited-access banner is immediately visible.
      expect(find.text('仅授权访问部分照片'), findsOneWidget);
      expect(find.text('管理授权'), findsOneWidget);

      // Enter selection mode and verify maxSelection = 1 triggers limit SnackBar.
      await tester.tap(find.text('选择'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('选择照片 IMG_01.jpg'));
      await tester.pumpAndSettle();
      expect(find.text('导入 (1)'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('选择照片 IMG_02.jpg'));
      await tester.pumpAndSettle();
      expect(find.text('最多一次导入 1 张照片'), findsOneWidget);

      // Wait for limit SnackBar to auto-dismiss so it does not cover the bottom Import button.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Import returning empty paths recovers cleanly with error SnackBar instead of locking/popping.
      await tester.tap(find.text('导入 (1)'));
      await tester.pumpAndSettle();
      expect(find.text('导入照片失败，请检查文件格式或访问权限。'), findsOneWidget);
      expect(find.text('导入 (1)'), findsOneWidget);

      // System Back collapses selection mode back to browse mode before popping.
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
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: GlTheme.build(brightness: Brightness.light, touch: true),
          home: Scaffold(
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

      // Fast (<120ms) import never flashes the overlay.
      progress.value = ImportProgress(
        phase: ImportPhase.reading,
        done: 0,
        total: 1,
        currentFile: 'FAST.jpg',
        previewThumb: _tinyPngBytes,
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('正在读取原图'), findsNothing);
      progress.value = null;
      await tester.pumpAndSettle();
      expect(find.text('正在读取原图'), findsNothing);

      // Sustained import fades in after 120ms in Stage 1 (reading).
      progress.value = ImportProgress(
        phase: ImportPhase.reading,
        done: 0,
        total: 9,
        currentFile: 'DSC_2441.jpg',
        previewThumb: _tinyPngBytes,
        hasMotion: true,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('正在读取原图'), findsOneWidget);
      expect(find.text('共 9 张'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);

      // Seamless switch into Stage 2 (processing 4 / 9).
      progress.value = ImportProgress(
        phase: ImportPhase.processing,
        done: 4,
        total: 9,
        currentFile: 'DSC_2441.jpg',
        previewThumb: _tinyPngBytes,
      );
      await tester.pump();
      expect(find.text('正在导入照片'), findsOneWidget);
      expect(find.text('DSC_2441.jpg · 读取 EXIF 信息'), findsOneWidget);
      expect(find.text('4 / 9 张'), findsOneWidget);

      // Tapping Cancel enters cancelling feedback state.
      await tester.tap(find.text('取消'));
      await tester.pump();
      expect(cancelTaps, 1);
      expect(find.text('正在取消导入'), findsOneWidget);
      expect(find.text('正在取消'), findsOneWidget);

      // Clearing progress after minimum dwell hides overlay cleanly.
      await tester.pump(const Duration(milliseconds: 300));
      progress.value = null;
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('正在取消导入'), findsNothing);
    },
  );

  test(
    'GearLabController.importGallerySelection supports cooperative cancel during Stage 1 reading',
    () async {
      final Completer<List<String>> materializeGate = Completer<List<String>>();
      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: false,
        dataDirectory: '/tmp/data',
        exportDirectory: '/tmp/exports',
      )
        ..inAppGalleryEnabled = true
        ..onMaterializeGalleryAssets = (_) => materializeGate.future;

      final GearLabController controller = GearLabController(fake);
      addTearDown(controller.dispose);

      final Future<int> importFuture = controller.importGallerySelection(
        const <GalleryAsset>[
          GalleryAsset(
            id: '301',
            name: 'IMG_01.jpg',
            width: 3000,
            height: 2000,
            size: 2000000,
            dateModified: 1796640000,
            isMotionPhoto: true,
          ),
        ],
        previewThumb: _tinyPngBytes,
      );

      expect(controller.importing, isTrue);
      expect(controller.importProgress.value?.phase, ImportPhase.reading);
      expect(controller.importProgress.value?.hasMotion, isTrue);

      controller.cancelImport();
      expect(controller.importProgress.value?.cancelling, isTrue);
      expect(fake.cancelGalleryMaterializeCalls, 1);

      materializeGate.complete(const <String>[]);
      final int importedCount = await importFuture;
      expect(importedCount, 0);
      expect(controller.lastImportCancelled, isTrue);
      expect(controller.importing, isFalse);
      expect(controller.importProgress.value, isNull);
      expect(controller.photos, isEmpty);
    },
  );
}
