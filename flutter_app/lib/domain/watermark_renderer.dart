import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'exif_metadata.dart';
import 'models.dart';

/// Curated photography watermark typography color presets.
const List<Color> kWatermarkTextColors = <Color>[
  Color(0xFFFFFFFF),
  Color(0xFFF3EEE4),
  Color(0xFFD4D0C8),
  Color(0xFFC9A96E),
  Color(0xFFD95B2B),
  Color(0xFF4A453E),
  Color(0xFF171411),
];

/// Returns the effective primary ink color rendered for [settings].
Color effectiveWatermarkInk(WatermarkSettings settings) {
  if (settings.textColor != null) return settings.textColor!;
  final bool darkBackdrop =
      settings.bgStyle == WatermarkBgStyle.blur ||
      settings.bgColor.computeLuminance() < 0.50;
  return darkBackdrop ? const Color(0xFFF7F6F2) : const Color(0xFF171411);
}

/// Returns true when [exif] has a manual user override for [field].
bool hasWatermarkFieldOverride(WatermarkField field, PhotoExif exif) {
  return switch (field) {
    WatermarkField.model => exif.hasCustomModel,
    WatermarkField.params => exif.hasCustomParams,
    WatermarkField.lens => exif.hasCustomLens,
    WatermarkField.date => exif.hasCustomDate,
    WatermarkField.custom => false,
  };
}

/// Resolves the text value of a single [WatermarkField] for a photo.
String resolveWatermarkFieldValue({
  required WatermarkField field,
  required WatermarkSettings settings,
  required PhotoExif exif,
  required CameraTemplate fallbackTemplate,
}) {
  return switch (field) {
    WatermarkField.model =>
      exif.hasCustomModel
          ? exif.customModel!.trim()
          : (exif.fullCameraTitle.isNotEmpty
                ? exif.fullCameraTitle
                : fallbackTemplate.displayName),
    WatermarkField.params =>
      exif.hasCustomParams
          ? exif.customParams!.trim()
          : exif.formatExposureSummary(use35mmFocal: settings.use35mmFocal),
    WatermarkField.lens =>
      exif.hasCustomLens ? exif.customLens!.trim() : exif.lensModel.trim(),
    WatermarkField.date =>
      exif.hasCustomDate ? exif.customDate!.trim() : exif.formattedDate,
    WatermarkField.custom => settings.customText.trim(),
  };
}

/// Resolves ordered visible watermark text lines according to [settings.fieldOrder]
/// and [settings.enabledFields].
List<String> resolveWatermarkTextLines({
  required WatermarkSettings settings,
  required PhotoExif exif,
  required CameraTemplate fallbackTemplate,
}) {
  final List<String> lines = <String>[];
  for (final WatermarkField field in settings.fieldOrder) {
    if (!settings.enabledFields.contains(field)) continue;
    final String value = resolveWatermarkFieldValue(
      field: field,
      settings: settings,
      exif: exif,
      fallbackTemplate: fallbackTemplate,
    );
    if (value.isNotEmpty) {
      lines.add(value);
    }
  }
  return lines;
}

/// Computed geometry for a watermarked photo frame. Shared by live preview and
/// export so both render identical proportions.
class WatermarkPlan {
  const WatermarkPlan({
    required this.canvasWidth,
    required this.canvasHeight,
    required this.photoRect,
    required this.textTop,
    required this.textBottom,
    required this.cornerRadius,
    required this.shadowSigma,
    required this.blurSigma,
  });

  final double canvasWidth;
  final double canvasHeight;
  final Rect photoRect;
  final double textTop;
  final double textBottom;
  final double cornerRadius;
  final double shadowSigma;
  final double blurSigma;

  Size get size => Size(canvasWidth, canvasHeight);
  double get aspect => canvasWidth / canvasHeight;

