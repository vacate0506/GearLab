import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../domain/catalog.dart';
import '../../domain/export_naming.dart';
import '../../domain/models.dart';
import '../../platform/app_platform.dart';

/// Persists workspace state (`state.json`) and manages copied photo library
/// files under the application data directory.
class WorkspaceStore {
  WorkspaceStore(this.platform);

  final AppPlatform platform;

  File? _stateFile;
  Directory? _libraryDir;
  Directory? _motionDir;
  Directory? _backgroundsDir;
  Directory? _fontsDir;
  Directory? _customCamerasDir;
  bool _writingState = false;
  bool _stateDirty = false;
  Map<String, dynamic> Function()? _pendingStateProvider;
  Completer<void>? _writeDone;

  Future<Directory> _appDataDirectory() async {
    return Directory(await platform.appDataDirectory());
  }

  /// Ensures state/library paths are initialized and reads the saved state map,
  /// returning null if no valid state file exists yet.
  Future<Map<String, dynamic>?> readState() async {
    final Directory support = await _appDataDirectory();
    _stateFile = File(p.join(support.path, 'state.json'));
    _libraryDir = Directory(p.join(support.path, 'photos'));
    _motionDir = Directory(p.join(support.path, 'motion'));
    _backgroundsDir = Directory(p.join(support.path, 'backgrounds'));
    _fontsDir = Directory(p.join(support.path, 'fonts'));
    _customCamerasDir = Directory(p.join(support.path, 'custom_cameras'));
    debugPrint('GEARLAB state file: ${_stateFile!.path}');
    if (!await _stateFile!.exists()) return null;
    final dynamic decoded = jsonDecode(await _stateFile!.readAsString());
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  /// Atomically writes [stateProvider()] to `state.json`, coalescing concurrent
  /// write requests so only the latest snapshot is persisted.
  Future<void> writeState(Map<String, dynamic> Function() stateProvider) async {
    if (_stateFile == null) return;
    if (_writingState) {
      _stateDirty = true;
      _pendingStateProvider = stateProvider;
      await _writeDone?.future;
      return;
    }
    _writingState = true;
    final Completer<void> done = Completer<void>();
    _writeDone = done;
    try {
      Map<String, dynamic> Function()? current = stateProvider;
      while (current != null) {
        _stateDirty = false;
        _pendingStateProvider = null;
        try {
          final String json = jsonEncode(current());
          await _stateFile!.parent.create(recursive: true);
          final File temp = File('${_stateFile!.path}.tmp');
          await temp.writeAsString(json, flush: true);
          try {
            await temp.rename(_stateFile!.path);
          } on FileSystemException {
            if (await _stateFile!.exists()) {
              await _stateFile!.delete();
            }
            await temp.rename(_stateFile!.path);
          }
        } catch (e) {
          debugPrint('GEARLAB state save error: $e');
        }
        current = _stateDirty ? _pendingStateProvider : null;
      }
    } finally {
      _writingState = false;
      _stateDirty = false;
      _pendingStateProvider = null;
      _writeDone = null;
      if (!done.isCompleted) done.complete();
    }
  }

  /// Synchronous best-effort persistence used during controller disposal.
  void writeStateSync(Map<String, dynamic> state) {
    if (_stateFile == null) return;
    try {
      _stateFile!.parent.createSync(recursive: true);
      _stateFile!.writeAsStringSync(jsonEncode(state), flush: true);
    } catch (_) {
      // Ignore shutdown persistence failures.
    }
  }

  Future<Directory> _ensureSubDir(String sub, Directory? cached, void Function(Directory) cache) async {
    if (cached != null) {
      await cached.create(recursive: true);
      return cached;
    }
    final Directory dir = Directory(p.join((await _appDataDirectory()).path, sub));
    await dir.create(recursive: true);
    cache(dir);
    return dir;
  }

  Future<Directory> _libraryDirectory() =>
      _ensureSubDir('photos', _libraryDir, (Directory d) => _libraryDir = d);

  Future<Directory> _motionDirectory() =>
      _ensureSubDir('motion', _motionDir, (Directory d) => _motionDir = d);

  Future<Directory> _backgroundsDirectory() => _ensureSubDir(
    'backgrounds',
    _backgroundsDir,
    (Directory d) => _backgroundsDir = d,
  );

  Future<Directory> _fontsDirectory() => _ensureSubDir(
    'fonts',
    _fontsDir,
    (Directory d) => _fontsDir = d,
  );

  Future<Directory> _customCamerasDirectory() => _ensureSubDir(
    'custom_cameras',
    _customCamerasDir,
    (Directory d) => _customCamerasDir = d,
  );

  static int _pathSeq = 0;

  String _timestampedPath(Directory dir, String source, String ext) {
    final String base = safeFilePart(p.basenameWithoutExtension(source));
    final String trimmed = base.length > 48 ? base.substring(0, 48) : base;
    final int seq = ++_pathSeq;
    return p.join(
      dir.path,
      '${DateTime.now().microsecondsSinceEpoch}_${seq}_$trimmed$ext',
    );
  }

  /// Copies (or atomically moves when [moveIfTemp] is true) [source] into the
  /// managed library directory without buffering the entire file in Dart RAM.
  Future<String?> importFileToLibrary(
    String source, {
    bool moveIfTemp = false,
  }) async {
    try {
      final String destPath = _timestampedPath(
        await _libraryDirectory(),
        source,
        p.extension(source),
      );
      final File srcFile = File(source);
      if (moveIfTemp) {
        try {
          await srcFile.rename(destPath);
          return destPath;
        } catch (_) {
          await srcFile.copy(destPath);
          try {
            await srcFile.delete();
          } catch (_) {}
          return destPath;
        }
      }
      await srcFile.copy(destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  Future<String> allocateMotionVideoPath(String source) async =>
      _timestampedPath(await _motionDirectory(), source, '.mp4');

  /// Copies a user-picked camera background image into persistent managed
  /// app storage so temporary platform picker caches (e.g. Android 24h cache)
  /// cannot evict it.
  Future<String> importBackgroundImage(String source) async {
    try {
      final Directory dir = await _backgroundsDirectory();
      final String normalizedSrc = p.normalize(source);
      if (p.isWithin(dir.path, normalizedSrc)) return source;
      final String ext = p.extension(source).isEmpty ? '.jpg' : p.extension(source);
      final String destPath = _timestampedPath(dir, source, ext);
      await File(source).copy(destPath);
      return destPath;
    } catch (_) {
      return source;
    }
  }

  Future<void> deleteManagedBackground(String path) async {
    if (path.isEmpty) return;
    try {
      final Directory dir = await _backgroundsDirectory();
      if (!p.isWithin(dir.path, p.normalize(path))) return;
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static const int kMaxFontFileBytes = 32 * 1024 * 1024;

  static bool _hasValidFontHeader(List<int> header) {
    if (header.length < 4) return false;
    final int b0 = header[0], b1 = header[1], b2 = header[2], b3 = header[3];
    // TrueType sfnt (0x00010000)
    if (b0 == 0x00 && b1 == 0x01 && b2 == 0x00 && b3 == 0x00) return true;
    // OpenType CFF ('OTTO')
    if (b0 == 0x4F && b1 == 0x54 && b2 == 0x54 && b3 == 0x4F) return true;
    // Apple TrueType ('true')
    if (b0 == 0x74 && b1 == 0x72 && b2 == 0x75 && b3 == 0x65) return true;
    // PostScript Type1 sfnt ('typ1')
    if (b0 == 0x74 && b1 == 0x79 && b2 == 0x70 && b3 == 0x31) return true;
    // TrueType Collection ('ttcf')
    if (b0 == 0x74 && b1 == 0x74 && b2 == 0x63 && b3 == 0x66) return true;
    return false;
  }

  /// Copies a user-picked `.ttf` / `.otf` font file into managed app storage
  /// (`appData/fonts/`) and returns a persistent [CustomFontEntry].
  Future<CustomFontEntry?> importFontFile(String source) async {
    try {
      final String ext = p.extension(source).toLowerCase();
      if (ext != '.ttf' && ext != '.otf') return null;
      final File srcFile = File(source);
      if (!await srcFile.exists()) return null;
      final int size = await srcFile.length();
      if (size < 12 || size > kMaxFontFileBytes) return null;
      final RandomAccessFile raf = await srcFile.open();
      final List<int> header;
      try {
        header = await raf.read(4);
      } finally {
        await raf.close();
      }
      if (!_hasValidFontHeader(header)) return null;
      final Directory dir = await _fontsDirectory();
      final String destPath = _timestampedPath(dir, source, ext);
      await srcFile.copy(destPath);
      final String rawName = p.basenameWithoutExtension(source).trim();
      final String displayName = rawName.isEmpty
          ? 'Custom Font'
          : (rawName.length > 28 ? rawName.substring(0, 28) : rawName);
      final String id = '${DateTime.now().microsecondsSinceEpoch}_${++_pathSeq}';
      return CustomFontEntry(id: id, name: displayName, path: destPath);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteManagedFont(String path) async {
    if (path.isEmpty) return;
    try {
      final Directory dir = await _fontsDirectory();
      if (!p.isWithin(dir.path, p.normalize(path))) return;
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static const int kMaxCustomCameraFileBytes = 32 * 1024 * 1024;
  static const int kMaxCustomCameraLongEdge = 960;

  /// Inspects a candidate custom camera image to report its dimensions,
  /// transparency status, and whether its corners are near-white (so the UI
  /// can offer automatic white-background removal).
  static Future<
    ({
      int width,
      int height,
      bool hasTransparency,
      bool hasWhiteCorners,
    })?
  >
  probeCustomCameraImage(String sourcePath) async {
    try {
      final File file = File(sourcePath);
      if (!await file.exists()) return null;
      final int length = await file.length();
      if (length < 16 || length > kMaxCustomCameraFileBytes) return null;
      final Uint8List bytes = await file.readAsBytes();
      return await compute(_probeCustomCameraBytes, bytes);
    } catch (_) {
      return null;
    }
  }

  static ({
    int width,
    int height,
    bool hasTransparency,
    bool hasWhiteCorners,
  })?
  _probeCustomCameraBytes(Uint8List bytes) {
    final img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null || decoded.width < 32 || decoded.height < 32) {
      return null;
    }
    final List<(int, int)> corners = <(int, int)>[
      (0, 0),
      (decoded.width - 1, 0),
      (0, decoded.height - 1),
      (decoded.width - 1, decoded.height - 1),
    ];
    int transparentCorners = 0;
    int whiteCorners = 0;
    for (final (int cx, int cy) in corners) {
      final img.Pixel px = decoded.getPixel(cx, cy);
      if (decoded.hasAlpha && px.a.toInt() < 24) {
        transparentCorners++;
      } else if (px.r.toInt() >= 232 &&
          px.g.toInt() >= 232 &&
          px.b.toInt() >= 232) {
        whiteCorners++;
      }
    }
    return (
      width: decoded.width,
      height: decoded.height,
      hasTransparency: transparentCorners >= 2,
      hasWhiteCorners: transparentCorners < 2 && whiteCorners >= 3,
    );
  }

  /// Processes and copies a user-selected camera template image into managed
  /// `appData/custom_cameras/` as a tight-cropped transparent PNG (`≤960px`
  /// long edge, never upscaled).
  ///
  /// Also returns [cropRect] normalized to the original uncropped source image
  /// so any LCD screen rect framed on the raw preview remaps accurately into
  /// the tight-cropped cutout coordinates.
  Future<({String filePath, int width, int height, Rect cropRect})?>
  importCustomCameraImage(
    String sourcePath, {
    bool removeWhiteBackground = false,
  }) async {
    try {
      final File srcFile = File(sourcePath);
      if (!await srcFile.exists()) return null;
      final int length = await srcFile.length();
      if (length < 16 || length > kMaxCustomCameraFileBytes) return null;
      final Uint8List bytes = await srcFile.readAsBytes();
      final ({
        Uint8List pngBytes,
        int width,
        int height,
        double cropL,
        double cropT,
        double cropW,
        double cropH,
      })?
      processed = await compute(
        _processCustomCameraBytesRequest,
        (bytes: bytes, removeWhiteBackground: removeWhiteBackground),
      );
      if (processed == null) return null;
      final Directory dir = await _customCamerasDirectory();
      final String destPath = _timestampedPath(dir, sourcePath, '.png');
      final File temp = File('$destPath.tmp');
      await temp.writeAsBytes(processed.pngBytes, flush: true);
      await temp.rename(destPath);
      return (
        filePath: destPath,
        width: processed.width,
        height: processed.height,
        cropRect: Rect.fromLTWH(
          processed.cropL,
          processed.cropT,
          processed.cropW,
          processed.cropH,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Generates an in-memory PNG preview with border white-background cutout
  /// applied in a background isolate, reusing the exact same pipeline as save.
  static Future<
    ({Uint8List pngBytes, int width, int height, Rect cropRect})?
  >
  previewCustomCameraCutout(String sourcePath) async {
    try {
      final File srcFile = File(sourcePath);
      if (!await srcFile.exists()) return null;
      final int length = await srcFile.length();
      if (length < 16 || length > kMaxCustomCameraFileBytes) return null;
      final Uint8List bytes = await srcFile.readAsBytes();
      final ({
        Uint8List pngBytes,
        int width,
        int height,
        double cropL,
        double cropT,
        double cropW,
        double cropH,
      })?
      processed = await compute(
        _processCustomCameraBytesRequest,
        (bytes: bytes, removeWhiteBackground: true),
      );
      if (processed == null) return null;
      return (
        pngBytes: processed.pngBytes,
        width: processed.width,
        height: processed.height,
        cropRect: Rect.fromLTWH(
          processed.cropL,
          processed.cropT,
          processed.cropW,
          processed.cropH,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Persists already-processed custom camera PNG bytes into managed storage
  /// atomically, avoiding duplicate isolate work when saving a live preview.
  Future<String?> savePreprocessedCustomCameraBytes(
    Uint8List pngBytes,
    String hintSourcePath,
  ) async {
    try {
      final Directory dir = await _customCamerasDirectory();
      final String destPath = _timestampedPath(dir, hintSourcePath, '.png');
      final File temp = File('$destPath.tmp');
      await temp.writeAsBytes(pngBytes, flush: true);
      await temp.rename(destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  static ({
    Uint8List pngBytes,
    int width,
    int height,
    double cropL,
    double cropT,
    double cropW,
    double cropH,
  })?
  _processCustomCameraBytesRequest(
    ({Uint8List bytes, bool removeWhiteBackground}) request,
  ) {
    final img.Image? decoded = img.decodeImage(request.bytes);
    if (decoded == null || decoded.width < 32 || decoded.height < 32) {
      return null;
    }
    final int w = decoded.width;
    final int h = decoded.height;
    final img.Image rgba = img.Image(width: w, height: h, numChannels: 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final img.Pixel px = decoded.getPixel(x, y);
        final int a = decoded.hasAlpha ? px.a.toInt() : 255;
        if (a < 8) {
          rgba.setPixelRgba(x, y, 0, 0, 0, 0);
        } else {
          rgba.setPixelRgba(x, y, px.r.toInt(), px.g.toInt(), px.b.toInt(), a);
        }
      }
    }

    if (request.removeWhiteBackground) {
      _removeBorderWhiteBackground(rgba);
    }

    // Tight-crop to non-transparent bounding box.
    int minX = w, minY = h, maxX = -1, maxY = -1;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (rgba.getPixel(x, y).a.toInt() > 16) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    final bool hasCrop = maxX >= minX && maxY >= minY;
    final double cropL = hasCrop ? minX / w : 0.0;
    final double cropT = hasCrop ? minY / h : 0.0;
    final double cropW = hasCrop ? (maxX - minX + 1) / w : 1.0;
    final double cropH = hasCrop ? (maxY - minY + 1) / h : 1.0;
    img.Image cropped = hasCrop
        ? img.copyCrop(
            rgba,
            x: minX,
            y: minY,
            width: maxX - minX + 1,
            height: maxY - minY + 1,
          )
        : rgba;

    final int longEdge = math.max(cropped.width, cropped.height);
    if (longEdge > kMaxCustomCameraLongEdge) {
      final double scale = kMaxCustomCameraLongEdge / longEdge;
      cropped = img.copyResize(
        cropped,
        width: math.max(1, (cropped.width * scale).round()),
        height: math.max(1, (cropped.height * scale).round()),
        interpolation: img.Interpolation.cubic,
      );
    }

    final Uint8List pngBytes = Uint8List.fromList(img.encodePng(cropped));
    return (
      pngBytes: pngBytes,
      width: cropped.width,
      height: cropped.height,
      cropL: cropL,
      cropT: cropT,
      cropW: cropW,
      cropH: cropH,
    );
  }

  static void _removeBorderWhiteBackground(img.Image rgba) {
    final int w = rgba.width;
    final int h = rgba.height;
    final List<(int, int)> corners = <(int, int)>[
      (0, 0),
      (w - 1, 0),
      (0, h - 1),
      (w - 1, h - 1),
    ];
    int sumR = 0, sumG = 0, sumB = 0, count = 0;
    for (final (int cx, int cy) in corners) {
      final img.Pixel px = rgba.getPixel(cx, cy);
      if (px.a.toInt() >= 24 &&
          px.r.toInt() >= 220 &&
          px.g.toInt() >= 220 &&
          px.b.toInt() >= 220) {
        sumR += px.r.toInt();
        sumG += px.g.toInt();
        sumB += px.b.toInt();
        count++;
      }
    }
    if (count == 0) return;
    final int bgR = (sumR / count).round();
    final int bgG = (sumG / count).round();
    final int bgB = (sumB / count).round();

    const int tol = 24;
    final List<bool> isBg = List<bool>.filled(w * h, false);
    final Queue<int> queue = Queue<int>();

    bool matches(int x, int y) {
      final img.Pixel px = rgba.getPixel(x, y);
      if (px.a.toInt() < 24) return true;
      return (px.r.toInt() - bgR).abs() <= tol &&
          (px.g.toInt() - bgG).abs() <= tol &&
          (px.b.toInt() - bgB).abs() <= tol;
    }

    void seed(int x, int y) {
      final int idx = y * w + x;
      if (!isBg[idx] && matches(x, y)) {
        isBg[idx] = true;
        queue.add(idx);
      }
    }

    for (int x = 0; x < w; x++) {
      seed(x, 0);
      seed(x, h - 1);
    }
    for (int y = 0; y < h; y++) {
      seed(0, y);
      seed(w - 1, y);
    }

    const List<int> dx4 = <int>[1, -1, 0, 0];
    const List<int> dy4 = <int>[0, 0, 1, -1];
    while (queue.isNotEmpty) {
      final int cur = queue.removeFirst();
      final int cx = cur % w;
      final int cy = cur ~/ w;
      for (int d = 0; d < 4; d++) {
        final int nx = cx + dx4[d];
        final int ny = cy + dy4[d];
        if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
        final int nIdx = ny * w + nx;
        if (!isBg[nIdx] && matches(nx, ny)) {
          isBg[nIdx] = true;
          queue.add(nIdx);
        }
      }
    }

    for (int i = 0; i < w * h; i++) {
      if (isBg[i]) {
        rgba.setPixelRgba(i % w, i ~/ w, 0, 0, 0, 0);
      }
    }

    // Single-pass edge decontamination on pixels bordering removed white bg.
    final double bgLum = 0.299 * bgR + 0.587 * bgG + 0.114 * bgB;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final int idx = y * w + x;
        if (isBg[idx]) continue;
        bool touchesBg = false;
        for (int d = 0; d < 4; d++) {
          final int nx = x + dx4[d];
          final int ny = y + dy4[d];
          if (nx >= 0 && nx < w && ny >= 0 && ny < h && isBg[ny * w + nx]) {
            touchesBg = true;
            break;
          }
        }
        if (!touchesBg) continue;
        final img.Pixel px = rgba.getPixel(x, y);
        final int r = px.r.toInt();
        final int g = px.g.toInt();
        final int b = px.b.toInt();
        final int sat =
            math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
        final double lum = 0.299 * r + 0.587 * g + 0.114 * b;
        if (lum > 180 && sat <= 20) {
          final double a = ((bgLum - lum) / math.max(20.0, bgLum - 180.0))
              .clamp(0.0, 1.0);
          final int ai = (a * 255).round();
          if (ai < 20) {
            rgba.setPixelRgba(x, y, 0, 0, 0, 0);
          } else {
            final double effA = math.max(a, 0.25);
            rgba.setPixelRgba(
              x,
              y,
              ((r - (1.0 - a) * bgR) / effA).round().clamp(0, 255),
              ((g - (1.0 - a) * bgG) / effA).round().clamp(0, 255),
              ((b - (1.0 - a) * bgB) / effA).round().clamp(0, 255),
              ai,
            );
          }
        }
      }
    }
  }

  Future<void> deleteManagedCustomCamera(String path) async {
    if (path.isEmpty) return;
    try {
      final Directory dir = await _customCamerasDirectory();
      if (!p.isWithin(dir.path, p.normalize(path))) return;
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static List<Map<String, dynamic>> customCamerasToJson(
    List<CustomCameraTemplate> templates,
  ) => templates
      .map(
        (CustomCameraTemplate t) => <String, dynamic>{
          'id': t.id,
          'brand': t.brand,
          'model': t.model,
          'filePath': t.filePath,
          'aspect': t.aspect,
          if (t.hasScreen)
            'screen': <double>[
              t.screen.left,
              t.screen.top,
              t.screen.width,
              t.screen.height,
            ],
        },
      )
      .toList(growable: false);

  static List<CustomCameraTemplate> customCamerasFromJson(dynamic raw) {
    if (raw is! List) return const <CustomCameraTemplate>[];
    final List<CustomCameraTemplate> result = <CustomCameraTemplate>[];
    final Set<String> seenIds = <String>{};
    for (final dynamic item in raw) {
      if (item is! Map) continue;
      final Object? id = item['id'];
      final Object? model = item['model'];
      final Object? filePath = item['filePath'];
      final Object? aspect = item['aspect'];
      if (id is! String ||
          id.isEmpty ||
          model is! String ||
          model.trim().isEmpty ||
          filePath is! String ||
          filePath.isEmpty ||
          aspect is! num ||
          !aspect.isFinite ||
          aspect <= 0.05) {
        continue;
      }
      final String brand = item['brand'] is String
          ? (item['brand'] as String).trim()
          : '';
      Rect screen = Rect.zero;
      final Object? rawScreen = item['screen'];
      if (rawScreen is List &&
          rawScreen.length >= 4 &&
          rawScreen[0] is num &&
          rawScreen[1] is num &&
          rawScreen[2] is num &&
          rawScreen[3] is num) {
        final double l = (rawScreen[0] as num).toDouble().clamp(0.0, 0.92);
        final double t = (rawScreen[1] as num).toDouble().clamp(0.0, 0.92);
        final double sw = (rawScreen[2] as num).toDouble().clamp(0.0, 1.0 - l);
        final double sh = (rawScreen[3] as num).toDouble().clamp(0.0, 1.0 - t);
        if (sw >= 0.08 && sh >= 0.08) {
          screen = Rect.fromLTWH(l, t, sw, sh);
        }
      }
      if (seenIds.add(id)) {
        result.add(
          CustomCameraTemplate(
            id: id,
            brand: brand,
            model: model.trim(),
            filePath: filePath,
            aspect: aspect.toDouble(),
            screen: screen,
          ),
        );
      }
    }
    return result;
  }

  static List<Map<String, dynamic>> customFontsToJson(
    List<CustomFontEntry> fonts,
  ) => fonts
      .map(
        (CustomFontEntry f) => <String, dynamic>{
          'id': f.id,
          'name': f.name,
          'path': f.path,
        },
      )
      .toList(growable: false);

  static List<CustomFontEntry> customFontsFromJson(dynamic raw) {
    if (raw is! List) return const <CustomFontEntry>[];
    final List<CustomFontEntry> result = <CustomFontEntry>[];
    final Set<String> seenIds = <String>{};
    for (final dynamic item in raw) {
      if (item is! Map) continue;
      final Object? id = item['id'];
      final Object? name = item['name'];
      final Object? path = item['path'];
      if (id is! String ||
          id.isEmpty ||
          name is! String ||
          name.isEmpty ||
          path is! String ||
          path.isEmpty) {
        continue;
      }
      if (seenIds.add(id)) {
        result.add(CustomFontEntry(id: id, name: name, path: path));
      }
    }
    return result;
  }

  Future<void> deleteManagedFile(PhotoItem photo) async {
    if (photo.managed) {
      try {
        final File file = File(photo.path);
        if (await file.exists()) await file.delete();
      } catch (_) {
        // A locked library file can be cleaned up on a later run.
      }
    }
    final String? motionPath = photo.motionPhoto?.videoPath;
    if (motionPath != null && motionPath.isNotEmpty) {
      try {
        final File videoFile = File(motionPath);
        if (await videoFile.exists()) await videoFile.delete();
      } catch (_) {
        // Best-effort sidecar video cleanup.
      }
    }
  }

  /// Removes unreferenced files left behind in the managed `photos/`,
  /// `motion/`, `fonts/`, `backgrounds/`, and `custom_cameras/` directories
  /// (e.g. after a crash). Skips files modified within [minAge] to avoid racing
  /// with in-flight imports.
  Future<int> cleanupOrphanPhotos(
    Set<String> activePaths, {
    Set<String> activeMotionPaths = const <String>{},
    Set<String> activeFontPaths = const <String>{},
    Set<String> activeBackgroundPaths = const <String>{},
    Set<String> activeCustomCameraPaths = const <String>{},
    Duration minAge = const Duration(seconds: 60),
  }) async {
    int removed = 0;
    removed += await _cleanupOrphanDir(_libraryDir, activePaths, minAge);
    removed += await _cleanupOrphanDir(_motionDir, activeMotionPaths, minAge);
    removed += await _cleanupOrphanDir(_fontsDir, activeFontPaths, minAge);
    removed += await _cleanupOrphanDir(
      _backgroundsDir,
      activeBackgroundPaths,
      minAge,
    );
    removed += await _cleanupOrphanDir(
      _customCamerasDir,
      activeCustomCameraPaths,
      minAge,
    );
    return removed;
  }

  Future<int> _cleanupOrphanDir(
    Directory? dir,
    Set<String> activePaths,
    Duration minAge,
  ) async {
    try {
      if (dir == null || !await dir.exists()) return 0;
      final Set<String> normalizedActive = activePaths
          .map((String path) => p.normalize(path).toLowerCase())
          .toSet();
      final DateTime cutoff = DateTime.now().subtract(minAge);
      int removed = 0;
      await for (final FileSystemEntity entity in dir.list(
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final String normalized = p.normalize(entity.path).toLowerCase();
        if (normalizedActive.contains(normalized)) continue;
        try {
          final FileStat stat = await entity.stat();
          if (stat.modified.isAfter(cutoff)) continue;
          await entity.delete();
          removed++;
        } catch (_) {
          // Best-effort cleanup only.
        }
      }
      return removed;
    } catch (_) {
      return 0;
    }
  }

  static Map<String, dynamic> motionPhotoToJson(MotionPhotoData data) =>
      <String, dynamic>{
        'videoPath': data.videoPath,
        'presentationTimestampUs': data.presentationTimestampUs,
        'durationMs': data.durationMs,
        'width': data.width,
        'height': data.height,
        'hasAudio': data.hasAudio,
      };

  static MotionPhotoData? motionPhotoFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final String? videoPath = raw['videoPath'] as String?;
    if (videoPath == null || videoPath.isEmpty) return null;
    return MotionPhotoData(
      videoPath: videoPath,
      presentationTimestampUs:
          (raw['presentationTimestampUs'] as num?)?.toInt() ?? 0,
      durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
      width: (raw['width'] as num?)?.toInt() ?? 0,
      height: (raw['height'] as num?)?.toInt() ?? 0,
      hasAudio: raw['hasAudio'] == true,
    );
  }

  static Map<String, dynamic> styleToJson(StyleSettings style) {
    final WatermarkSettings wm = style.watermark;
    return <String, dynamic>{
      'mode': style.mode.name,
      'cameraId': style.cameraId,
      'cameraScale': style.cameraScale,
      'showTitle': style.showTitle,
      'showSubtitle': style.showSubtitle,
      'showCameraLens': style.showCameraLens,
      'showCameraDate': style.showCameraDate,
      'showCameraLocation': style.showCameraLocation,
      'title': style.title,
      'subtitle': style.subtitle,
      'cameraLocation': style.cameraLocation,
      'cameraFieldOrder': style.cameraFieldOrder
          .map((CameraTextField f) => f.name)
          .toList(),
      'titleScale': style.titleScale,
      'subtitleScale': style.subtitleScale,
      'screenFit': style.screenFit == ScreenFitMode.fit ? 'fit' : 'fill',
      'screenGlare': style.screenGlare,
      'topColor': style.topColor.toARGB32(),
      'cameraBgStyle': style.cameraBgStyle.name,
      'cameraBgBlur': style.cameraBgBlur,
      if (style.cameraBgImagePath.isNotEmpty)
        'cameraBgImagePath': style.cameraBgImagePath,
      'landscapeLayout': style.landscapeLayout.name,
      'portraitLayout': style.portraitLayout.name,
      'portraitOrder': style.portraitOrder.name,
      'portraitCameraOrientation': style.portraitCameraOrientation.name,
      'cameraOnly': style.cameraOnly,
      'soloCameraAspect': style.soloCameraAspect.name,
      'soloCameraOrientation': style.soloCameraOrientation.name,
      if (style.cameraFont != WatermarkFont.system)
        'cameraFont': style.cameraFont.name,
      if (style.cameraCustomFontFamily.isNotEmpty)
        'cameraCustomFontFamily': style.cameraCustomFontFamily,
      'cameraBold': style.cameraBold,
      'cameraItalic': style.cameraItalic,
      'watermark': <String, dynamic>{
        'layout': wm.layout.name,
        'font': wm.font.name,
        if (wm.customFontFamily.isNotEmpty)
          'customFontFamily': wm.customFontFamily,
        'bgStyle': wm.bgStyle.name,
        'bgColor': wm.bgColor.toARGB32(),
        'bgBlur': wm.bgBlur,
        'aspect': wm.aspect.name,
        'photoWidthRatio': wm.photoWidthRatio,
        'showRadius': wm.showRadius,
        'cornerRadius': wm.cornerRadius,
        'showShadow': wm.showShadow,
        'shadowBlur': wm.shadowBlur,
        'fieldOrder': wm.fieldOrder.map((WatermarkField f) => f.name).toList(),
        'enabledFields': wm.enabledFields
            .map((WatermarkField f) => f.name)
            .toList(),
        'customText': wm.customText,
        'textColor': ?wm.textColor?.toARGB32(),
        'use35mmFocal': wm.use35mmFocal,
        'textScale': wm.textScale,
        'bold': wm.bold,
        'italic': wm.italic,
        'filmEdge': <String, dynamic>{
          'stock': wm.filmEdge.stock.name,
          'format': wm.filmEdge.format.name,
          'viewMode': wm.filmEdge.viewMode.name,
          'sprocketBg': wm.filmEdge.sprocketBg.name,
          'frameNumber': wm.filmEdge.frameNumber,
          'edgeFog': wm.filmEdge.edgeFog,
          'lightLeak': wm.filmEdge.lightLeak,
          'cameraSeed': wm.filmEdge.cameraSeed,
          'frameSeed': wm.filmEdge.frameSeed,
          'customEdgeText': wm.filmEdge.customEdgeText,
          if (wm.filmEdge.hasCustomCropAlign)
            'cropAlign': <double>[
              wm.filmEdge.cropAlign.dx,
              wm.filmEdge.cropAlign.dy,
            ],
        },
        'dateBack': <String, dynamic>{
          'enabled': wm.dateBack.enabled,
          'style': wm.dateBack.style.name,
          'dateOrder': wm.dateBack.dateOrder.name,
          'position': wm.dateBack.position.name,
          'corner': wm.dateBack.corner.name,
          'showShootingData': wm.dateBack.showShootingData,
          'scale': wm.dateBack.scale,
          'intensity': wm.dateBack.intensity,
          'customText': wm.dateBack.customText,
        },
      },
      'collage': <String, dynamic>{
        'template': style.collage.template.name,
        'aspect': style.collage.aspect.name,
        'bgColor': style.collage.bgColor.toARGB32(),
        'outerPadding': style.collage.outerPadding,
        'spacing': style.collage.spacing,
        'cornerRadius': style.collage.cornerRadius,
        if (style.collage.preferredOuterPadding != null)
          'preferredOuterPadding': style.collage.preferredOuterPadding,
        if (style.collage.preferredSpacing != null)
          'preferredSpacing': style.collage.preferredSpacing,
        if (style.collage.preferredCornerRadius != null)
          'preferredCornerRadius': style.collage.preferredCornerRadius,
        if (style.collage.preferredBgColor != null)
          'preferredBgColor': style.collage.preferredBgColor!.toARGB32(),
        'showHeader': style.collage.showHeader,
        'headerTitle': style.collage.headerTitle,
        'showNumbers': style.collage.showNumbers,
        'showBeforeAfterLabels': style.collage.showBeforeAfterLabels,
        'beforeLabel': style.collage.beforeLabel,
        'afterLabel': style.collage.afterLabel,
        if (style.collage.font != WatermarkFont.system)
          'font': style.collage.font.name,
        if (style.collage.customFontFamily.isNotEmpty)
          'customFontFamily': style.collage.customFontFamily,
        if (style.collage.cellCropAlign.isNotEmpty)
          'cellCropAlign': style.collage.cellCropAlign.map(
            (String k, Offset v) => MapEntry<String, List<double>>(
              k,
              <double>[v.dx, v.dy],
            ),
          ),
      },
    };
  }

  static T _enumOf<T extends Enum>(Object? raw, List<T> values, T fallback) {
    if (raw is! String) return fallback;
    for (final T v in values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }

  static int _intOf(Object? raw, int fallback) =>
      raw is num ? raw.toInt() : fallback;

  static double _doubleOf(Object? raw, double fallback) =>
      raw is num ? raw.toDouble() : fallback;

  static bool _boolOf(Object? raw, bool fallback) => raw is bool ? raw : fallback;

  static String _strOf(Object? raw, String fallback) =>
      raw is String ? raw : fallback;

  static Color _colorOf(Object? raw, Color fallback) =>
      raw is num ? Color(raw.toInt()) : fallback;

  static StyleSettings styleFromJson(dynamic raw) {
    final StyleSettings style = StyleSettings();
    if (raw is! Map) return style;
    style
      ..mode = _enumOf(raw['mode'], ComposeMode.values, style.mode)
      ..cameraId = raw['cameraId'] is String
          ? CameraCatalog.find(raw['cameraId'] as String).id
          : style.cameraId
      ..cameraScale = _doubleOf(raw['cameraScale'], style.cameraScale)
      ..showTitle = _boolOf(raw['showTitle'], style.showTitle)
      ..showSubtitle = _boolOf(raw['showSubtitle'], style.showSubtitle)
      ..showCameraLens = _boolOf(raw['showCameraLens'], style.showCameraLens)
      ..showCameraDate = _boolOf(raw['showCameraDate'], style.showCameraDate)
      ..showCameraLocation = _boolOf(
        raw['showCameraLocation'],
        style.showCameraLocation,
      )
      ..title = _strOf(raw['title'], style.title)
      ..subtitle = _strOf(raw['subtitle'], style.subtitle)
      ..cameraLocation = _strOf(raw['cameraLocation'], style.cameraLocation)
      ..titleScale = _doubleOf(raw['titleScale'], style.titleScale)
      ..subtitleScale = _doubleOf(raw['subtitleScale'], style.subtitleScale)
      ..screenFit = raw['screenFit'] == 'fit' ? ScreenFitMode.fit : ScreenFitMode.fill
      ..screenGlare = _boolOf(raw['screenGlare'], style.screenGlare)
      ..topColor = _colorOf(raw['topColor'], style.topColor)
      ..cameraBgStyle = _enumOf(
        raw['cameraBgStyle'],
        CameraBgStyle.values,
        style.cameraBgStyle,
      )
      ..cameraBgBlur = _doubleOf(raw['cameraBgBlur'], style.cameraBgBlur)
      ..cameraBgImagePath = _strOf(
        raw['cameraBgImagePath'],
        style.cameraBgImagePath,
      )
      ..landscapeLayout = _enumOf(
        raw['landscapeLayout'],
        LandscapePosterLayout.values,
        style.landscapeLayout,
      )
      ..portraitLayout = _enumOf(
        raw['portraitLayout'],
        PortraitPosterLayout.values,
        style.portraitLayout,
      )
      ..portraitOrder = _enumOf(
        raw['portraitOrder'],
        PortraitSplitOrder.values,
        style.portraitOrder,
      )
      ..portraitCameraOrientation = _enumOf(
        raw['portraitCameraOrientation'],
        PortraitCameraOrientation.values,
        style.portraitCameraOrientation,
      )
      ..cameraOnly = _boolOf(raw['cameraOnly'], style.cameraOnly)
      ..soloCameraAspect = _enumOf(
        raw['soloCameraAspect'],
        SoloCameraAspect.values,
        style.soloCameraAspect,
      )
      ..soloCameraOrientation = _enumOf(
        raw['soloCameraOrientation'],
        PortraitCameraOrientation.values,
        style.soloCameraOrientation,
      )
      ..cameraFont = _enumOf(
        raw['cameraFont'],
        WatermarkFont.values,
        style.cameraFont,
      )
      ..cameraCustomFontFamily = _strOf(
        raw['cameraCustomFontFamily'],
        style.cameraCustomFontFamily,
      )
      ..cameraBold = _boolOf(raw['cameraBold'], style.cameraBold)
      ..cameraItalic = _boolOf(raw['cameraItalic'], style.cameraItalic);
    if (raw['cameraFieldOrder'] is List) {
      final List<CameraTextField> order = <CameraTextField>[];
      for (final dynamic item in raw['cameraFieldOrder'] as List<dynamic>) {
        final CameraTextField? f = CameraTextField.values
            .where((CameraTextField e) => e.name == item)
            .firstOrNull;
        if (f != null && !order.contains(f)) order.add(f);
      }
      style.cameraFieldOrder = order;
    }

    final dynamic rawWm = raw['watermark'];
    if (rawWm is Map) {
      // Released-state migration (v1.1.8 -> v1.1.9): film mode moved from
      // watermark.layout == 'film' to top-level ComposeMode.film.
      if (rawWm['layout'] == 'film' && style.mode == ComposeMode.watermark) {
        style.mode = ComposeMode.film;
      }
      final WatermarkSettings wm = style.watermark;
      wm
        ..layout = _enumOf(rawWm['layout'], WatermarkLayout.values, wm.layout)
        ..font = _enumOf(rawWm['font'], WatermarkFont.values, wm.font)
        ..customFontFamily = _strOf(
          rawWm['customFontFamily'],
          wm.customFontFamily,
        )
        ..bgStyle = rawWm['bgStyle'] == WatermarkBgStyle.solid.name
            ? WatermarkBgStyle.solid
            : WatermarkBgStyle.blur
        ..bgColor = _colorOf(rawWm['bgColor'], wm.bgColor)
        ..bgBlur = _doubleOf(rawWm['bgBlur'], wm.bgBlur)
        ..aspect = _enumOf(rawWm['aspect'], WatermarkAspect.values, wm.aspect)
        ..photoWidthRatio = _doubleOf(rawWm['photoWidthRatio'], wm.photoWidthRatio)
        ..showRadius = _boolOf(rawWm['showRadius'], wm.showRadius)
        ..cornerRadius = _doubleOf(rawWm['cornerRadius'], wm.cornerRadius)
        ..showShadow = _boolOf(rawWm['showShadow'], wm.showShadow)
        ..shadowBlur = _doubleOf(rawWm['shadowBlur'], wm.shadowBlur)
        ..customText = _strOf(rawWm['customText'], wm.customText)
        ..textColor = rawWm['textColor'] is num
            ? Color((rawWm['textColor'] as num).toInt())
            : null
        ..use35mmFocal = _boolOf(rawWm['use35mmFocal'], wm.use35mmFocal)
        ..textScale = _doubleOf(rawWm['textScale'], wm.textScale)
        ..bold = _boolOf(rawWm['bold'], wm.bold)
        ..italic = _boolOf(rawWm['italic'], wm.italic);
      if (rawWm['fieldOrder'] is List) {
        final List<WatermarkField> order = <WatermarkField>[];
        for (final dynamic item in rawWm['fieldOrder'] as List<dynamic>) {
          final WatermarkField? f = WatermarkField.values
              .where((WatermarkField e) => e.name == item)
              .firstOrNull;
          if (f != null && !order.contains(f)) order.add(f);
        }
        wm.fieldOrder = order;
      }
      if (rawWm['enabledFields'] is List) {
        wm.enabledFields = <WatermarkField>{
          for (final dynamic item in rawWm['enabledFields'] as List<dynamic>)
            for (final WatermarkField f in WatermarkField.values)
              if (f.name == item) f,
        };
      }
      final dynamic rawFilm = rawWm['filmEdge'];
      if (rawFilm is Map) {
        wm.filmEdge
          ..stock = _enumOf(rawFilm['stock'], FilmStockId.values, wm.filmEdge.stock)
          ..format = _enumOf(rawFilm['format'], FilmFormat.values, wm.filmEdge.format)
          ..viewMode = _enumOf(
            rawFilm['viewMode'],
            FilmViewMode.values,
            wm.filmEdge.viewMode,
          )
          ..sprocketBg = _enumOf(
            rawFilm['sprocketBg'],
            FilmSprocketBg.values,
            wm.filmEdge.sprocketBg,
          )
          ..frameNumber = _intOf(rawFilm['frameNumber'], wm.filmEdge.frameNumber)
          ..edgeFog = _doubleOf(rawFilm['edgeFog'], wm.filmEdge.edgeFog)
          ..lightLeak = _doubleOf(rawFilm['lightLeak'], wm.filmEdge.lightLeak)
          ..cameraSeed = _intOf(rawFilm['cameraSeed'], wm.filmEdge.cameraSeed)
          ..frameSeed = _intOf(rawFilm['frameSeed'], wm.filmEdge.frameSeed)
          ..customEdgeText = _strOf(
            rawFilm['customEdgeText'],
            wm.filmEdge.customEdgeText,
          );
        final dynamic rawCrop = rawFilm['cropAlign'];
        if (rawCrop is List &&
            rawCrop.length >= 2 &&
            rawCrop[0] is num &&
            rawCrop[1] is num) {
          wm.filmEdge.cropAlign = Offset(
            (rawCrop[0] as num).toDouble(),
            (rawCrop[1] as num).toDouble(),
          );
        }
      }
      final dynamic rawDate = rawWm['dateBack'];
      if (rawDate is Map) {
        final bool legacyDataStyle = rawDate['style'] == 'data';
        wm.dateBack
          ..enabled = _boolOf(rawDate['enabled'], wm.dateBack.enabled)
          ..style = legacyDataStyle
              ? DateBackStyle.lcd
              : _enumOf(
                  rawDate['style'],
                  DateBackStyle.values,
                  wm.dateBack.style,
                )
          ..dateOrder = _enumOf(
            rawDate['dateOrder'],
            DateBackOrder.values,
            wm.dateBack.dateOrder,
          )
          ..position = _enumOf(
            rawDate['position'],
            DateBackPosition.values,
            wm.dateBack.position,
          )
          ..corner = _enumOf(
            rawDate['corner'],
            DateBackCorner.values,
            wm.dateBack.corner,
          )
          ..showShootingData = legacyDataStyle
              ? true
              : _boolOf(
                  rawDate['showShootingData'],
                  wm.dateBack.showShootingData,
                )
          ..scale = _doubleOf(rawDate['scale'], wm.dateBack.scale)
          ..intensity = _doubleOf(rawDate['intensity'], wm.dateBack.intensity)
          ..customText = _strOf(rawDate['customText'], wm.dateBack.customText);
      }
    }

    final dynamic rawCol = raw['collage'];
    if (rawCol is Map) {
      final CollageSettings col = style.collage;
      final Object? rawTpl = rawCol['template'];
      col
        ..template = rawTpl == 'grid9Dark'
            ? CollageTemplate.grid9
            : _enumOf(rawTpl, CollageTemplate.values, col.template)
        ..aspect = _enumOf(rawCol['aspect'], CollageAspect.values, col.aspect)
        ..bgColor = _colorOf(rawCol['bgColor'], col.bgColor)
        ..outerPadding = _doubleOf(rawCol['outerPadding'], col.outerPadding)
        ..spacing = _doubleOf(rawCol['spacing'], col.spacing)
        ..cornerRadius = _doubleOf(rawCol['cornerRadius'], col.cornerRadius)
        ..preferredOuterPadding = (rawCol['preferredOuterPadding'] as num?)?.toDouble()
        ..preferredSpacing = (rawCol['preferredSpacing'] as num?)?.toDouble()
        ..preferredCornerRadius = (rawCol['preferredCornerRadius'] as num?)?.toDouble()
        ..preferredBgColor = rawCol['preferredBgColor'] is num
            ? Color((rawCol['preferredBgColor'] as num).toInt())
            : null
        ..showHeader = _boolOf(rawCol['showHeader'], col.showHeader)
        ..headerTitle = _strOf(rawCol['headerTitle'], col.headerTitle)
        ..showNumbers = _boolOf(rawCol['showNumbers'], col.showNumbers)
        ..showBeforeAfterLabels = _boolOf(
          rawCol['showBeforeAfterLabels'],
          col.showBeforeAfterLabels,
        )
        ..beforeLabel = _strOf(rawCol['beforeLabel'], col.beforeLabel)
        ..afterLabel = _strOf(rawCol['afterLabel'], col.afterLabel)
        ..font = _enumOf(rawCol['font'], WatermarkFont.values, col.font)
        ..customFontFamily = _strOf(
          rawCol['customFontFamily'],
          col.customFontFamily,
        );
      if (rawCol['cellCropAlign'] is Map) {
        final Map<String, Offset> parsed = <String, Offset>{};
        (rawCol['cellCropAlign'] as Map<dynamic, dynamic>).forEach((
          dynamic key,
          dynamic val,
        ) {
          if (key is String && val is List && val.length >= 2) {
            if (val[0] is num && val[1] is num) {
              parsed[key] = Offset(
                (val[0] as num).toDouble(),
                (val[1] as num).toDouble(),
              );
            }
          }
        });
        col.cellCropAlign = parsed;
      }
    }
    style.clamp();
    return style;
  }

  static List<String> cameraIdsFrom(dynamic raw) {
    if (raw is! List) return const <String>[];
    final List<String> ids = <String>[];
    for (final dynamic value in raw) {
      if (value is! String) continue;
      final bool known = CameraCatalog.available.any(
        (CameraTemplate template) => template.id == value,
      );
      if (known && !ids.contains(value)) ids.add(value);
    }
    return List<String>.unmodifiable(ids);
  }
}
