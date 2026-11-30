import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/design/theme.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/export_dialog.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapApp(Widget home, {Locale locale = const Locale('zh')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: GlTheme.build(brightness: Brightness.light, touch: false),
    home: Scaffold(body: home),
  );
}

void main() {
  test('chooseExportFolder adopts the picked folder and passes initial dir', () async {
    final FakeAppPlatform fake = FakeAppPlatform();
    fake.pickExportFolderResult = r'D:\Photos\Exports';
    final GearLabController controller = GearLabController(fake)
      ..exportFolder = r'D:\GearLab\exports';
    addTearDown(controller.dispose);

    final bool changed = await controller.chooseExportFolder(
      dialogTitle: 'Choose export folder',
    );

    expect(changed, isTrue);
    expect(controller.exportFolder, r'D:\Photos\Exports');
    expect(fake.lastPickInitialDirectory, r'D:\GearLab\exports');
    expect(fake.lastPickDialogTitle, 'Choose export folder');
  });

  test('chooseExportFolder ignores a cancelled pick', () async {
    final FakeAppPlatform fake = FakeAppPlatform();
    fake.pickExportFolderResult = null;
    final GearLabController controller = GearLabController(fake)
      ..exportFolder = r'D:\GearLab\exports';
    addTearDown(controller.dispose);

    final bool changed = await controller.chooseExportFolder();

    expect(changed, isFalse);
    expect(controller.exportFolder, r'D:\GearLab\exports');
  });

  test('chooseExportFolder is a no-op on gallery platforms', () async {
    final FakeAppPlatform fake = FakeAppPlatform(usesGallery: true);
    fake.pickExportFolderResult = '/should/be/ignored';
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final bool changed = await controller.chooseExportFolder();

    expect(changed, isFalse);
    expect(controller.exportFolder, isEmpty);
  });

  test('openExportFolder opens the folder the export was written to', () async {
    final FakeAppPlatform fake = FakeAppPlatform(supportsOpenFolder: true);
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final bool opened = await controller.openExportFolder(r'D:\Result\Exports');

    expect(opened, isTrue);
    expect(fake.openedFolders, contains(r'D:\Result\Exports'));
  });

  testWidgets('ExportDialog lets Windows users change export folder', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
    )..pickExportFolderResult = r'D:\Custom\Output';
    final GearLabController controller = GearLabController(fake)
      ..exportFolder = r'D:\GearLab\exports';
    addTearDown(controller.dispose);

    ExportOptions? submitted;
    await tester.pumpWidget(
      _wrapApp(
        Builder(
          builder: (BuildContext context) => ElevatedButton(
            onPressed: () async {
              submitted = await showDialog<ExportOptions>(
                context: context,
                builder: (_) => ExportDialog(controller: controller),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text(r'D:\GearLab\exports'), findsOneWidget);
    expect(find.text('更改'), findsOneWidget);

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
  });

  testWidgets('ExportDialog hides folder change on Android gallery platform', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportsOpenFolder: false,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapApp(ExportDialog(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.text('更改'), findsNothing);
    expect(find.text('系统相册 · GearLab'), findsOneWidget);
  });

  testWidgets('ExportResultDialog shows Open Folder button on Windows', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final ExportResult result = ExportResult(
      files: <String>[r'D:\Custom\Output\01.jpg'],
      folder: r'D:\Custom\Output',
      errors: <String>[],
    );

    await tester.pumpWidget(
      _wrapApp(ExportResultDialog(result: result, controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.text('打开文件夹'), findsOneWidget);
    await tester.tap(find.text('打开文件夹'));
    await tester.pumpAndSettle();

    expect(fake.openedFolders, <String>[r'D:\Custom\Output']);
  });

  testWidgets('ExportResultDialog shows SnackBar when opening folder fails', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isWindows: true,
      usesGallery: false,
      supportsOpenFolder: true,
    )..openFolderResult = false;
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final ExportResult result = ExportResult(
      files: <String>[r'D:\Missing\01.jpg'],
      folder: r'D:\Missing',
      errors: <String>[],
    );

    await tester.pumpWidget(
      _wrapApp(ExportResultDialog(result: result, controller: controller)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('打开文件夹'));
    await tester.pumpAndSettle();

    expect(find.text('打开文件夹失败，请手动前往该目录'), findsOneWidget);
  });

  testWidgets('ExportResultDialog hides Open Folder button on Android', (
    WidgetTester tester,
  ) async {
    final FakeAppPlatform fake = FakeAppPlatform(
      isAndroid: true,
      isWindows: false,
      usesGallery: true,
      supportsOpenFolder: false,
    );
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final ExportResult result = ExportResult(
      files: <String>['/cache/01.jpg'],
      folder: 'GearLab',
      errors: <String>[],
      gallerySaved: 1,
    );

    await tester.pumpWidget(
      _wrapApp(ExportResultDialog(result: result, controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.text('打开文件夹'), findsNothing);
  });
}
