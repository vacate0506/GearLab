import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';

import 'support/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog contains unique digital back-view and film front-view templates', () {
    final Set<String> ids = CameraCatalog.all.map((CameraTemplate t) => t.id).toSet();
    expect(ids.length, CameraCatalog.all.length);
    expect(ids, isNot(contains('nikon-fe')));
    expect(
      ids,
      containsAll(<String>[
        'ricoh-gr4',
        'canon-eos-m6',
        'canon-eos-90d',
        'fujifilm-x-t30-iii-s',
        'nikon-zf-b',
        'nikon-d700',
        'nikon-d7100',
        'nikon-d800',
        'nikon-d850',
        'sony-a1-ii',
        'sony-a7r-iii',
        'sony-a7r-iv',
        'sony-a7r-vi',
        'sony-zv-e10-w',
        'lumix-gh7',
        'leica-d-lux-8-s',
        'leica-t',
        'olympus-em1x',
        'om-system-om1',
        'om-system-tg-7-r',
        'sigma-fp',
        'sigma-fp-ii',
        'dji-osmo-pocket-3',
        'dji-osmo-pocket-4',
        'dji-osmo-pocket-4-pro',
        'canon-eos-3-film',
        'leica-m6-film',
      ]),
    );

    final List<CameraTemplate> digital = CameraCatalog.all
        .where((CameraTemplate t) => !t.isFilm)
        .toList();
    final List<CameraTemplate> film = CameraCatalog.all
        .where((CameraTemplate t) => t.isFilm)
        .toList();
    expect(digital, isNotEmpty);
    expect(film.length, greaterThanOrEqualTo(16));
    expect(CameraCatalog.find('dji-osmo-pocket-3').isTallBody, isTrue);
    expect(CameraCatalog.find('ricoh-gr4').isTallBody, isFalse);
    for (final CameraTemplate body in film) {
      expect(body.category, CameraCategory.film, reason: body.id);
      expect(body.hasScreen, isFalse, reason: body.id);
    }
  });

  test('every template has valid aspect, normalized screen bounds, and inset range', () {
    for (final CameraTemplate template in CameraCatalog.all) {
      expect(template.aspect, greaterThan(0), reason: template.id);
      expect(template.screen.left, inInclusiveRange(0, 1), reason: template.id);
      expect(template.screen.top, inInclusiveRange(0, 1), reason: template.id);
      expect(template.screen.right, inInclusiveRange(0, 1), reason: template.id);
      expect(template.screen.bottom, inInclusiveRange(0, 1), reason: template.id);
      expect(template.screenInset, inInclusiveRange(0, 0.15), reason: template.id);
      if (template.hasScreen) {
        expect(template.screen.width, greaterThan(0), reason: template.id);
        expect(template.screen.height, greaterThan(0), reason: template.id);
      }
      expect(template.asset, startsWith('assets/cameras/'), reason: template.id);
    }
    expect(CameraCatalog.find('nikon-z5ii-c').screenInset, 0.06);
  });

  test('every camera WebP asset exists on disk, meets size/dimension spec, and decodes cleanly', () async {
    const int maxCameraBytes = 220 * 1024;
    const int maxCameraLongEdge = 960;
    final Set<String> checkedAssets = <String>{};
    final Map<String, String> chunkSamples = <String, String>{};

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
        final ({int width, int height, String chunk})? info = _readWebpInfo(bytes);
        expect(info, isNotNull, reason: '${template.id}: invalid WebP header');
        expect(
          info!.width <= maxCameraLongEdge && info.height <= maxCameraLongEdge,
          isTrue,
          reason: '${template.id} (${info.width}x${info.height}) exceeds 960px long edge spec',
        );
        chunkSamples.putIfAbsent(info.chunk, () => template.id);
      }
    }

    // Ensure zero orphan .webp files linger in assets/cameras/.
    final Set<String> diskWebps = Directory('assets/cameras')
        .listSync()
        .whereType<File>()
        .map((File f) => f.path.replaceAll('\\', '/'))
        .where((String p) => p.endsWith('.webp'))
        .toSet();
    expect(
      diskWebps.difference(checkedAssets),
      isEmpty,
      reason: 'Orphan .webp files found in assets/cameras/',
    );

    // Decode every encountered WebP chunk format plus key digital/film/recent bodies.
    final Set<String> decodeIds = <String>{
      ...chunkSamples.values,
      'ricoh-gr4',
      'canon-eos-m6',
      'canon-eos-rp',
      'nikon-zf-b',
      'nikon-d850',
      'sony-a7r-iii',
      'sony-a7r-iv',
      'sony-a7r-v',
      'sony-a7r-vi',
      'sony-a1-ii',
      'sony-a6700',
      'lumix-gh7',
      'leica-t',
      'olympus-em1x',
      'om-system-tg-7-r',
      'sigma-fp',
      'sigma-fp-ii',
      'dji-osmo-pocket-3',
      'dji-osmo-pocket-4',
      'dji-osmo-pocket-4-pro',
      'canon-eos-3-film',
      'nikon-z5ii-c',
      'leica-m6-film',
    };
    for (final String id in decodeIds) {
      final CameraTemplate tpl = CameraCatalog.find(id);
      final Uint8List bytes = await File(tpl.asset).readAsBytes();
      final ui.Image image = await decodeUiImage(bytes);
      try {
        expect(
          math.max(image.width, image.height),
          greaterThan(200),
          reason: id,
        );
        expect(
          math.min(image.width, image.height),
          greaterThan(100),
          reason: id,
        );
      } finally {
        image.dispose();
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

  test('CameraCatalog.loadThumb serializes decodes, skips released cards, and bounds LRU', () async {
    final int previousLimit = CameraCatalog.maxCachedThumbs;
    CameraCatalog.clearCacheForTesting();
    CameraCatalog.maxCachedThumbs = 2;
    try {
      // Unretained thumbnail skips decode immediately.
      expect(await CameraCatalog.loadThumb('sony-a7r-iv'), isNull);
      expect(CameraCatalog.thumbs.containsKey('sony-a7r-iv'), isFalse);

      CameraCatalog.retainThumb('nikon-d850');
      CameraCatalog.retainThumb('sony-a7r-iv');
      CameraCatalog.retainThumb('olympus-em1x');
      final Future<ui.Image?> d850 = CameraCatalog.loadThumb('nikon-d850');
      final Future<ui.Image?> a7r4 = CameraCatalog.loadThumb('sony-a7r-iv');
      final Future<ui.Image?> em1x = CameraCatalog.loadThumb('olympus-em1x');
      // Release middle card before its serialized turn runs so it skips cleanly.
      CameraCatalog.releaseThumb('sony-a7r-iv');

      expect(await d850, isNotNull);
      expect(await a7r4, isNull);
      expect(await em1x, isNotNull);
      expect(CameraCatalog.thumbs.containsKey('nikon-d850'), isTrue);
      expect(CameraCatalog.thumbs.containsKey('sony-a7r-iv'), isFalse);
      expect(CameraCatalog.thumbs.containsKey('olympus-em1x'), isTrue);

      // Retained cards are protected from eviction; releasing triggers trim.
      CameraCatalog.retainThumb('sony-a7r-vi');
      expect(await CameraCatalog.loadThumb('sony-a7r-vi'), isNotNull);
      expect(CameraCatalog.thumbs.length, 3);
      CameraCatalog.releaseThumb('nikon-d850');
      expect(CameraCatalog.thumbs.length, 2);
      expect(CameraCatalog.thumbs.containsKey('nikon-d850'), isFalse);

      // Releasing a deleted/unknown custom camera ID must never decrement ricoh-gr4.
      CameraCatalog.retainThumb('ricoh-gr4');
      expect(await CameraCatalog.loadThumb('ricoh-gr4'), isNotNull);
      CameraCatalog.retainThumb('custom-deleted-id');
      expect(await CameraCatalog.loadThumb('custom-deleted-id'), isNull);
      CameraCatalog.releaseThumb('custom-deleted-id');
      CameraCatalog.releaseThumb('olympus-em1x');
      CameraCatalog.releaseThumb('sony-a7r-vi');
      expect(CameraCatalog.thumbs.containsKey('ricoh-gr4'), isTrue);
    } finally {
      CameraCatalog.maxCachedThumbs = previousLimit;
      CameraCatalog.clearCacheForTesting();
    }
  });

  test('CameraCatalog.setCustomTemplates evicts thumbnails for modified or removed custom bodies', () async {
    CameraCatalog.clearCacheForTesting();
    final Directory tmp = Directory.systemTemp.createTempSync('gearlab_custom_thumb_');
    try {
      final File imgA = File('${tmp.path}/cam_a.webp');
      final File imgB = File('${tmp.path}/cam_b.webp');
      File('assets/cameras/ricoh-gr4.webp').copySync(imgA.path);
      File('assets/cameras/canon-eos-rp.webp').copySync(imgB.path);

      CameraCatalog.setCustomTemplates(<CameraTemplate>[
        CameraTemplate(
          id: 'custom-test-1',
          brand: 'CUSTOM',
          model: 'Test Cam',
          displayName: 'CUSTOM Test Cam',
          asset: '',
          customFilePath: imgA.path,
          aspect: 1.5,
          screen: const ui.Rect.fromLTWH(0.1, 0.2, 0.5, 0.5),
          category: CameraCategory.custom,
        ),
      ]);
      CameraCatalog.retainThumb('custom-test-1');
      expect(await CameraCatalog.loadThumb('custom-test-1'), isNotNull);
      expect(CameraCatalog.thumbs.containsKey('custom-test-1'), isTrue);

      // Replacing the file path invalidates the cached thumbnail immediately.
      CameraCatalog.setCustomTemplates(<CameraTemplate>[
        CameraTemplate(
          id: 'custom-test-1',
          brand: 'CUSTOM',
          model: 'Test Cam',
          displayName: 'CUSTOM Test Cam',
          asset: '',
          customFilePath: imgB.path,
          aspect: 1.5,
          screen: const ui.Rect.fromLTWH(0.1, 0.2, 0.5, 0.5),
          category: CameraCategory.custom,
        ),
      ]);
      expect(CameraCatalog.thumbs.containsKey('custom-test-1'), isFalse);
      expect(await CameraCatalog.loadThumb('custom-test-1'), isNotNull);
      expect(CameraCatalog.thumbs.containsKey('custom-test-1'), isTrue);

      // Removing the custom template evicts its cached thumbnail cleanly.
      CameraCatalog.setCustomTemplates(const <CameraTemplate>[]);
      expect(CameraCatalog.thumbs.containsKey('custom-test-1'), isFalse);
      CameraCatalog.releaseThumb('custom-test-1');
    } finally {
      CameraCatalog.setCustomTemplates(const <CameraTemplate>[]);
      CameraCatalog.clearCacheForTesting();
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    }
  });

  test('CameraCatalog.matchExif matches exact bodies without substring collisions', () {
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7M4'),
      )?.id,
      'sony-a7-iv',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7RM4'),
      )?.id,
      'sony-a7r-iv',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7RM4A'),
      )?.id,
      'sony-a7r-iv',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7RM5'),
      )?.id,
      'sony-a7r-v',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7RM6'),
      )?.id,
      'sony-a7r-vi',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ILCE-7CM2'),
      )?.id,
      'sony-a7c2',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'ZV-E10M2'),
      )?.id,
      'sony-zv-e10-ii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SONY', model: 'DSC-RX100M7'),
      )?.id,
      'sony-rx100m7',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'NIKON CORPORATION', model: 'NIKON Z 5_2'),
      )?.id,
      'nikon-z5ii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'NIKON CORPORATION', model: 'NIKON Z f'),
      )?.id,
      'nikon-zf',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'NIKON CORPORATION', model: 'NIKON D700'),
      )?.id,
      'nikon-d700',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'NIKON CORPORATION', model: 'NIKON D850'),
      )?.id,
      'nikon-d850',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'Canon', model: 'Canon EOS 5D Mark III'),
      )?.id,
      'canon-eos-5d-mark-iii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'Canon', model: 'Canon EOS R6m2'),
      )?.id,
      'canon-eos-r6-mark-ii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'Canon', model: 'Canon EOS RP'),
      )?.id,
      'canon-eos-rp',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'FUJIFILM', model: 'X100VI'),
      )?.id,
      'fujifilm-x100vi',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'Panasonic', model: 'DC-S5M2'),
      )?.id,
      'lumix-s5ii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'OM Digital Solutions', model: 'OM-1'),
      )?.id,
      'om-system-om1',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'OLYMPUS CORPORATION', model: 'E-M1MarkIII'),
      )?.id,
      'olympus-em1-iii',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'OLYMPUS CORPORATION', model: 'E-M1X'),
      )?.id,
      'olympus-em1x',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'LEICA CAMERA AG', model: 'D-LUX 8'),
      )?.id,
      'leica-d-lux-8',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'SIGMA', model: 'sigma fp'),
      )?.id,
      'sigma-fp',
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'DJI', model: 'OsmoPocket3'),
      )?.id,
      'dji-osmo-pocket-3',
    );

    // Negative / exact-boundary checks: no wrong-generation or substring false positives.
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'RICOH IMAGING COMPANY, LTD.', model: 'RICOH GR III'),
      ),
      isNull,
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'FUJIFILM', model: 'X-T30'),
      ),
      isNull,
    );
    expect(
      CameraCatalog.matchExif(
        const PhotoExif(make: 'Apple', model: 'iPhone 16 Pro'),
      ),
      isNull,
    );

    // Multi-finish variants belong to the same physical camera model family.
    expect(
      CameraCatalog.isSameModelFamily(
        CameraCatalog.find('nikon-zf'),
        CameraCatalog.find('nikon-zf-b'),
      ),
      isTrue,
    );
    expect(
      CameraCatalog.isSameModelFamily(
        CameraCatalog.find('nikon-z5'),
        CameraCatalog.find('nikon-z50'),
      ),
      isFalse,
    );
  });
}

/// Parses canvas dimensions and chunk type from RIFF/WEBP headers (`VP8X`, `VP8L`, `VP8 `).
({int width, int height, String chunk})? _readWebpInfo(Uint8List bytes) {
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
    return (width: width, height: height, chunk: chunk);
  }
  if (chunk == 'VP8L' && bytes[20] == 0x2F) {
    final int bits =
        bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
    final int width = (bits & 0x3FFF) + 1;
    final int height = ((bits >> 14) & 0x3FFF) + 1;
    return (width: width, height: height, chunk: chunk);
  }
  if (chunk == 'VP8 ' &&
      bytes[23] == 0x9D &&
      bytes[24] == 0x01 &&
      bytes[25] == 0x2A) {
    final int width = (bytes[26] | (bytes[27] << 8)) & 0x3FFF;
    final int height = (bytes[28] | (bytes[29] << 8)) & 0x3FFF;
    return (width: width, height: height, chunk: chunk);
  }
  return null;
}
