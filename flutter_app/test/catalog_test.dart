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
    expect(CameraCatalog.all.length, 49);
    expect(ids.length, CameraCatalog.all.length);
    expect(ids, isNot(contains('nikon-fe')));
    expect(ids, contains('ricoh-gr4'));
    expect(ids, contains('canon-eos-6d'));
    expect(ids, contains('fujifilm-x-h2'));
    expect(ids, contains('nikon-z30'));
    expect(ids, contains('nikon-z5ii-c'));
    expect(ids, contains('nikon-z9'));
    expect(ids, contains('sony-zv-e10'));
    expect(ids, contains('sony-a6700'));
    expect(ids, contains('lumix-s5'));
    expect(ids, contains('lumix-s5ii'));
    expect(ids, contains('lumix-s1r2'));
    expect(ids, contains('lumix-s1m2'));
    for (final String filmId in const <String>[
      'canon-ae1-film',
      'contax-t2-film',
      'nikon-f3-film',
      'leica-m6-film',
      'nikon-fm2-film',
      'olympus-om1-film',
      'nikon-fe-film',
      'nikon-f80-film',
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
      'nikon-z9',
    ]) {
      expect(CameraCatalog.find(id).screenInset, 0, reason: id);
    }
    expect(CameraCatalog.find('nikon-z5ii-c').screenInset, 0.06);
  });

  test('every camera WebP asset exists on disk and decodes cleanly', () async {
    for (final CameraTemplate template in CameraCatalog.all) {
      expect(template.asset, endsWith('.webp'), reason: template.id);
      final File file = File(template.asset);
      expect(file.existsSync(), isTrue, reason: '${template.id}: ${template.asset}');
    }
    for (final String id in const <String>[
      'ricoh-gr4',
      'lumix-s9-s',
      'sony-a6700',
      'leica-m6-film',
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
}
