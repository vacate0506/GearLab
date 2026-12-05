import 'dart:convert';
import 'dart:io';

/// App version injected by release builds via `--dart-define=APP_VERSION=...`.
/// The default value should stay aligned with `flutter_app/pubspec.yaml`.
const String kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.1.5',
);
const String kGitHubRepoUrl = 'https://github.com/vacate0506/GearLab';
const String kGitHubReleasesUrl =
    'https://github.com/vacate0506/GearLab/releases';
const String kGitHubLatestApiUrl =
    'https://api.github.com/repos/vacate0506/GearLab/releases/latest';

enum AppUpdateStatus { upToDate, available, failed }

class AppUpdateResult {
  const AppUpdateResult({
    required this.status,
    required this.currentVersion,
    this.latestVersion,
    this.releaseUrl = kGitHubReleasesUrl,
  });

  final AppUpdateStatus status;
  final String currentVersion;
  final String? latestVersion;
  final String releaseUrl;
}

/// Compares two semantic version strings (e.g. `v1.1.4` vs `1.1.3`).
/// Returns `> 0` when [a] is newer than [b], `0` if equal, `< 0` if older.
int compareAppVersions(String a, String b) {
  List<int> parse(String raw) {
    final String cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split(RegExp(r'[-+]'))
        .first;
    return cleaned
        .split('.')
        .map((String part) => int.tryParse(part) ?? 0)
        .toList(growable: false);
  }

  final List<int> pa = parse(a);
  final List<int> pb = parse(b);
  final int len = pa.length > pb.length ? pa.length : pb.length;
  for (int i = 0; i < len; i++) {
    final int va = i < pa.length ? pa[i] : 0;
    final int vb = i < pb.length ? pb[i] : 0;
    if (va != vb) return va.compareTo(vb);
  }
  return 0;
}

/// Queries GitHub Releases for a newer version of GearLab.
/// Only invoked explicitly when the user taps "Check for updates".
Future<AppUpdateResult> checkForAppUpdate({
  String currentVersion = kAppVersion,
  String apiUrl = kGitHubLatestApiUrl,
}) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8);
  try {
    final HttpClientRequest request = await client
        .getUrl(Uri.parse(apiUrl))
        .timeout(const Duration(seconds: 8));
    request.headers.set(HttpHeaders.userAgentHeader, 'GearLab/$currentVersion');
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/vnd.github+json',
    );
    final HttpClientResponse response = await request.close().timeout(
      const Duration(seconds: 10),
    );
    if (response.statusCode == HttpStatus.notFound) {
      return AppUpdateResult(
        status: AppUpdateStatus.upToDate,
        currentVersion: currentVersion,
      );
    }
    if (response.statusCode != HttpStatus.ok) {
      return AppUpdateResult(
        status: AppUpdateStatus.failed,
        currentVersion: currentVersion,
      );
    }
    final String body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 10));
    final dynamic decoded = jsonDecode(body);
    if (decoded is! Map) {
      return AppUpdateResult(
        status: AppUpdateStatus.failed,
        currentVersion: currentVersion,
      );
    }
    final String rawTag = (decoded['tag_name'] as String? ?? '').trim();
    if (rawTag.isEmpty) {
      return AppUpdateResult(
        status: AppUpdateStatus.upToDate,
        currentVersion: currentVersion,
      );
    }
    final String normalizedLatest = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
    final String htmlUrl = (decoded['html_url'] as String? ?? '').trim();
    final String releaseUrl = htmlUrl.startsWith('https://')
        ? htmlUrl
        : kGitHubReleasesUrl;
    if (compareAppVersions(normalizedLatest, currentVersion) > 0) {
      return AppUpdateResult(
        status: AppUpdateStatus.available,
        currentVersion: currentVersion,
        latestVersion: normalizedLatest,
        releaseUrl: releaseUrl,
      );
    }
    return AppUpdateResult(
      status: AppUpdateStatus.upToDate,
      currentVersion: currentVersion,
      latestVersion: normalizedLatest,
      releaseUrl: releaseUrl,
    );
  } catch (_) {
    return AppUpdateResult(
      status: AppUpdateStatus.failed,
      currentVersion: currentVersion,
    );
  } finally {
    client.close(force: true);
  }
}
