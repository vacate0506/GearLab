import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/export_naming.dart';
import '../../domain/models.dart';
import '../../domain/poster_renderer.dart';
import '../../domain/watermark_renderer.dart';
import '../../platform/app_platform.dart';

class ExportJob {
  ExportJob(this.photo, this.style);

  final PhotoItem photo;
  final StyleSettings style;
}

/// Decodes encoded image bytes into a GPU [ui.Image] alongside the original
/// encoded dimensions, scaling down widths larger than [maxWidth] to keep
/// memory usage bounded.
Future<({ui.Image image, int sourceWidth, int sourceHeight})>
decodeImageWithInfo(Uint8List bytes, {int maxWidth = 1600}) async {
  final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
    bytes,
  );
  final ui.ImageDescriptor descriptor = await ui.ImageDescriptor.encoded(
    buffer,
  );
  final int sourceWidth = descriptor.width;
  final int sourceHeight = descriptor.height;
  final int? targetWidth = sourceWidth > maxWidth ? maxWidth : null;
  final ui.Codec codec = await descriptor.instantiateCodec(
    targetWidth: targetWidth,
  );
  final ui.FrameInfo frame = await codec.getNextFrame();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return (
    image: frame.image,
    sourceWidth: sourceWidth,
    sourceHeight: sourceHeight,
  );
}

/// Decodes encoded image bytes into a GPU [ui.Image], scaling down widths
/// larger than [maxWidth] to keep memory usage bounded.
Future<ui.Image> decodeBoundedImage(
  Uint8List bytes, {
  int maxWidth = 1600,
}) async {
  final ({ui.Image image, int sourceWidth, int sourceHeight}) decoded =
      await decodeImageWithInfo(bytes, maxWidth: maxWidth);
  return decoded.image;
}

/// Executes serial poster/watermark and collage export pipelines, handling
/// high-resolution source re-decoding, native JPG encoding with Dart fallback,
/// gallery saving, and cooperative cancellation.
class ExportService {
  ExportService(this.platform);

  final AppPlatform platform;

  Future<({ui.Image image, bool owned})> _loadExportSource(
    PhotoItem photo, {
    required int maxEdge,
  }) async {
    try {
      final File file = File(photo.path);
      if (await file.exists()) {
        final Uint8List raw = await file.readAsBytes();
        final ui.Image full = await decodeBoundedImage(raw, maxWidth: maxEdge);
        return (image: full, owned: true);
      }
    } catch (_) {
      // Fall back to the already-decoded library image.
    }
    return (image: photo.image, owned: false);
  }

