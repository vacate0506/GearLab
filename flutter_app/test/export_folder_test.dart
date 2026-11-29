import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/platform/fake_app_platform.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';

void main() {
  test('chooseExportFolder adopts the picked folder', () async {
    final FakeAppPlatform fake = FakeAppPlatform();
    fake.pickExportFolderResult = '/picked/exports';
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final bool changed = await controller.chooseExportFolder();

    expect(changed, isTrue);
    expect(controller.exportFolder, '/picked/exports');
  });

  test('chooseExportFolder ignores a cancelled pick', () async {
    final FakeAppPlatform fake = FakeAppPlatform();
    fake.pickExportFolderResult = null;
    final GearLabController controller = GearLabController(fake);
    addTearDown(controller.dispose);

    final bool changed = await controller.chooseExportFolder();

    expect(changed, isFalse);
    expect(controller.exportFolder, isEmpty);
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

    await controller.openExportFolder('/result/exports');

    expect(fake.openedFolders, contains('/result/exports'));
  });
}
