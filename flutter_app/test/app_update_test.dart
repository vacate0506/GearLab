import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/app_update.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/release_notes_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_platform.dart';
import 'support/test_helpers.dart';

void main() {
  tearDown(CameraCatalog.clearCacheForTesting);

  test('compareAppVersions, sanitizeExternalHttpUrl, and kAppVersion stay aligned', () {
    expect(compareAppVersions('1.2.0', '1.1.9'), greaterThan(0));
    expect(compareAppVersions('v1.1.4', '1.1.3'), greaterThan(0));
    expect(compareAppVersions('V2.0', '1.9.9'), greaterThan(0));
    expect(compareAppVersions('1.2', '1.2.0'), 0);
    expect(compareAppVersions('v1.1.3+3', '1.1.3'), 0);
    expect(compareAppVersions('1.1.3-rc.1', '1.1.3'), 0);
    expect(compareAppVersions('1.1.2', '1.1.3'), lessThan(0));

    expect(
      sanitizeExternalHttpUrl('https://github.com/vacate0506/GearLab'),
      'https://github.com/vacate0506/GearLab',
    );
    expect(sanitizeExternalHttpUrl('http://example.com/a', httpsOnly: true), isNull);
    expect(sanitizeExternalHttpUrl('file:///C:/Windows/calc.exe'), isNull);
    expect(sanitizeExternalHttpUrl('https://example.com/" --flag'), isNull);
    expect(sanitizeExternalHttpUrl(r'https://example.com/a\'), isNull);
    expect(sanitizeExternalHttpUrl('https://example.com/${'a' * 2048}'), isNull);

    final File pubspec = File('pubspec.yaml');
    expect(pubspec.existsSync(), isTrue);
    final RegExpMatch? match = RegExp(
      r'^\s*version:\s*([^\s#+]+)',
      multiLine: true,
    ).firstMatch(pubspec.readAsStringSync());
    expect(match, isNotNull);
    expect(kAppVersion, match!.group(1));

    final File runnerRc = File('windows/runner/Runner.rc');
    if (runnerRc.existsSync()) {
      final RegExpMatch? rcMatch = RegExp(
        r'#define\s+VERSION_AS_STRING\s+"([^"]+)"',
      ).firstMatch(runnerRc.readAsStringSync());
      expect(rcMatch, isNotNull);
      expect(rcMatch!.group(1), kAppVersion);
    }
  });

  group('checkForAppUpdate', () {
    late HttpServer server;
    late int statusCode;
    late String responseBody;
    HttpOverrides? previousOverrides;

    setUp(() async {
      previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      statusCode = HttpStatus.ok;
      responseBody = '{}';
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) {
        request.response
          ..statusCode = statusCode
          ..headers.contentType = ContentType.json
          ..write(responseBody);
        request.response.close();
      });
    });

    tearDown(() async {
      HttpOverrides.global = previousOverrides;
      await server.close(force: true);
    });

    String serverUrl() => 'http://${server.address.address}:${server.port}/latest';

    test('reports available when remote tag is newer', () async {
      responseBody = jsonEncode(<String, Object?>{
        'tag_name': 'v1.2.0',
        'html_url': 'https://github.com/vacate0506/GearLab/releases/tag/v1.2.0',
      });
      final AppUpdateResult result = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(result.status, AppUpdateStatus.available);
      expect(result.latestVersion, '1.2.0');
      expect(
        result.releaseUrl,
        'https://github.com/vacate0506/GearLab/releases/tag/v1.2.0',
      );
    });

    test('reports upToDate for matching, older (with insecure URL fallback), or 404 responses', () async {
      responseBody = jsonEncode(<String, Object?>{
        'tag_name': 'v1.1.3',
        'html_url': 'https://github.com/vacate0506/GearLab/releases/tag/v1.1.3',
      });
      final AppUpdateResult same = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(same.status, AppUpdateStatus.upToDate);
      expect(same.latestVersion, '1.1.3');

      responseBody = jsonEncode(<String, Object?>{
        'tag_name': 'v1.0.9',
        'html_url': 'http://insecure.example/release',
      });
      final AppUpdateResult older = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(older.status, AppUpdateStatus.upToDate);
      expect(older.releaseUrl, kGitHubReleasesUrl);

      statusCode = HttpStatus.notFound;
      responseBody = jsonEncode(<String, Object?>{'message': 'Not Found'});
      final AppUpdateResult missing = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(missing.status, AppUpdateStatus.upToDate);
    });

    test('reports failed on server error or invalid JSON', () async {
      statusCode = HttpStatus.internalServerError;
      responseBody = 'error';
      expect(
        (await checkForAppUpdate(currentVersion: '1.1.3', apiUrl: serverUrl())).status,
        AppUpdateStatus.failed,
      );

      statusCode = HttpStatus.ok;
      responseBody = 'not-json';
      expect(
        (await checkForAppUpdate(currentVersion: '1.1.3', apiUrl: serverUrl())).status,
        AppUpdateStatus.failed,
      );
    });
  });

  test('startup prompt, daily first-open check, and dismissed-version rules hold', () {
    expect(shouldShowReleaseNotesPrompt(lastSeenVersion: null, currentVersion: '1.1.9'), isTrue);
    expect(shouldShowReleaseNotesPrompt(lastSeenVersion: '', currentVersion: '1.1.9'), isTrue);
    expect(shouldShowReleaseNotesPrompt(lastSeenVersion: '1.1.8', currentVersion: '1.1.9'), isTrue);
    expect(shouldShowReleaseNotesPrompt(lastSeenVersion: '1.1.9', currentVersion: '1.1.9'), isFalse);
    expect(shouldShowReleaseNotesPrompt(lastSeenVersion: '1.2.0', currentVersion: '1.1.9'), isFalse);

    final DateTime morning = DateTime(2026, 12, 11, 0, 5, 0);
    final DateTime lateSameDay = DateTime(2026, 12, 11, 23, 55, 0);
    final DateTime nextDayEarly = DateTime(2026, 12, 12, 0, 5, 0);
    final DateTime nextYear = DateTime(2027, 1, 1, 0, 1, 0);

    expect(shouldRunAutoUpdateCheck(lastCheckEpochMs: null, now: morning), isTrue);
    expect(shouldRunAutoUpdateCheck(lastCheckEpochMs: 0, now: morning), isTrue);
    expect(
      shouldRunAutoUpdateCheck(lastCheckEpochMs: 9000000000000000, now: morning),
      isTrue,
    );
    // Same local calendar day (even 23h50m later) does not re-check.
    expect(
      shouldRunAutoUpdateCheck(
        lastCheckEpochMs: morning.millisecondsSinceEpoch,
        now: lateSameDay,
      ),
      isFalse,
    );
    // Crossing local midnight triggers immediately on first open (even 10m later).
    expect(
      shouldRunAutoUpdateCheck(
        lastCheckEpochMs: lateSameDay.millisecondsSinceEpoch,
        now: nextDayEarly,
      ),
      isTrue,
    );
    expect(
      shouldRunAutoUpdateCheck(
        lastCheckEpochMs: DateTime(2026, 12, 31, 23, 59).millisecondsSinceEpoch,
        now: nextYear,
      ),
      isTrue,
    );
    // System clock rolled back to an earlier calendar date recovers cleanly.
    expect(
      shouldRunAutoUpdateCheck(
        lastCheckEpochMs: DateTime(2026, 12, 13, 12, 0).millisecondsSinceEpoch,
        now: morning,
      ),
      isTrue,
    );

    const AppUpdateResult available = AppUpdateResult(
      status: AppUpdateStatus.available,
      currentVersion: '1.1.7',
      latestVersion: '1.1.8',
    );
    expect(shouldNotifyAvailableUpdate(available), isTrue);
    expect(shouldNotifyAvailableUpdate(available, dismissedVersion: '1.1.8'), isFalse);
    expect(shouldNotifyAvailableUpdate(available, dismissedVersion: '1.1.7'), isTrue);
    expect(
      shouldNotifyAvailableUpdate(
        const AppUpdateResult(status: AppUpdateStatus.upToDate, currentVersion: '1.1.7'),
      ),
      isFalse,
    );
    expect(
      shouldNotifyAvailableUpdate(
        const AppUpdateResult(status: AppUpdateStatus.failed, currentVersion: '1.1.7'),
      ),
      isFalse,
    );
  });

  group('GearLabController startup prompts & daily first-open update check', () {
    test('shows release notes once on fresh install and checks once per local calendar day', () async {
      final Directory tempDir = createTempTestDir('gearlab_update_test_');
      DateTime fakeNow = DateTime(2026, 12, 11, 10, 0, 0);
      int checkCalls = 0;
      Future<AppUpdateResult> fakeChecker() async {
        checkCalls++;
        return const AppUpdateResult(
          status: AppUpdateStatus.available,
          currentVersion: kAppVersion,
          latestVersion: '9.9.9',
        );
      }

      final FakeAppPlatform platform = FakeAppPlatform.windows(
        dataDirectory: tempDir.path,
        exportDirectory: tempDir.path,
      );

      // Fresh install queues the release-notes modal and checks once today.
      final GearLabController c1 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      addTearDown(c1.dispose);
      await c1.initialize(backgroundCameras: false);
      c1.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c1.pendingReleasePrompt.value, isTrue);
      expect(c1.isFirstLaunchReleasePrompt, isTrue);
      expect(c1.lastSeenVersion, isNull);
      expect(checkCalls, 1);
      expect(c1.availableUpdate.value?.latestVersion, '9.9.9');
      c1.markReleasePromptSeen(clickedStar: true);
      expect(c1.pendingReleasePrompt.value, isFalse);
      expect(c1.lastSeenVersion, kAppVersion);
      c1.dismissAvailableUpdate(ignoreVersion: true);
      await c1.persistNow();
      c1.dispose();

      // Reopening later on the same local calendar day skips the check.
      fakeNow = DateTime(2026, 12, 11, 23, 50, 0);
      final GearLabController c2 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      addTearDown(c2.dispose);
      await c2.initialize(backgroundCameras: false);
      c2.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c2.pendingReleasePrompt.value, isFalse);
      expect(c2.hasClickedGitHubStar, isTrue);
      expect(checkCalls, 1);
      expect(c2.availableUpdate.value, isNull);
      c2.dispose();

      // First launch on the next local calendar day (just 15 min later) checks again.
      fakeNow = DateTime(2026, 12, 12, 0, 5, 0);
      final GearLabController c3 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      addTearDown(c3.dispose);
      await c3.initialize(backgroundCameras: false);
      c3.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(checkCalls, 2);
      // Dismissed version remains suppressed.
      expect(c3.availableUpdate.value, isNull);

      // Resuming on the same calendar day does not re-check; resuming next day does.
      fakeNow = DateTime(2026, 12, 12, 18, 0, 0);
      c3.scheduleDailyUpdateCheck(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(checkCalls, 2);

      fakeNow = DateTime(2026, 12, 13, 8, 0, 0);
      c3.scheduleDailyUpdateCheck(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(checkCalls, 3);
      c3.dispose();

      // Upgrading from an older saved version queues release notes again.
      File('${tempDir.path}${Platform.pathSeparator}state.json')
          .writeAsStringSync(
            jsonEncode(<String, Object?>{
              'version': 2,
              'lastSeenVersion': '1.1.8',
              'hasClickedGitHubStar': true,
            }),
          );
      final GearLabController c4 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      addTearDown(c4.dispose);
      await c4.initialize(backgroundCameras: false);
      c4.scheduleStartupPrompts(updateDelay: Duration.zero);
      expect(c4.pendingReleasePrompt.value, isTrue);
      expect(c4.isFirstLaunchReleasePrompt, isFalse);
      expect(c4.hasClickedGitHubStar, isTrue);
      c4.dispose();
    });

    testWidgets(
      'EditorPage shows first-launch ReleaseNotesDialog (with Start Using & Star) first, then UpdateAvailableDialog',
      (WidgetTester tester) async {
        setViewport(tester, const Size(1280, 800));
        final Directory tempDir = createTempTestDir('gearlab_update_ui_');
        final FakeAppPlatform platform = FakeAppPlatform.windows(
          dataDirectory: tempDir.path,
          exportDirectory: tempDir.path,
        );
        final GearLabController controller = GearLabController(
          platform,
          updateChecker: () async => const AppUpdateResult(
            status: AppUpdateStatus.available,
            currentVersion: kAppVersion,
            latestVersion: '9.9.9',
            releaseUrl: 'https://github.com/vacate0506/GearLab/releases/tag/v9.9.9',
          ),
        );
        addTearDown(controller.dispose);

        await tester.runAsync(() => controller.initialize(backgroundCameras: false));
        await tester.pumpWidget(
          wrapTestApp(EditorPage(controller: controller), touch: false),
        );
        await tester.pump();

        controller.scheduleStartupPrompts(updateDelay: Duration.zero);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ReleaseNotesDialog), findsOneWidget);
        expect(find.text('欢迎使用 GearLab v$kAppVersion'), findsOneWidget);
        expect(find.text('开始使用'), findsOneWidget);
        expect(find.text('前往 GitHub 点 Star'), findsOneWidget);
        expect(find.byType(UpdateAvailableDialog), findsNothing);

        await tester.tap(find.text('前往 GitHub 点 Star'));
        await tester.pumpAndSettle();

        expect(platform.openedUrls, contains(kGitHubRepoUrl));
        expect(controller.hasClickedGitHubStar, isTrue);
        expect(controller.lastSeenVersion, kAppVersion);
        expect(find.byType(ReleaseNotesDialog), findsNothing);

        expect(find.byType(UpdateAvailableDialog), findsOneWidget);
        await tester.tap(find.text('忽略此版本'));
        await tester.pumpAndSettle();

        expect(find.byType(UpdateAvailableDialog), findsNothing);
        expect(controller.dismissedUpdateVersion, '9.9.9');
      },
    );
  });
}