  Future<({ExportResult result, List<String> exportedCameras})> exportBatch({
    required List<ExportJob> jobs,
    required ExportOptions options,
    required bool Function() isCancelled,
    required ValueChanged<ExportProgress> onProgress,
  }) async {
    String activeFolder = options.folder;
    String? notice;
    Directory folder = Directory(activeFolder);
    try {
      await folder.create(recursive: true);
    } catch (e) {
      return (
        result: ExportResult(
          files: const <String>[],
          folder: activeFolder,
          errors: <String>['create folder: $e'],
          notice: notice,
        ),
        exportedCameras: const <String>[],
      );
    }

    final int requestedWidth = options.width > 0 ? options.width : 2160;
    final int jpgQuality = options.quality.clamp(60, 100);
    final double maxEdge = platform.isAndroid ? 4096.0 : 6400.0;
    final List<String> files = <String>[];
    final List<String> errors = <String>[];
    final List<String> exportedCameras = <String>[];
    int gallerySaved = 0;
    bool cancelled = false;

    // Strict serial queue: render, encode, save, and immediately release every
    // canvas/image/pixel buffer for one photo before starting the next.
    for (int i = 0; i < jobs.length; i++) {
      if (isCancelled()) {
        cancelled = true;
        break;
      }
      final ExportJob job = jobs[i];
      onProgress(
        ExportProgress(
          done: i,
          total: jobs.length,
          message: '',
          currentFile: job.photo.name,
        ),
      );

      try {
        final CameraTemplate cameraTemplate = CameraCatalog.find(
          job.style.cameraId,
        );
        final ({String path, String activeFolder, String? notice}) written =
            await _renderAndWriteJobJpg(
              index: i,
              job: job,
              cameraTemplate: cameraTemplate,
              requestedWidth: requestedWidth,
              maxEdge: maxEdge,
              quality: jpgQuality,
              activeFolder: activeFolder,
              existingNotice: notice,
              isCancelled: isCancelled,
            );
        if (isCancelled()) {
          try {
            final File partial = File(written.path);
            if (await partial.exists()) await partial.delete();
          } catch (_) {
            // Best-effort cleanup of cancelled job output.
          }
          cancelled = true;
          break;
        }
        if (written.activeFolder != activeFolder) {
          activeFolder = written.activeFolder;
          folder = Directory(activeFolder);
        }
        notice = written.notice;
        files.add(written.path);
        if (platform.usesGallery) {
          final int saved = await platform.saveToGallery(written.path);
          gallerySaved += saved;
          if (saved == 0) {
            errors.add('${job.photo.name}: gallery save failed');
          } else {
            exportedCameras.add(cameraTemplate.id);
          }
        } else {
          exportedCameras.add(cameraTemplate.id);
        }
      } on _ExportCancelledException {
        cancelled = true;
        break;
      } catch (e) {
        errors.add('${job.photo.name}: $e');
      }

      if (isCancelled()) {
        cancelled = true;
        break;
      }

      // Yield between photos in a batch so Skia/Impeller GPU surfaces and Dart
      // heap buffers from the completed photo are reclaimed before the next.
      if (i + 1 < jobs.length) {
        await Future<void>.delayed(const Duration(milliseconds: 24));
      }
    }

    onProgress(
      ExportProgress(
        done: cancelled ? files.length : jobs.length,
        total: jobs.length,
        message: '',
      ),
    );
    return (
      result: ExportResult(
        files: files,
        folder: platform.usesGallery ? 'GearLab' : folder.path,
        errors: errors,
        gallerySaved: gallerySaved,
        notice: notice,
        cancelled: cancelled,
      ),
      exportedCameras: exportedCameras,
    );
  }

