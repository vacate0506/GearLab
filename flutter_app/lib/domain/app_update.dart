import 'dart:convert';
import 'dart:io';

/// App version injected by release builds via `--dart-define=APP_VERSION=...`.
/// The default value should stay aligned with `flutter_app/pubspec.yaml`.
const String kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.1.9',
);
const String kGitHubRepoUrl = 'https://github.com/vacate0506/GearLab';
const String kGitHubReleasesUrl =
    'https://github.com/vacate0506/GearLab/releases';
const String kGitHubLatestApiUrl =
    'https://api.github.com/repos/vacate0506/GearLab/releases/latest';

/// Maximum epoch-ms value accepted by Dart's [DateTime.fromMillisecondsSinceEpoch].
const int _kMaxEpochMs = 8640000000000000;

/// Returns true when the release-notes prompt should be shown for
/// [currentVersion]. Brand-new installs (`lastSeenVersion == null`) skip the
/// modal so users see the darkroom canvas first; upgrades from an older saved
/// version show what changed.
bool shouldShowReleaseNotesPrompt({
  required String? lastSeenVersion,
  String currentVersion = kAppVersion,
}) {
  final String? seen = lastSeenVersion?.trim();
  if (seen == null || seen.isEmpty) return false;
  return compareAppVersions(currentVersion, seen) > 0;
}

/// Returns true when the automatic update check has not yet run on [now]'s
/// calendar date (once per local calendar day on first app open).
bool shouldRunAutoUpdateCheck({
  required int? lastCheckEpochMs,
  required DateTime now,
}) {
  if (lastCheckEpochMs == null ||
      lastCheckEpochMs <= 0 ||
      lastCheckEpochMs > _kMaxEpochMs) {
    return true;
  }
  final DateTime last = DateTime.fromMillisecondsSinceEpoch(
    lastCheckEpochMs,
    isUtc: now.isUtc,
  );
  return now.year != last.year ||
      now.month != last.month ||
      now.day != last.day;
}

/// Returns true when [result] represents a newer release that the user has not
/// explicitly dismissed.
bool shouldNotifyAvailableUpdate(
  AppUpdateResult result, {
  String? dismissedVersion,
}) {
  if (result.status != AppUpdateStatus.available) return false;
  final String? latest = result.latestVersion?.trim();
  if (latest == null || latest.isEmpty) return false;
  final String? dismissed = dismissedVersion?.trim();
  if (dismissed == null || dismissed.isEmpty) return true;
  return compareAppVersions(latest, dismissed) > 0;
}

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

/// Returns a normalized safe HTTP(S) URL string, or `null` if invalid/unsafe.
String? sanitizeExternalHttpUrl(
  String rawUrl, {
  bool httpsOnly = false,
}) {
  final String trimmed = rawUrl.trim();
  if (trimmed.isEmpty || trimmed.length > 2048 || trimmed.endsWith(r'\')) {
    return null;
  }
  for (int i = 0; i < trimmed.length; i++) {
    final int code = trimmed.codeUnitAt(i);
    if (code <= 0x20 || code == 0x22) return null;
  }
  final Uri? uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  final String scheme = uri.scheme.toLowerCase();
  if (httpsOnly ? scheme != 'https' : (scheme != 'https' && scheme != 'http')) {
    return null;
  }
  final String normalized = uri.toString();
  if (normalized.length > 2048 || normalized.endsWith(r'\')) return null;
  return normalized;
}

/// Queries GitHub Releases for a newer version of GearLab.
/// Invoked on manual "Check for updates" and daily first-open startup checks.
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
    final String? safeReleaseUrl = sanitizeExternalHttpUrl(
      decoded['html_url'] as String? ?? '',
      httpsOnly: true,
    );
    final String releaseUrl = safeReleaseUrl ?? kGitHubReleasesUrl;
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
