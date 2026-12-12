import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('catalog contains digital back-view and film front-view templates', () {
    final ids = CameraCatalog.all.map((template) => template.id).toSet();
    expect(CameraCatalog.all.length, 119);
    expect(ids.length, CameraCatalog.all.length);
    expect(ids, contains('lumix-gm1'));
    expect(ids, contains('lumix-gm1-s'));
    expect(ids, contains('lumix-gm1-o'));
    expect(ids, contains('sony-zv-e10-ii'));
    expect(ids, contains('ricoh-gx100'));
    expect(ids, contains('fujifilm-x-e1'));
    expect(ids, contains('sony-a7'));
    expect(ids, contains('nikon-d610'));
    expect(ids, contains('fujifilm-x-t4'));
    expect(ids, contains('fujifilm-x-t4-s'));
    expect(ids, contains('leica-m-typ-240-s'));
    expect(ids, contains('sony-nex-7'));
    expect(ids, contains('nikon-z5'));
    expect(ids, contains('nikon-z70'));
    expect(ids, contains('fujifilm-x-t6'));
    expect(ids, contains('fujifilm-x-t6-s'));
    expect(ids, contains('leica-cl'));
    expect(ids, contains('canon-eos-5d-mark-ii'));
    expect(ids, contains('canon-eos-5d-mark-iii'));
    expect(ids, contains('olympus-em5-ii-b'));
    expect(ids, contains('canon-eos-r50-v-w'));
    expect(ids, contains('canon-eos-r7'));
    expect(ids, contains('nikon-z50'));
    expect(ids, contains('nikon-d7200'));
    expect(ids, contains('fujifilm-x-t5-s'));
    expect(ids, contains('lumix-s9-g'));
    expect(ids, contains('lumix-s5iix'));
    expect(ids, contains('canon-eos-r50-v'));
    expect(ids, contains('hasselblad-x2d-ii-100c'));
    expect(ids, contains('leica-m11'));
    expect(ids, contains('om-system-om5'));
    expect(ids, isNot(contains('nikon-fe')));
    expect(ids, contains('ricoh-gr4'));
    expect(ids, contains('ricoh-gr3x'));
    expect(ids, contains('canon-eos-6d'));
    expect(ids, contains('canon-eos-r5c'));
    expect(ids, contains('canon-eos-r6-mark-ii'));
    expect(ids, contains('canon-powershot-v1'));
    expect(ids, contains('canon-sx220'));
    expect(ids, contains('leica-q3'));
    expect(ids, contains('olympus-em5-ii'));
    expect(ids, contains('om-system-om3'));
    expect(ids, contains('fujifilm-x-h2'));
    expect(ids, contains('nikon-z30'));
    expect(ids, contains('nikon-z5ii-c'));
    expect(ids, contains('nikon-z9'));
    expect(ids, contains('sony-zv-e10'));
    expect(ids, contains('sony-a7-v'));
    expect(ids, contains('sony-a7r-v'));
    expect(ids, contains('sony-a6700'));
    expect(ids, contains('lumix-s5'));
    expect(ids, contains('lumix-s5ii'));
    expect(ids, contains('lumix-s1r2'));
    expect(ids, contains('lumix-s1m2'));
    expect(ids, contains('lumix-s1h'));
    for (final String filmId in const <String>[
      'canon-ae1-film',
      'contax-g1-film',
      'contax-t2-film',
      'nikon-f3-film',
      'leica-m6-film',
      'nikon-fm2-film',
      'olympus-om1-film',
      'olympus-35-rc-film',
      'nikon-fe-film',
      'nikon-f80-film',
      'pentax-17-film',
      'rollei-35af-film',
      'olympus-mju-ii-film',
      'hasselblad-500cm-film',
      'minolta-x700-film',
    ]) {
      expect(ids, contains(filmId));
      final CameraTemplate film = CameraCatalog.find(filmId);
      expect(film.category, CameraCategory.film);
      expect(film.isFilm, isTrue);
      expect(film.hasScreen, isFalse);
    }
  });

  test('every template has valid aspect and normalized screen bounds when present', () {
    for (final template in CameraCatalog.all) {
      expect(template.aspect, greaterThan(0), reason: template.id);
      expect(template.screen.left, inInclusiveRange(0, 1), reason: template.id);
      expect(template.screen.top, inInclusiveRange(0, 1), reason: template.id);
      expect(
        template.screen.right,
        inInclusiveRange(0, 1),
        reason: template.id,
      );
      expect(
        template.screen.bottom,
        inInclusiveRange(0, 1),
        reason: template.id,
      );
      if (template.hasScreen) {
        expect(template.screen.width, greaterThan(0), reason: template.id);
        expect(template.screen.height, greaterThan(0), reason: template.id);
      }
      expect(
        template.asset,
        startsWith('assets/cameras/'),
        reason: template.id,
      );
    }
  });

  test('α7C II, α6700, S9, S5, S1R2, S1M2 and Z9 keep edge-to-edge screens', () {
    for (final id in <String>[
      'sony-a7c2',
      'sony-a7c2-s',
      'sony-a6700',
      'lumix-s9',
      'lumix-s9-s',
      'lumix-s5',
      'lumix-s1r2',
      'lumix-s1m2',
      'lumix-s1h',
      'lumix-gm1',
      'lumix-gm1-s',
      'lumix-gm1-o',
      'nikon-z9',
      'canon-eos-r5c',
      'canon-eos-r6-mark-ii',
      'canon-powershot-v1',
      'canon-sx220',
      'sony-a7-v',
      'sony-a7r-v',
      'ricoh-gr3x',
      'leica-q3',
      'olympus-em5-ii',
      'om-system-om3',
    ]) {
      expect(CameraCatalog.find(id).screenInset, 0, reason: id);
    }
    expect(CameraCatalog.find('nikon-z5ii-c').screenInset, 0.06);
  });

  test('every camera WebP asset exists on disk, meets size/dimension spec, and decodes cleanly', () async {
    const int maxCameraBytes = 220 * 1024;
    const int maxCameraLongEdge = 960;
    final Set<String> checkedAssets = <String>{};
    for (final CameraTemplate template in CameraCatalog.all) {
      expect(template.asset, endsWith('.webp'), reason: template.id);
      final File file = File(template.asset);
      expect(file.existsSync(), isTrue, reason: '${template.id}: ${template.asset}');
      if (checkedAssets.add(template.asset)) {
        final Uint8List bytes = file.readAsBytesSync();
        expect(
          bytes.length,
          lessThanOrEqualTo(maxCameraBytes),
          reason: '${template.id} (${template.asset}) exceeds 220 KB spec: ${bytes.length} B',
        );
        final ({int width, int height})? dim = _readWebpDimensions(bytes);
        expect(dim, isNotNull, reason: '${template.id}: invalid WebP header');
        expect(
          dim!.width <= maxCameraLongEdge && dim.height <= maxCameraLongEdge,
          isTrue,
          reason: '${template.id} (${dim.width}x${dim.height}) exceeds 960px long edge spec',
        );
      }
    }
    for (final String id in const <String>[
      'ricoh-gr4',
      'ricoh-gr3x',
      'lumix-s9-s',
      'lumix-s1h',
      'lumix-gm1',
      'lumix-gm1-s',
      'lumix-gm1-o',
      'sony-a6700',
      'sony-a7-v',
      'sony-a7r-v',
      'leica-q3',
      'leica-m6-film',
      'olympus-em5-ii',
      'om-system-om3',
      'canon-eos-r5c',
      'canon-eos-r6-mark-ii',
      'canon-powershot-v1',
      'canon-sx220',
      'contax-g1-film',
      'pentax-17-film',
      'rollei-35af-film',
      'olympus-mju-ii-film',
      'hasselblad-500cm-film',
      'minolta-x700-film',
      'fujifilm-x-t5-s',
      'lumix-s9-g',
      'lumix-s5iix',
      'canon-eos-1dx-mark-iii',
      'canon-eos-r50-v',
      'nikon-d7200',
      'nikon-d750',
      'nikon-d810',
      'sony-zv-e10',
      'sony-zv-e10-ii',
      'sony-rx100m7',
      'hasselblad-907x',
      'hasselblad-x2d-ii-100c',
      'leica-m11',
      'om-system-om5',
      'canon-eos-r7',
      'nikon-z50',
      'canon-eos-r50-v-w',
      'canon-eos-5d-mark-iii',
      'canon-eos-5d-mark-ii',
      'olympus-em5-ii-b',
      'fujifilm-x-t6',
      'fujifilm-x-t6-s',
      'nikon-z5',
      'nikon-z70',
      'sony-nex-7',
      'leica-cl',
      'leica-m-typ-240-s',
      'nikon-d610',
      'fujifilm-x-t4',
      'fujifilm-x-t4-s',
      'sony-a7',
      'ricoh-gx100',
      'fujifilm-x-e1',
      'olympus-35-rc-film',
    ]) {
      final CameraTemplate tpl = CameraCatalog.find(id);
      final Uint8List bytes = await File(tpl.asset).readAsBytes();
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      try {
        expect(frame.image.width, greaterThan(200), reason: id);
        expect(frame.image.height, greaterThan(100), reason: id);
      } finally {
        frame.image.dispose();
        codec.dispose();
      }
    }
  });

  test('CameraCatalog LRU cache bounds resident full-res images and protects pinned body', () async {
    final int previousLimit = CameraCatalog.maxCachedFullImages;
    CameraCatalog.clearCacheForTesting();
    CameraCatalog.maxCachedFullImages = 2;
    try {
      CameraCatalog.pin('ricoh-gr4');
      await CameraCatalog.loadOne('ricoh-gr4');
      await CameraCatalog.loadOne('sony-a6700');
      await CameraCatalog.loadOne('leica-m6-film');

      expect(CameraCatalog.images.length, 2);
      // Pinned body must never be evicted; oldest unpinned body (sony-a6700) is evicted.
      expect(CameraCatalog.images.containsKey('ricoh-gr4'), isTrue);
      expect(CameraCatalog.images.containsKey('leica-m6-film'), isTrue);
      expect(CameraCatalog.images.containsKey('sony-a6700'), isFalse);
    } finally {
      CameraCatalog.maxCachedFullImages = previousLimit;
      CameraCatalog.clearCacheForTesting();
    }
  });

  test('CameraCatalog.loadOne(onlyIfPinned: true) skips stale queued decodes and honors export upgrades', () async {
    CameraCatalog.clearCacheForTesting();
    try {
      CameraCatalog.pin('ricoh-gr4');
      final Future<ui.Image?> stale = CameraCatalog.loadOne(
        'sony-a6700',
        onlyIfPinned: true,
      );
      expect(await stale, isNull);
      expect(CameraCatalog.images.containsKey('sony-a6700'), isFalse);

      // Concurrent coalescing: queue A (pinned), then B (onlyIfPinned), then
      // move pin to C before B starts -> B is skipped, while an explicit export
      // call (onlyIfPinned: false) upgrades D via _requiredIds and decodes it.
      CameraCatalog.pin('nikon-z8');
      final Future<ui.Image?> first = CameraCatalog.loadOne(
        'nikon-z8',
        onlyIfPinned: true,
      );
      final Future<ui.Image?> skipped = CameraCatalog.loadOne(
        'canon-eos-r5',
        onlyIfPinned: true,
      );
      final Future<ui.Image?> upgraded = CameraCatalog.loadOne(
        'sony-a6700',
        onlyIfPinned: true,
      );
      // Export caller upgrades sony-a6700 to required before its turn runs.
      final Future<ui.Image?> exportReq = CameraCatalog.loadOne('sony-a6700');
      CameraCatalog.pin('leica-m6-film');
      final Future<ui.Image?> finalPinned = CameraCatalog.loadOne(
        'leica-m6-film',
        onlyIfPinned: true,
      );

      await first;
      expect(await skipped, isNull);
      expect(CameraCatalog.images.containsKey('canon-eos-r5'), isFalse);
      expect(await upgraded, isNotNull);
      expect(await exportReq, isNotNull);
      expect(CameraCatalog.images.containsKey('sony-a6700'), isTrue);
      expect(await finalPinned, isNotNull);
      expect(CameraCatalog.images.containsKey('leica-m6-film'), isTrue);
    } finally {
      CameraCatalog.clearCacheForTesting();
    }
  });
}