  /// Renders a single photo to an off-screen canvas, reads raw pixels,
  /// immediately disposes the GPU [ui.Image] (and any temporary high-res
  /// decoded source), and writes JPG via the native platform encoder (Windows
  /// WIC / Android libjpeg-turbo) with a Dart isolate fallback.
  Future<({String path, String activeFolder, String? notice})>
  _renderAndWriteJobJpg({
    required int index,
    required ExportJob job,
    required CameraTemplate cameraTemplate,
    required int requestedWidth,
    required double maxEdge,
    required int quality,
    required String activeFolder,
    required String? existingNotice,
    required bool Function() isCancelled,
  }) async {
    final bool needHighResSource = requestedWidth > job.photo.image.width;
    final ({ui.Image image, bool owned}) source = needHighResSource
        ? await _loadExportSource(
            job.photo,
            maxEdge: math.min(requestedWidth, maxEdge.round()),
          )
        : (image: job.photo.image, owned: false);

    ui.Image? rendered;
    final String modelPart;
    try {
      if (isCancelled()) throw const _ExportCancelledException();
      final double sourceAspect =
          source.image.width / math.max(1, source.image.height);
      if (job.style.mode == ComposeMode.watermark) {
        final List<String> lines = resolveWatermarkTextLines(
          settings: job.style.watermark,
          exif: job.photo.exif,
          fallbackTemplate: cameraTemplate,
        );
        final int effectiveLineCount = resolveWatermarkEffectiveLineCount(
          settings: job.style.watermark,
          exif: job.photo.exif,
          fallbackTemplate: cameraTemplate,
        );
        final WatermarkPlan probe = WatermarkPlan.compute(
          outputWidth: requestedWidth.toDouble(),
          photoAspect: sourceAspect,
          settings: job.style.watermark,
          lineCount: effectiveLineCount,
        );
        final double longest = math.max(probe.canvasWidth, probe.canvasHeight);
        final double safeWidth = longest > maxEdge
            ? (requestedWidth * (maxEdge / longest)).roundToDouble()
            : requestedWidth.toDouble();
        final WatermarkPlan plan = WatermarkPlan.compute(
          outputWidth: safeWidth,
          photoAspect: sourceAspect,
          settings: job.style.watermark,
          lineCount: effectiveLineCount,
        );
        rendered = await renderWatermark(
          plan: plan,
          settings: job.style.watermark,
          exif: job.photo.exif,
          fallbackTemplate: cameraTemplate,
          photo: source.image,
        ).timeout(const Duration(seconds: 25));
        modelPart = lines.isNotEmpty ? lines.first : 'Watermark';
      } else {
        final double safeAspect = sourceAspect.clamp(0.35, 3.0);
        final double maxWidthForHeight = maxEdge * safeAspect / 2.0;
        final double targetWidth = math.min(
          requestedWidth.toDouble(),
          math.min(maxEdge, maxWidthForHeight),
        );
        final PosterPlan plan = PosterPlan.forWidth(targetWidth, sourceAspect);
        CameraCatalog.pin(cameraTemplate.id);
        final ui.Image? cameraImage =
            CameraCatalog.images[cameraTemplate.id] ??
            await CameraCatalog.loadOne(cameraTemplate.id);
        rendered = await renderPoster(
          plan: plan,
          style: job.style,
          template: cameraTemplate,
          camera: cameraImage,
          photo: source.image,
        ).timeout(const Duration(seconds: 25));
        modelPart = cameraTemplate.model;
      }
    } finally {
      if (source.owned) source.image.dispose();
    }

    final int outWidth = rendered.width;
    final int outHeight = rendered.height;
    final Uint8List rgba;
    try {
      if (isCancelled()) throw const _ExportCancelledException();
      final ByteData? data = await rendered
          .toByteData(format: ui.ImageByteFormat.rawRgba)
          .timeout(const Duration(seconds: 25));
      if (data == null) throw StateError('Pixel read failed');
      rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      // Immediately release GPU canvas image before starting JPG encoding.
      rendered.dispose();
      rendered = null;
    }

    if (isCancelled()) throw const _ExportCancelledException();

    final String stem = exportFileStem(
      index: index,
      photoName: job.photo.name,
      cameraModel: modelPart,
    );
    File targetFor(String folderPath) {
      return File(
        p.join(
          folderPath,
          uniqueExportFileName(
            stem: stem,
            extension: 'jpg',
            exists: (String name) =>
                File(p.join(folderPath, name)).existsSync(),
          ),
        ),
      );
    }

    String outFolder = activeFolder;
    String? notice = existingNotice;
    File target = targetFor(outFolder);

    // Fast path: native OS encoder (Windows WIC / Android libjpeg-turbo).
    final bool nativeOk = await platform.encodeRgbaToJpgFile(
      rgba: rgba,
      width: outWidth,
      height: outHeight,
      quality: quality,
      path: target.path,
    );
    if (nativeOk) {
      return (path: target.path, activeFolder: outFolder, notice: notice);
    }

    // Fallback path: Dart isolate JPG encoding + write (with folder fallback).
    final Uint8List jpgBytes = await compute(
      _encodeJpeg,
      _JpegJob(
        TransferableTypedData.fromList(<Uint8List>[rgba]),
        outWidth,
        outHeight,
        quality,
      ),
    );
    try {
      await target.writeAsBytes(jpgBytes, flush: true);
    } catch (e) {
      if (platform.usesGallery) rethrow;
      debugPrint('GEARLAB export: write to $outFolder failed: $e');
      final String fallback = await platform.defaultExportFolder();
      if (fallback == outFolder) rethrow;
      notice ??= fallback;
      outFolder = fallback;
      await Directory(outFolder).create(recursive: true);
      debugPrint('GEARLAB export: fell back to $fallback');
      target = targetFor(outFolder);
      await target.writeAsBytes(jpgBytes, flush: true);
    }
    return (path: target.path, activeFolder: outFolder, notice: notice);
  }

