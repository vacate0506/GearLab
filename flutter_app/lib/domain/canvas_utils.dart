import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// Disposes a `dart:ui` GPU [image] safely after the next frame finishes
/// whenever a Flutter [SchedulerBinding] is active, preventing use-after-free
/// while the raster thread still references the texture handle.
void deferDisposeImage(ui.Image? image) {
  if (image == null) return;
  SchedulerBinding? binding;
  try {
    binding = SchedulerBinding.instance;
  } catch (_) {
    binding = null;
  }
  if (binding != null) {
    binding.addPostFrameCallback((_) => image.dispose());
    if (!binding.hasScheduledFrame &&
        binding.schedulerPhase == SchedulerPhase.idle) {
      binding.scheduleFrame();
    }
  } else {
    image.dispose();
  }
}

/// Shared off-screen recording and single-line text helpers used across
/// `poster_renderer`, `watermark_renderer`, `collage_renderer`, and
/// `export_service`.
Future<ui.Image> recordCanvasImage(
  int width,
  int height,
  void Function(Canvas canvas) paint, {
  Rect? cullRect,
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = cullRect != null
      ? Canvas(recorder, cullRect)
      : Canvas(recorder);
  paint(canvas);
  final ui.Picture picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

/// Reads encoded or raw bytes from [image], optionally timing out and
/// disposing [image] immediately afterward so GPU buffers are freed promptly.
Future<Uint8List> imageToBytes(
  ui.Image image, {
  ui.ImageByteFormat format = ui.ImageByteFormat.png,
  Duration? timeout,
  bool dispose = true,
}) async {
  try {
    final Future<ByteData?> req = image.toByteData(format: format);
    final ByteData? data = timeout == null ? await req : await req.timeout(timeout);
    if (data == null) throw StateError('Pixel read failed');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    if (dispose) image.dispose();
  }
}

/// Records an off-screen canvas directly to PNG bytes and disposes all
/// intermediate picture/image resources.
Future<Uint8List> recordCanvasPng(
  int width,
  int height,
  void Function(Canvas canvas) paint, {
  Rect? cullRect,
}) async {
  final ui.Image image = await recordCanvasImage(
    width,
    height,
    paint,
    cullRect: cullRect,
  );
  return imageToBytes(image, format: ui.ImageByteFormat.png);
}

/// Lays out a single-line LTR [TextPainter] with optional ellipsis and maxWidth.
TextPainter layoutSingleLine(
  String text,
  TextStyle style, {
  double maxWidth = double.infinity,
  String? ellipsis,
  TextAlign textAlign = TextAlign.start,
}) {
  return TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: ellipsis,
    textAlign: textAlign,
  )..layout(maxWidth: maxWidth);
}