  static WatermarkPlan compute({
    required double outputWidth,
    required double photoAspect,
    required WatermarkSettings settings,
    required int lineCount,
  }) {
    final double safeAspect = photoAspect.clamp(0.35, 3.0).toDouble();
    final double targetAspect = _resolveCanvasAspect(
      photoAspect: safeAspect,
      aspect: settings.aspect,
    );

    final double canvasW = outputWidth;
    final double canvasH = (canvasW / targetAspect).roundToDouble();
    final double shortSide = math.min(canvasW, canvasH);

    final double textScale = settings.textScale;
    final double basePrimarySize = (canvasH * 0.028 * textScale).clamp(
      3.5,
      math.max(3.5, canvasH * 0.055),
    );
    final double baseSecondarySize = (canvasH * 0.020 * textScale).clamp(
      3.0,
      math.max(3.0, canvasH * 0.040),
    );

    final double textBlockHeight;
    if (lineCount <= 0) {
      textBlockHeight = 0.0;
    } else if (lineCount == 1) {
      textBlockHeight = basePrimarySize * 1.35;
    } else {
      final int extraLines = lineCount - 1;
      textBlockHeight =
          basePrimarySize * 1.28 +
          extraLines * (baseSecondarySize * 1.30 + canvasH * 0.0075);
    }

    final double sideMargin = canvasW * (1.0 - settings.photoWidthRatio) * 0.5;
    final double minTopMargin = math.max(
      canvasH * 0.042,
      settings.showShadow ? shortSide * (settings.shadowBlur / 100.0) * 0.65 : 0.0,
    );
    final double bottomPad = lineCount > 0 ? canvasH * 0.032 : minTopMargin;
    final double photoToTextGap = lineCount > 0
        ? math.max(canvasH * 0.024, minTopMargin * 0.55)
        : 0.0;

    final double maxPhotoW = (canvasW - sideMargin * 2).clamp(
      canvasW * 0.40,
      canvasW,
    );
    final double maxPhotoH =
        (canvasH - minTopMargin - bottomPad - photoToTextGap - textBlockHeight)
            .clamp(canvasH * 0.36, canvasH);

    double photoW = maxPhotoW;
    double photoH = photoW / safeAspect;
    if (photoH > maxPhotoH) {
      photoH = maxPhotoH;
      photoW = photoH * safeAspect;
    }

    final double totalContentH = photoH + photoToTextGap + textBlockHeight;
    final double freeVertical = (canvasH - totalContentH).clamp(0.0, canvasH);
    final double photoTop = lineCount > 0
        ? (freeVertical * 0.46).clamp(
            math.min(minTopMargin * 0.7, freeVertical),
            freeVertical,
          )
        : freeVertical * 0.5;
    final double photoLeft = (canvasW - photoW) * 0.5;

    final Rect photoRect = Rect.fromLTWH(photoLeft, photoTop, photoW, photoH);
    final double textTop = photoRect.bottom + photoToTextGap;
    final double textBottom = canvasH - bottomPad * 0.45;

    final double cornerRadius = settings.showRadius
        ? photoH * (settings.cornerRadius / 100.0)
        : 0.0;
    final double shadowSigma = settings.showShadow
        ? photoH * (settings.shadowBlur / 100.0) * 0.42
        : 0.0;
    final double blurSigma = shortSide * 0.068 * settings.bgBlur;

    return WatermarkPlan(
      canvasWidth: canvasW,
      canvasHeight: canvasH,
      photoRect: photoRect,
      textTop: textTop,
      textBottom: textBottom,
      cornerRadius: cornerRadius,
      shadowSigma: shadowSigma,
      blurSigma: blurSigma,
    );
  }

  /// Resolves the output canvas width when exporting at unrestricted native
  /// resolution so the source photo is never downscaled, while capping the
  /// longest canvas edge at [maxEdge] for GPU texture safety.
  static double resolveUnrestrictedWidth({
    required int photoWidth,
    required int photoHeight,
    required WatermarkSettings settings,
    required int lineCount,
    double minWidth = 2160.0,
    double maxEdge = 6000.0,
  }) {
    final double photoAspect = photoWidth / math.max(1, photoHeight);
    final WatermarkPlan probe = WatermarkPlan.compute(
      outputWidth: 1000.0,
      photoAspect: photoAspect,
      settings: settings,
      lineCount: lineCount,
    );
    final double scaleByW = photoWidth / math.max(1.0, probe.photoRect.width);
    final double scaleByH = photoHeight / math.max(1.0, probe.photoRect.height);
    double targetW = math.max(minWidth, 1000.0 * math.max(scaleByW, scaleByH));
    final double targetH = targetW / probe.aspect;
    final double longest = math.max(targetW, targetH);
    if (longest > maxEdge) {
      targetW = targetW * (maxEdge / longest);
    }
    return targetW.roundToDouble();
  }