  Future<ExportResult> exportCollage({
    required List<PhotoItem> items,
    required CollageSettings settings,
    required ExportOptions options,
    required bool Function() isCancelled,
    required ValueChanged<ExportProgress> onProgress,
  }) async {
    if (items.isEmpty) {
      return ExportResult(
        files: const <String>[],
        folder: options.folder,
        errors: const <String>['no photos'],
      );
    }

    String activeFolder = options.folder;
    String? notice;
    Directory folder = Directory(activeFolder);
    try {
      await folder.create(recursive: true);
    } catch (e) {
      return ExportResult(
        files: const <String>[],
        folder: activeFolder,
        errors: <String>['create folder: $e'],
      );
    }

    final List<String> files = <String>[];
    final List<String> errors = <String>[];
    int gallerySaved = 0;
    bool cancelled = false;

    final CollageSettings colSettings = settings.clone();
    if (colSettings.template.isSlice) {
      return _exportSocialSlice(
        photo: items.first,
        settings: colSettings,
        options: options,
        isCancelled: isCancelled,
        onProgress: onProgress,
      );
    }
    final int requestedWidth = options.width > 0 ? options.width : 2160;
    final int jpgQuality = options.quality.clamp(60, 100);
    final double maxEdge = platform.isAndroid
        ? 4096.0
        : (colSettings.template == CollageTemplate.longHorizontal
              ? 8192.0
              : 6400.0);
    final List<ui.Image> images = <ui.Image>[];
    final List<ui.Image> ownedImages = <ui.Image>[];

    try {
      onProgress(
        ExportProgress(done: 0, total: 1, currentFile: items.first.name),
      );

      final int perImageCap = items.length >= 6 ? 1600 : 2400;
      for (final PhotoItem item in items) {
        if (isCancelled()) throw const _ExportCancelledException();
        if (requestedWidth > item.image.width &&
            item.image.width < perImageCap) {
          final ({ui.Image image, bool owned}) loaded = await _loadExportSource(
            item,
            maxEdge: perImageCap,
          );
          images.add(loaded.image);
          if (loaded.owned) ownedImages.add(loaded.image);
        } else {
          images.add(item.image);
        }
      }

      if (isCancelled()) throw const _ExportCancelledException();
      final List<double> aspects = images
          .map((ui.Image im) => im.width / math.max(1, im.height))
          .toList(growable: false);
      double targetWidth = requestedWidth.toDouble();
      final CollagePlan probe = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );
      if (colSettings.template == CollageTemplate.longHorizontal &&
          probe.canvasHeight < requestedWidth) {
        // Scale horizontal strips up so each photo keeps healthy vertical
        // resolution before applying the GPU-safe longest-edge cap.
        targetWidth =
            (targetWidth * (requestedWidth / math.max(1.0, probe.canvasHeight)))
                .roundToDouble();
      }
      final CollagePlan scaledProbe = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );
      final double longest = math.max(
        scaledProbe.canvasWidth,
        scaledProbe.canvasHeight,
      );
      if (longest > maxEdge) {
        targetWidth = (targetWidth * (maxEdge / longest)).roundToDouble();
      }
      final CollagePlan plan = CollagePlan.compute(
        outputWidth: targetWidth,
        photoAspects: aspects,
        settings: colSettings,
      );

      final List<ui.Offset> cellAlignments = items
          .map((PhotoItem item) => colSettings.cropAlignFor(item.path))
          .toList(growable: false);
      ui.Image? rendered = await renderCollage(
        plan: plan,
        settings: colSettings,
        photos: images,
        cellAlignments: cellAlignments,
      ).timeout(const Duration(seconds: 25));
      final int outW = rendered.width;
      final int outH = rendered.height;
      final Uint8List rgba;
      try {
        if (isCancelled()) throw const _ExportCancelledException();
        final ByteData? data = await rendered
            .toByteData(format: ui.ImageByteFormat.rawRgba)
            .timeout(const Duration(seconds: 25));
        if (data == null) throw StateError('Pixel read failed');
        rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        rendered.dispose();
        rendered = null;
        for (final ui.Image owned in ownedImages) {
          owned.dispose();
        }
        ownedImages.clear();
      }

