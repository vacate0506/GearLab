import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/app_update.dart';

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

    setUp(() async {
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
      // Non-HTTPS release URL falls back to the canonical GitHub Releases URL.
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
}