  static double _resolveCanvasAspect({
    required double photoAspect,
    required WatermarkAspect aspect,
  }) {
    return switch (aspect) {
      WatermarkAspect.original =>
        photoAspect >= 1.0 ? photoAspect * 0.94 : photoAspect * 0.96,
      WatermarkAspect.landscape =>
        photoAspect < 1.0
            ? (1.0 / photoAspect).clamp(1.25, 1.78)
            : photoAspect * 0.95,
      WatermarkAspect.r9x16 => 9.0 / 16.0,
      WatermarkAspect.r16x9 => 16.0 / 9.0,
      WatermarkAspect.r4x3 => 4.0 / 3.0,
      WatermarkAspect.r3x2 => 3.0 / 2.0,
      WatermarkAspect.r1x1 => 1.0,
      WatermarkAspect.r4x5 => 4.0 / 5.0,
    };
  }
}

/// Renders a watermarked photo frame onto [canvas]. Shared by preview and export.
void paintWatermark({
  required Canvas canvas,
  required WatermarkPlan plan,
  required WatermarkSettings settings,
  required PhotoExif exif,
  required CameraTemplate fallbackTemplate,
  required ui.Image? photo,
  ui.Image? preblurredBackdrop,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final Rect bounds = Offset.zero & plan.size;
  canvas.save();
  canvas.clipRect(bounds);

  final bool isBlur = settings.bgStyle == WatermarkBgStyle.blur;
  final bool darkBackdrop = isBlur || settings.bgColor.computeLuminance() < 0.50;

  // 1. Background
  if (isBlur && preblurredBackdrop != null) {
    canvas.drawImageRect(
      preblurredBackdrop,
      Rect.fromLTWH(
        0,
        0,
        preblurredBackdrop.width.toDouble(),
        preblurredBackdrop.height.toDouble(),
      ),
      bounds,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.drawRect(bounds, Paint()..color = const Color(0x36000000));
  } else if (isBlur && photo != null) {
    final double safeBlur = plan.blurSigma.clamp(1.0, 48.0);
    final Rect coverSrc = _coverSource(
      Size(photo.width.toDouble(), photo.height.toDouble()),
      bounds.size,
    );
    final Rect overscanDst = bounds.inflate(safeBlur * 0.5);
    canvas.saveLayer(
      bounds,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: safeBlur,
          sigmaY: safeBlur,
          tileMode: ui.TileMode.mirror,
        ),
    );
    canvas.drawImageRect(
      photo,
      coverSrc,
      overscanDst,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    canvas.drawRect(bounds, Paint()..color = const Color(0x36000000));
  } else {
    canvas.drawRect(bounds, Paint()..color = settings.bgColor);
  }

  // 2. Photo card shadow + rounded photo
  final RRect photoRRect = RRect.fromRectAndRadius(
    plan.photoRect,
    Radius.circular(plan.cornerRadius),
  );
  final double safeShadowSigma = plan.shadowSigma.clamp(0.0, 48.0);
  if (settings.showShadow && safeShadowSigma > 0.5) {
    final Color shadowColor = darkBackdrop
        ? const Color(0xB3000000)
        : const Color(0x38000000);
    canvas.drawRRect(
      photoRRect.shift(Offset(0, safeShadowSigma * 0.14)),
      Paint()
        ..color = shadowColor
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, safeShadowSigma),
    );
  }

  canvas.save();
  canvas.clipRRect(photoRRect);
  if (photo != null) {
    final Rect src = Rect.fromLTWH(
      0,
      0,
      photo.width.toDouble(),
      photo.height.toDouble(),
    );
    canvas.drawImageRect(
      photo,
      src,
      plan.photoRect,
      Paint()..filterQuality = FilterQuality.high,
    );
  } else {
    canvas.drawRect(plan.photoRect, Paint()..color = const Color(0xFF202226));
  }
  canvas.restore();

  if (!darkBackdrop) {
    canvas.drawRRect(
      photoRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.75, plan.canvasWidth * 0.0008)
        ..color = const Color(0x14000000),
    );
  }

  // 3. Bottom watermark lines rendered in configured field order
  final List<String> lines = resolveWatermarkTextLines(
    settings: settings,
    exif: exif,
    fallbackTemplate: fallbackTemplate,
  );

  if (lines.isNotEmpty) {
    final Color inkPrimary = effectiveWatermarkInk(settings);
    final Color inkSecondary = settings.textColor != null
        ? settings.textColor!.withValues(alpha: 0.82)
        : (darkBackdrop ? const Color(0xCCF0EFEA) : const Color(0xFF5D574F));

    final double primarySize = (plan.canvasHeight * 0.027 * settings.textScale)
        .clamp(3.5, math.max(3.5, plan.canvasHeight * 0.054));
    final double secondarySize =
        (plan.canvasHeight * 0.0195 * settings.textScale).clamp(
          3.0,
          math.max(3.0, plan.canvasHeight * 0.038),
        );

    final double maxTextWidth = plan.canvasWidth * 0.88;
    final List<TextPainter> painters = <TextPainter>[];
    for (int i = 0; i < lines.length; i++) {
      final bool isFirst = i == 0;
      painters.add(
        _buildLinePainter(
          text: lines[i],
          fontSize: isFirst ? primarySize : secondarySize,
          color: isFirst ? inkPrimary : inkSecondary,
          weight: isFirst
              ? (settings.bold ? FontWeight.w700 : FontWeight.w500)
              : (settings.bold ? FontWeight.w500 : FontWeight.w400),
          italic: settings.italic,
          letterSpacing: isFirst ? primarySize * 0.015 : secondarySize * 0.045,
          maxWidth: maxTextWidth,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        ),
      );
    }

    final double lineGap = painters.length > 1 ? plan.canvasHeight * 0.007 : 0.0;
    double totalTextH = 0;
    for (int i = 0; i < painters.length; i++) {
      totalTextH += painters[i].height;
      if (i > 0) totalTextH += lineGap;
    }
    final double availableH = math.max(0.0, plan.textBottom - plan.textTop);
    double cursorY =
        plan.textTop + math.max(0.0, (availableH - totalTextH) * 0.45);

    for (final TextPainter painter in painters) {
      final double x = (plan.canvasWidth - painter.width) * 0.5;
      painter.paint(canvas, Offset(x, cursorY));
      cursorY += painter.height + lineGap;
    }
  }

  canvas.restore();
}