      if (isCancelled()) throw const _ExportCancelledException();
      final String stem = exportFileStem(
        index: 0,
        photoName: 'collage_${items.length}p',
        cameraModel: colSettings.template.name,
      );
      File targetFor(String folderPath) => File(
        p.join(
          folderPath,
          uniqueExportFileName(
            stem: stem,
            extension: 'jpg',
            exists: (String name) =>
                File(p.join(folderPath, name)).existsSync(),
          ),
        ),
      );
      File target = targetFor(activeFolder);
      final bool nativeOk = await platform.encodeRgbaToJpgFile(
        rgba: rgba,
        width: outW,
        height: outH,
        quality: jpgQuality,
        path: target.path,
      );
      if (isCancelled()) {
        try {
          if (await target.exists()) await target.delete();
        } catch (_) {}
        throw const _ExportCancelledException();
      }
      if (!nativeOk) {
        final Uint8List bytes = await compute(
          _encodeJpeg,
          _JpegJob(
            TransferableTypedData.fromList(<Uint8List>[rgba]),
            outW,
            outH,
            jpgQuality,
          ),
        );
        if (isCancelled()) throw const _ExportCancelledException();
        try {
          await target.writeAsBytes(bytes, flush: true);
        } catch (e) {
          if (platform.usesGallery) rethrow;
          final String fallback = await platform.defaultExportFolder();
          if (fallback == activeFolder) rethrow;
          notice = fallback;
          activeFolder = fallback;
          folder = Directory(activeFolder);
          await folder.create(recursive: true);
          target = targetFor(activeFolder);
          await target.writeAsBytes(bytes, flush: true);
        }
      }
      files.add(target.path);
      if (platform.usesGallery) {
        final int saved = await platform.saveToGallery(target.path);
        gallerySaved += saved;
        if (saved == 0) errors.add('collage: gallery save failed');
      }
    } on _ExportCancelledException {
      cancelled = true;
    } catch (error) {
      errors.add('collage: $error');
    } finally {
      for (final ui.Image owned in ownedImages) {
        owned.dispose();
      }
    }

    onProgress(ExportProgress(done: cancelled ? 0 : 1, total: 1));
    return ExportResult(
      files: files,
      folder: platform.usesGallery ? 'GearLab' : folder.path,
      errors: errors,
      gallerySaved: gallerySaved,
      notice: notice,
      cancelled: cancelled,
    );
  }

  Future<ExportResult> _exportSocialSlice({
    required PhotoItem photo,
    required CollageSettings settings,
    required ExportOptions options,
    required bool Function() isCancelled,
    required ValueChanged<ExportProgress> onProgress,
  }) async {
    String activeFolder = options.folder;
    String? notice;
    Directory folder = Directory(activeFolder);
    try {
      await folder.create(recursive: true);
    } catch (e) {
      return ExportResult(
        files: const <String>[],
        folder: activeFolder,
        errors: <String>['create folder: $e'],
      );
    }

    final int cols = settings.template.sliceCols;
    final int rows = settings.template.sliceRows;
    final int totalTiles = cols * rows;
    final int requestedWidth = options.width > 0 ? options.width : 2160;
    final int jpgQuality = options.quality.clamp(60, 100);
    final int tileWidth = math
        .max(640, (requestedWidth * 1.5 / cols).round())
        .clamp(640, platform.isAndroid ? 1440 : 1800);
    final int maxSourceEdge = platform.isAndroid ? 4096 : 6400;

    final List<String> files = <String>[];
    final List<String> errors = <String>[];
    int gallerySaved = 0;
    bool cancelled = false;

    final ({ui.Image image, bool owned}) source =
        (tileWidth * cols > photo.image.width)
        ? await _loadExportSource(photo, maxEdge: maxSourceEdge)
        : (image: photo.image, owned: false);
    final ui.Offset cropAlign = settings.cropAlignFor(photo.path);
    final String baseName = safeFilePart(p.basenameWithoutExtension(photo.name));
    final String templateTag = settings.template.name;

    try {
      for (int i = 0; i < totalTiles; i++) {
        if (isCancelled()) {
          cancelled = true;
          break;
        }
        final String tileNum = (i + 1).toString().padLeft(2, '0');
        onProgress(
          ExportProgress(
            done: i,
            total: totalTiles,
            currentFile: '${photo.name} #$tileNum',
          ),
        );

        try {
          ui.Image? tileImg;
          final Uint8List rgba;
          final int outW;
          final int outH;
          try {
            tileImg = await renderSliceTile(
              photo: source.image,
              settings: settings,
              cropAlign: cropAlign,
              tileIndex: i,
              tileWidth: tileWidth,
            ).timeout(const Duration(seconds: 25));
            outW = tileImg.width;
            outH = tileImg.height;
            if (isCancelled()) throw const _ExportCancelledException();
            final ByteData? data = await tileImg
                .toByteData(format: ui.ImageByteFormat.rawRgba)
                .timeout(const Duration(seconds: 25));
            if (data == null) throw StateError('Pixel read failed');
            rgba = data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
          } finally {
            tileImg?.dispose();
          }

          if (isCancelled()) throw const _ExportCancelledException();

          final String stem = '${baseName}_${templateTag}_$tileNum';
          File targetFor(String folderPath) => File(
            p.join(
              folderPath,
              uniqueExportFileName(
                stem: stem,
                extension: 'jpg',
                exists: (String name) =>
                    File(p.join(folderPath, name)).existsSync(),
              ),
            ),
          );
          File target = targetFor(activeFolder);
          final bool nativeOk = await platform.encodeRgbaToJpgFile(
            rgba: rgba,
            width: outW,
            height: outH,
            quality: jpgQuality,
            path: target.path,
          );
          if (isCancelled()) {
            try {
              if (await target.exists()) await target.delete();
            } catch (_) {}
            throw const _ExportCancelledException();
          }
          if (!nativeOk) {
            final Uint8List bytes = await compute(
              _encodeJpeg,
              _JpegJob(
                TransferableTypedData.fromList(<Uint8List>[rgba]),
                outW,
                outH,
                jpgQuality,
              ),
            );
            if (isCancelled()) throw const _ExportCancelledException();
            try {
              await target.writeAsBytes(bytes, flush: true);
            } catch (e) {
              if (platform.usesGallery) rethrow;
              final String fallback = await platform.defaultExportFolder();
              if (fallback == activeFolder) rethrow;
              notice ??= fallback;
              activeFolder = fallback;
              folder = Directory(activeFolder);
              await folder.create(recursive: true);
              target = targetFor(activeFolder);
              await target.writeAsBytes(bytes, flush: true);
            }
          }
          files.add(target.path);
          if (platform.usesGallery) {
            final int saved = await platform.saveToGallery(target.path);
            gallerySaved += saved;
            if (saved == 0) errors.add('slice #$tileNum: gallery save failed');
          }
          onProgress(
            ExportProgress(
              done: i + 1,
              total: totalTiles,
              currentFile: '${photo.name} #$tileNum',
            ),
          );
        } on _ExportCancelledException {
          cancelled = true;
          break;
        } catch (error) {
          errors.add('slice #$tileNum: $error');
        }
        if (i + 1 < totalTiles) {
          await Future<void>.delayed(const Duration(milliseconds: 16));
        }
      }
    } on _ExportCancelledException {
      cancelled = true;
    } catch (error) {
      errors.add('slice: $error');
    } finally {
      if (source.owned) source.image.dispose();
    }

    onProgress(
      ExportProgress(
        done: cancelled ? files.length : totalTiles,
        total: totalTiles,
      ),
    );
    return ExportResult(
      files: files,
      folder: platform.usesGallery ? 'GearLab' : folder.path,
      errors: errors,
      gallerySaved: gallerySaved,
      notice: notice,
      cancelled: cancelled,
    );
  }
}

class _ExportCancelledException implements Exception {
  const _ExportCancelledException();
}

class _JpegJob {
  const _JpegJob(this.rgba, this.width, this.height, this.quality);
  final TransferableTypedData rgba;
  final int width;
  final int height;
  final int quality;
}

Uint8List _encodeJpeg(_JpegJob job) {
  final Uint8List bytes = job.rgba.materialize().asUint8List();
  final img.Image image = img.Image.fromBytes(
    width: job.width,
    height: job.height,
    bytes: bytes.buffer,
    bytesOffset: bytes.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(
    img.encodeJpg(
      image,
      quality: job.quality,
      chroma: img.JpegChroma.yuv420,
    ),
  );
}
