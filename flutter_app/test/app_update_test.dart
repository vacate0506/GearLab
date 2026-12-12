import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gearlab/design/theme.dart';
import 'package:gearlab/domain/app_update.dart';
import 'package:gearlab/l10n/generated/app_localizations.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:gearlab/presentation/editor/editor_page.dart';
import 'package:gearlab/presentation/editor/release_notes_dialog.dart';

import 'support/fake_app_platform.dart';

Widget _wrapTestApp(Widget child, {bool touch = false}) {
  return MaterialApp(
    locale: const Locale('zh'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: GlTheme.build(brightness: Brightness.light, touch: touch),
    home: child,
  );
}

void main() {
  group('compareAppVersions', () {
    test('compares semantic versions with prefixes, padding, and suffixes', () {
      expect(compareAppVersions('1.2.0', '1.1.9'), greaterThan(0));
      expect(compareAppVersions('v1.1.4', '1.1.3'), greaterThan(0));
      expect(compareAppVersions('V2.0', '1.9.9'), greaterThan(0));
      expect(compareAppVersions('1.2', '1.2.0'), 0);
      expect(compareAppVersions('v1.1.3+3', '1.1.3'), 0);
      expect(compareAppVersions('1.1.3-rc.1', '1.1.3'), 0);
      expect(compareAppVersions('1.1.2', '1.1.3'), lessThan(0));
    });
  });

  group('sanitizeExternalHttpUrl', () {
    test('allows valid http/https URLs and rejects unsafe or malformed strings', () {
      expect(
        sanitizeExternalHttpUrl('https://github.com/vacate0506/GearLab'),
        'https://github.com/vacate0506/GearLab',
      );
      expect(
        sanitizeExternalHttpUrl('http://example.com/a', httpsOnly: true),
        isNull,
      );
      expect(sanitizeExternalHttpUrl('file:///C:/Windows/calc.exe'), isNull);
      expect(
        sanitizeExternalHttpUrl('https://example.com/" --flag'),
        isNull,
      );
      expect(sanitizeExternalHttpUrl(r'https://example.com/a\'), isNull);
      expect(
        sanitizeExternalHttpUrl('https://example.com/${'a' * 2048}'),
        isNull,
      );
    });
  });

  group('kAppVersion alignment', () {
    test('matches flutter_app/pubspec.yaml and Windows Runner.rc version', () {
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

    test('reports upToDate when remote tag matches or is older', () async {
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
    });

    test('treats 404 (no published release yet) as upToDate', () async {
      statusCode = HttpStatus.notFound;
      responseBody = jsonEncode(<String, Object?>{'message': 'Not Found'});
      final AppUpdateResult result = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(result.status, AppUpdateStatus.upToDate);
    });

    test('reports failed on server error or invalid JSON', () async {
      statusCode = HttpStatus.internalServerError;
      responseBody = 'error';
      final AppUpdateResult serverError = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(serverError.status, AppUpdateStatus.failed);

      statusCode = HttpStatus.ok;
      responseBody = 'not-json';
      final AppUpdateResult badJson = await checkForAppUpdate(
        currentVersion: '1.1.3',
        apiUrl: serverUrl(),
      );
      expect(badJson.status, AppUpdateStatus.failed);
    });
  });

  group('app_update domain helpers', () {
    test('shouldShowReleaseNotesPrompt triggers on fresh install and upgrade', () {
      expect(
        shouldShowReleaseNotesPrompt(
          lastSeenVersion: null,
          currentVersion: '1.1.7',
        ),
        isTrue,
      );
      expect(
        shouldShowReleaseNotesPrompt(
          lastSeenVersion: '',
          currentVersion: '1.1.7',
        ),
        isTrue,
      );
      expect(
        shouldShowReleaseNotesPrompt(
          lastSeenVersion: '1.1.6',
          currentVersion: '1.1.7',
        ),
        isTrue,
      );
      expect(
        shouldShowReleaseNotesPrompt(
          lastSeenVersion: '1.1.7',
          currentVersion: '1.1.7',
        ),
        isFalse,
      );
      expect(
        shouldShowReleaseNotesPrompt(
          lastSeenVersion: '1.2.0',
          currentVersion: '1.1.7',
        ),
        isFalse,
      );
    });

    test('shouldRunAutoUpdateCheck enforces 24-hour interval', () {
      final DateTime t0 = DateTime.utc(2026, 12, 11, 12, 0, 0);
      expect(
        shouldRunAutoUpdateCheck(lastCheckEpochMs: null, now: t0),
        isTrue,
      );
      expect(
        shouldRunAutoUpdateCheck(
          lastCheckEpochMs: t0
              .subtract(const Duration(hours: 23, minutes: 59))
              .millisecondsSinceEpoch,
          now: t0,
        ),
        isFalse,
      );
      expect(
        shouldRunAutoUpdateCheck(
          lastCheckEpochMs: t0
              .subtract(const Duration(hours: 24))
              .millisecondsSinceEpoch,
          now: t0,
        ),
        isTrue,
      );
      expect(
        shouldRunAutoUpdateCheck(
          lastCheckEpochMs: t0
              .add(const Duration(hours: 48))
              .millisecondsSinceEpoch,
          now: t0,
        ),
        isTrue,
      );
    });

    test('shouldNotifyAvailableUpdate respects dismissed version', () {
      const AppUpdateResult available = AppUpdateResult(
        status: AppUpdateStatus.available,
        currentVersion: '1.1.7',
        latestVersion: '1.1.8',
      );
      expect(shouldNotifyAvailableUpdate(available), isTrue);
      expect(
        shouldNotifyAvailableUpdate(available, dismissedVersion: '1.1.8'),
        isFalse,
      );
      expect(
        shouldNotifyAvailableUpdate(available, dismissedVersion: '1.1.7'),
        isTrue,
      );
      expect(
        shouldNotifyAvailableUpdate(
          const AppUpdateResult(
            status: AppUpdateStatus.upToDate,
            currentVersion: '1.1.7',
          ),
        ),
        isFalse,
      );
      expect(
        shouldNotifyAvailableUpdate(
          const AppUpdateResult(
            status: AppUpdateStatus.failed,
            currentVersion: '1.1.7',
          ),
        ),
        isFalse,
      );
    });
  });

  group('GearLabController startup prompts & 24h update throttling', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('gearlab_update_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('persists release prompt seen state and throttles 24h checks', () async {
      DateTime fakeNow = DateTime.utc(2026, 12, 11, 10, 0, 0);
      int checkCalls = 0;
      Future<AppUpdateResult> fakeChecker() async {
        checkCalls++;
        return const AppUpdateResult(
          status: AppUpdateStatus.available,
          currentVersion: kAppVersion,
          latestVersion: '9.9.9',
        );
      }

      final FakeAppPlatform platform = FakeAppPlatform(
        dataDirectory: tempDir.path,
        exportDirectory: tempDir.path,
      );

      // 1. Fresh install: both release prompt and update check trigger.
      final GearLabController c1 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      await c1.initialize(backgroundCameras: false);
      c1.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(c1.pendingReleasePrompt.value, isTrue);
      expect(checkCalls, 1);
      expect(c1.availableUpdate.value?.latestVersion, '9.9.9');

      c1.markReleasePromptSeen(clickedStar: true);
      c1.dismissAvailableUpdate(ignoreVersion: true);
      await c1.persistNow();
      c1.dispose();

      // 2. Restart 12 hours later: neither prompt nor update check runs.
      fakeNow = fakeNow.add(const Duration(hours: 12));
      final GearLabController c2 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      await c2.initialize(backgroundCameras: false);
      c2.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(c2.pendingReleasePrompt.value, isFalse);
      expect(c2.hasClickedGitHubStar, isTrue);
      expect(checkCalls, 1);
      expect(c2.availableUpdate.value, isNull);
      c2.dispose();

      // 3. Restart 24+ hours later: check runs again, but ignored version stays suppressed.
      fakeNow = fakeNow.add(const Duration(hours: 13));
      final GearLabController c3 = GearLabController(
        platform,
        updateChecker: fakeChecker,
        clock: () => fakeNow,
      );
      await c3.initialize(backgroundCameras: false);
      c3.scheduleStartupPrompts(updateDelay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(checkCalls, 2);
      expect(c3.availableUpdate.value, isNull);
      c3.dispose();
    });

    testWidgets(
      'EditorPage shows ReleaseNotesDialog first, then UpdateAvailableDialog sequentially',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final FakeAppPlatform platform = FakeAppPlatform(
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
        await tester.pumpWidget(_wrapTestApp(EditorPage(controller: controller)));
        await tester.pump();

        // Trigger both startup prompts.
        controller.scheduleStartupPrompts(updateDelay: Duration.zero);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();

        // Option A ReleaseNotesDialog should be visible first (without a "Later" button).
        expect(find.byType(ReleaseNotesDialog), findsOneWidget);
        expect(find.text('以后再说'), findsNothing);
        expect(find.byType(UpdateAvailableDialog), findsNothing);

        // Tap "前往 GitHub 点 Star" -> opens GitHub URL and marks starred.
        await tester.tap(find.text('前往 GitHub 点 Star'));
        await tester.pumpAndSettle();

        expect(platform.openedUrls, contains(kGitHubRepoUrl));
        expect(controller.hasClickedGitHubStar, isTrue);
        expect(controller.lastSeenVersion, kAppVersion);
        expect(find.byType(ReleaseNotesDialog), findsNothing);

        // Immediately after closing ReleaseNotesDialog, UpdateAvailableDialog appears.
        expect(find.byType(UpdateAvailableDialog), findsOneWidget);
        await tester.tap(find.text('忽略此版本'));
        await tester.pumpAndSettle();

        expect(find.byType(UpdateAvailableDialog), findsNothing);
        expect(controller.dismissedUpdateVersion, '9.9.9');
      },
    );
  });
}