TextPainter _buildLinePainter({
  required String text,
  required double fontSize,
  required Color color,
  required FontWeight weight,
  required bool italic,
  required double letterSpacing,
  required double maxWidth,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        letterSpacing: letterSpacing,
        height: 1.24,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
    textAlign: TextAlign.center,
  );
  painter.layout(maxWidth: maxWidth);
  return painter;
}

/// Pre-renders a compact (`<= 360px`) Gaussian-blurred backdrop for [photo] so
/// both live preview and off-screen export avoid recomputing full-resolution
/// blurs on every frame. Caller owns and must dispose the returned [ui.Image].
Future<ui.Image> buildBlurredWatermarkBackdrop({
  required ui.Image photo,
  required WatermarkPlan plan,
  required double bgBlur,
}) async {
  const double maxDim = 360.0;
  final double scale = math.min(
    1.0,
    maxDim / math.max(plan.canvasWidth, plan.canvasHeight),
  );
  final int w = math.max(16, (plan.canvasWidth * scale).round());
  final int h = math.max(16, (plan.canvasHeight * scale).round());
  final Size smallSize = Size(w.toDouble(), h.toDouble());
  final Rect smallBounds = Offset.zero & smallSize;
  final double smallShort = math.min(smallSize.width, smallSize.height);
  final double sigma = (smallShort * 0.068 * bgBlur).clamp(1.0, 32.0);
  final Rect coverSrc = _coverSource(
    Size(photo.width.toDouble(), photo.height.toDouble()),
    smallSize,
  );
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder, smallBounds);
  canvas.saveLayer(
    smallBounds,
    Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: ui.TileMode.mirror,
      ),
  );
  canvas.drawImageRect(
    photo,
    coverSrc,
    smallBounds.inflate(sigma * 0.5),
    Paint()..filterQuality = FilterQuality.medium,
  );
  canvas.restore();
  final ui.Picture picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// Off-screen export entry point for watermark mode.