/// Parses canvas dimensions from RIFF/WEBP headers (`VP8X`, `VP8L`, or `VP8 `).
({int width, int height})? _readWebpDimensions(Uint8List bytes) {
  if (bytes.length < 30) return null;
  if (bytes[0] != 0x52 ||
      bytes[1] != 0x49 ||
      bytes[2] != 0x46 ||
      bytes[3] != 0x46 ||
      bytes[8] != 0x57 ||
      bytes[9] != 0x45 ||
      bytes[10] != 0x42 ||
      bytes[11] != 0x50) {
    return null;
  }
  final String chunk = String.fromCharCodes(bytes.sublist(12, 16));
  if (chunk == 'VP8X') {
    final int width = 1 + (bytes[24] | (bytes[25] << 8) | (bytes[26] << 16));
    final int height = 1 + (bytes[27] | (bytes[28] << 8) | (bytes[29] << 16));
    return (width: width, height: height);
  }
  if (chunk == 'VP8L' && bytes[20] == 0x2F) {
    final int bits =
        bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
    final int width = (bits & 0x3FFF) + 1;
    final int height = ((bits >> 14) & 0x3FFF) + 1;
    return (width: width, height: height);
  }
  if (chunk == 'VP8 ' &&
      bytes[23] == 0x9D &&
      bytes[24] == 0x01 &&
      bytes[25] == 0x2A) {
    final int width = (bytes[26] | (bytes[27] << 8)) & 0x3FFF;
    final int height = (bytes[28] | (bytes[29] << 8)) & 0x3FFF;
    return (width: width, height: height);
  }
  return null;
}
