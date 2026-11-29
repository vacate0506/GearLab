import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

/// Appends one diagnostic line to `%TEMP%\gearlab.log`. Never throws.
void gearlabLog(String message) {
  try {
    final File log = File(p.join(Directory.systemTemp.path, 'gearlab.log'));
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

/// Lets the user pick a directory, then writes [bytes] into it as [fileName].
///
/// Returns the full path that was written, or null when the user cancelled or
/// the write failed.
Future<String?> exportFileToUserDir(
  Uint8List bytes,
  String fileName, {
  String dialogTitle = 'Export folder',
}) async {
  try {
    final Uri? uri = await FilePicker.pickDirectory(dialogTitle: dialogTitle);
    if (uri == null) {
      gearlabLog('exportFileToUserDir: cancelled');
      return null;
    }
    return await writeBytesToFolder(bytes, uri.toFilePath(), fileName);
  } catch (e) {
    gearlabLog('exportFileToUserDir: error $e');
    return null;
  }
}

/// Writes [bytes] into [directoryPath] (creating it when needed) and returns
/// the full path of the written file.
///
/// Throws when the write fails so callers can fall back to another folder.
Future<String> writeBytesToFolder(
  Uint8List bytes,
  String directoryPath,
  String fileName,
) async {
  final Directory directory = Directory(normalizeWindowsPath(directoryPath));
  await directory.create(recursive: true);
  final File file = File(p.join(directory.path, fileName));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Opens [path] in Windows Explorer.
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