Future<ui.Image> renderWatermark({
  required WatermarkPlan plan,
  required WatermarkSettings settings,
  required PhotoExif exif,
  required CameraTemplate fallbackTemplate,
  required ui.Image photo,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) async {
  ui.Image? blurredBackdrop;
  if (settings.bgStyle == WatermarkBgStyle.blur) {
    blurredBackdrop = await buildBlurredWatermarkBackdrop(
      photo: photo,
      plan: plan,
      bgBlur: settings.bgBlur,
    );
  }
  try {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder, Offset.zero & plan.size);
    paintWatermark(
      canvas: canvas,
      plan: plan,
      settings: settings,
      exif: exif,
      fallbackTemplate: fallbackTemplate,
      photo: photo,
      preblurredBackdrop: blurredBackdrop,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    final ui.Picture picture = recorder.endRecording();
    try {
      return await picture.toImage(
        plan.canvasWidth.round(),
        plan.canvasHeight.round(),
      );
    } finally {
      picture.dispose();
    }
  } finally {
    blurredBackdrop?.dispose();
  }
}

Rect _coverSource(Size src, Size dst) {
  final double srcAspect = src.width / src.height;
  final double dstAspect = dst.width / dst.height;
  if (srcAspect > dstAspect) {
    final double w = src.height * dstAspect;
    return Rect.fromLTWH((src.width - w) * 0.5, 0, w, src.height);
  }
  final double h = src.width / dstAspect;
  return Rect.fromLTWH(0, (src.height - h) * 0.5, src.width, h);
}

class WatermarkPainter extends CustomPainter {
  WatermarkPainter({
    required WatermarkSettings settings,
    required this.exif,
    required this.fallbackTemplate,
    required this.photo,
    this.preblurredBackdrop,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : settings = settings.clone(),
       _signature = _computeSignature(
         settings: settings,
         exif: exif,
         fallbackTemplateId: fallbackTemplate.id,
         photo: photo,
         preblurredBackdrop: preblurredBackdrop,
         fontFamily: fontFamily,
         fontFamilyFallback: fontFamilyFallback,
       );

  final WatermarkSettings settings;
  final PhotoExif exif;
  final CameraTemplate fallbackTemplate;
  final ui.Image? photo;
  final ui.Image? preblurredBackdrop;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;
  final int _signature;

  static int _computeSignature({
    required WatermarkSettings settings,
    required PhotoExif exif,
    required String fallbackTemplateId,
    required ui.Image? photo,
    required ui.Image? preblurredBackdrop,
    required String? fontFamily,
    required List<String>? fontFamilyFallback,
  }) {
    return Object.hashAll(<Object?>[
      settings.bgStyle,
      settings.bgColor.toARGB32(),
      settings.bgBlur,
      settings.aspect,
      settings.photoWidthRatio,
      settings.showRadius,
      settings.cornerRadius,
      settings.showShadow,
      settings.shadowBlur,
      Object.hashAll(settings.fieldOrder),
      Object.hashAll(
        WatermarkField.values.map(
          (WatermarkField f) => settings.enabledFields.contains(f),
        ),
      ),
      settings.customText,
      settings.textColor?.toARGB32(),
      settings.use35mmFocal,
      settings.textScale,
      settings.bold,
      settings.italic,
      exif,
      fallbackTemplateId,
      identityHashCode(photo),
      identityHashCode(preblurredBackdrop),
      fontFamily,
      fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback),
    ]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double photoAspect = photo == null
        ? 1.5
        : photo!.width / photo!.height;
    final List<String> lines = resolveWatermarkTextLines(
      settings: settings,
      exif: exif,
      fallbackTemplate: fallbackTemplate,
    );
    final WatermarkPlan plan = WatermarkPlan.compute(
      outputWidth: size.width,
      photoAspect: photoAspect,
      settings: settings,
      lineCount: lines.length,
    );
    paintWatermark(
      canvas: canvas,
      plan: plan,
      settings: settings,
      exif: exif,
      fallbackTemplate: fallbackTemplate,
      photo: photo,
      preblurredBackdrop: preblurredBackdrop,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  @override
  bool shouldRepaint(covariant WatermarkPainter oldDelegate) =>
      oldDelegate._signature != _signature ||
      !identical(oldDelegate.photo, photo) ||
      !identical(oldDelegate.preblurredBackdrop, preblurredBackdrop);
}
