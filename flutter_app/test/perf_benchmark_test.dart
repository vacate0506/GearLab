import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/exif_metadata.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/watermark_renderer.dart';
import 'package:gearlab/presentation/editor/editor_controller.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import 'support/fake_app_platform.dart';

Uint8List _buildLargeJpegWithExif({int padMb = 8}) {
  final img.Image sample = img.Image(width: 64, height: 48);
  img.fill(sample, color: img.ColorRgb8(80, 120, 160));
  sample.exif.imageIfd[0x010F] = 'NIKON CORPORATION';
  sample.exif.imageIfd[0x0110] = 'NIKON Z 5 II';
  sample.exif.exifIfd[0xA434] = 'NIKKOR Z 35mm f/1.8 S';
  sample.exif.exifIfd[0x829A] = <int>[1, 250];
  sample.exif.exifIfd[0x829D] = <int>[20, 10];
  sample.exif.exifIfd[0x8827] = 100;
  sample.exif.exifIfd[0x920A] = <int>[35, 1];
  sample.exif.exifIfd[0x9003] = '2026:08:18 16:42:00';
  final Uint8List base = Uint8List.fromList(img.encodeJpg(sample, quality: 90));
  // Append trailing payload (simulating a high-res / Motion Photo JPEG size).
  final Uint8List padded = Uint8List(base.length + padMb * 1024 * 1024);
  padded.setAll(0, base);
  return padded;
}

void main() {
  test('performance baseline: EXIF extraction, batch import, watermark render', () async {
    final Uint8List largeJpeg = _buildLargeJpegWithExif(padMb: 8);

    // 1. EXIF extraction on 8MB JPEG x 10 iterations
    final Stopwatch exifSw = Stopwatch()..start();
    PhotoExif lastExif = PhotoExif.empty;
    for (int i = 0; i < 10; i++) {
      lastExif = await extractPhotoExifAsync(largeJpeg);
    }
    exifSw.stop();
    expect(lastExif.model, contains('Z'));

    // 2. Batch import of 9 x 8MB JPEGs into GearLabController
    final Directory tmp = Directory.systemTemp.createTempSync('gearlab_bench_');
    try {
      final List<String> paths = <String>[];
      for (int i = 0; i < 9; i++) {
        final File f = File(p.join(tmp.path, 'DSC_000$i.jpg'));
        f.writeAsBytesSync(largeJpeg, flush: false);
        paths.add(f.path);
      }

      final FakeAppPlatform fake = FakeAppPlatform(
        isWindows: false,
        dataDirectory: p.join(tmp.path, 'data'),
        exportDirectory: p.join(tmp.path, 'exports'),
      );
      final GearLabController ctrl = GearLabController(fake);
      await ctrl.initialize();

      final Stopwatch importSw = Stopwatch()..start();
      final int added = await ctrl.addPaths(paths);
      importSw.stop();
      expect(added, 9);

      // 3. Watermark blur render at 2160px width
      final ui.Image photo = ctrl.photos.first.image;
      final WatermarkSettings wm = WatermarkSettings()
        ..bgStyle = WatermarkBgStyle.blur
        ..bgBlur = 0.72;
      final WatermarkPlan plan = WatermarkPlan.compute(
        outputWidth: 2160,
        photoAspect: photo.width / photo.height,
        settings: wm,
        lineCount: 3,
      );
      final Stopwatch wmSw = Stopwatch()..start();
      final ui.Image rendered = await renderWatermark(
        plan: plan,
        settings: wm,
        exif: ctrl.photos.first.exif,
        photo: photo,
      );
      wmSw.stop();
      rendered.dispose();
      ctrl.dispose();

      // ignore: avoid_print
      print(
        'BENCHMARK_RESULT | exif_10x8MB=${exifSw.elapsedMilliseconds}ms | '
        'import_9x8MB=${importSw.elapsedMilliseconds}ms | '
        'watermark_2160=${wmSw.elapsedMilliseconds}ms',
      );
    } finally {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }
  });
}
