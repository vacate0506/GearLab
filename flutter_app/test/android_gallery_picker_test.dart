import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/platform/app_platform.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/android_gallery_picker.dart';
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
      await tester.tap(find.bySemanticsLabel('1 DSC_2441.jpg'));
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
        find.bySemanticsLabel('选择照片 MVIMG_20261207_140846.jpg'),
        findsOneWidget,
      );

      // In selection mode, tapping the tile directly selects it.
      await tester.tap(
        find.bySemanticsLabel('选择照片 MVIMG_20261207_140846.jpg'),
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
}
