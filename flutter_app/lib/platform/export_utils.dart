import 'dart:io';

import 'package:path/path.dart' as p;

const int _maxLogBytes = 512 * 1024;

/// Appends one diagnostic line to `%TEMP%\gearlab.log`, rotating the file once
/// it exceeds 512 KB so long-lived desktop installs never accumulate unbounded
/// temp logs. Never throws.
void gearlabLog(String message) {
  try {
    final File log = File(p.join(Directory.systemTemp.path, 'gearlab.log'));
    if (log.existsSync() && log.lengthSync() > _maxLogBytes) {
      final File rotated = File('${log.path}.1');
      if (rotated.existsSync()) rotated.deleteSync();
      log.renameSync(rotated.path);
    }
    log.writeAsStringSync(
      '${DateTime.now().toIso8601String()} $message\n',
      mode: FileMode.append,
    );
  } catch (_) {
    // Diagnostics must never break the app.
  }
}

/// Converts `/` to `\` and drops trailing separators (keeping drive roots such
/// as `C:\` intact). `explorer.exe` and `file_picker` can hand back paths with
/// either separator or a trailing slash, which some Windows shells treat as a
/// different location.
String normalizeWindowsPath(String path) {
  String normalized = path.replaceAll('/', '\\');
  while (normalized.length > 3 && normalized.endsWith('\\')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  return normalized;
}

/// Opens [path] in Windows Explorer as a fallback when the native shell
/// channel is unavailable.
///
/// Returns false when the folder is missing or cannot be launched, so the UI
/// can tell the user instead of failing silently.
Future<bool> openFolder(String path) async {
  if (path.isEmpty) {
    gearlabLog('openFolder: empty path');
    return false;
  }
  final String normalized = normalizeWindowsPath(path);
  try {
    if (!Directory(normalized).existsSync()) {
      gearlabLog('openFolder: missing $normalized');
      return false;
    }
    await Process.start(
      'explorer.exe',
      <String>[normalized],
      mode: ProcessStartMode.detached,
    );
    gearlabLog('openFolder: ok $normalized');
    return true;
  } catch (e) {
    gearlabLog('openFolder: error $normalized -> $e');
    return false;
  }
}
