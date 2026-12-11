import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'canvas_utils.dart';
import 'collage_renderer.dart';
import 'models.dart';

const Color _white = Color(0xFFFFFFFF);
const Color _black = Color(0xFF000000);
const Color _white70 = Color(0xB3FFFFFF);

Color inkOn(Color background) => background.computeLuminance() > 0.56
    ? const Color(0xFF16181A)
    : _white;

Color mutedInkOn(Color background) => inkOn(background).withValues(alpha: 0.58);

class PosterPlan {
  const PosterPlan({
    required this.width,
    required this.height,
    required this.band,
    required this.cameraRect,
    required this.photoRect,
    required this.isSideBySide,
  });

  final double width;
  final double height;

  /// Height of each stacked band in landscape mode, or width of each half in
  /// portrait side-by-side mode.
  final double band;
  final Rect cameraRect;
  final Rect photoRect;
  final bool isSideBySide;

  static PosterPlan forWidth(
    double width,
    double aspect, {
    PortraitSplitOrder portraitOrder = PortraitSplitOrder.photoLeft,
  }) {
    final int w = math.max(2, width.round());
    final double safeAspect = (aspect.isFinite && aspect > 0.01 ? aspect : 1.5)
        .clamp(0.35, 3.0)
        .toDouble();
    if (safeAspect < 0.99) {
      // Portrait photo: side-by-side 50/50 split (default photo left, camera right).
      final int halfW = math.max(1, (w / 2).round());
      final double totalW = (halfW * 2).toDouble();
      final int h = math.max(1, (halfW / safeAspect).round());
      final double totalH = h.toDouble();
      final Rect leftRect = Rect.fromLTWH(0, 0, halfW.toDouble(), totalH);
      final Rect rightRect = Rect.fromLTWH(
        halfW.toDouble(),
        0,
        halfW.toDouble(),
        totalH,
      );
      final bool photoLeft = portraitOrder == PortraitSplitOrder.photoLeft;
      return PosterPlan(
        width: totalW,
        height: totalH,
        band: halfW.toDouble(),
        cameraRect: photoLeft ? rightRect : leftRect,
        photoRect: photoLeft ? leftRect : rightRect,
        isSideBySide: true,
      );
    }
    final int band = math.max(1, (w / safeAspect).round());
    final double totalW = w.toDouble();
    final double bandD = band.toDouble();
    return PosterPlan(
      width: totalW,
      height: bandD * 2,
      band: bandD,
      cameraRect: Rect.fromLTWH(0, 0, totalW, bandD),
      photoRect: Rect.fromLTWH(0, bandD, totalW, bandD),
      isSideBySide: false,
    );
  }

  double get aspect => width / height;
}

void paintPoster(
  Canvas canvas,
  PosterPlan plan,
  StyleSettings style,
  CameraTemplate template,
  ui.Image? camera,
  ui.Image? photo, {
  ui.Image? preblurredBackdrop,
  ui.Image? bgImage,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final Rect camRect = plan.cameraRect;
  final double cw = camRect.width;
  final double ch = camRect.height;
  final double shortCam = math.min(cw, ch);

  // 1. Camera panel background (solid color / frosted blur / custom image)
  final bool useBlur = style.cameraBgStyle == CameraBgStyle.blur;
  final bool useImage =
      style.cameraBgStyle == CameraBgStyle.image && bgImage != null;
  final Color ink;
  final Color mutedInk;

  canvas.save();
  canvas.clipRect(camRect);
  if (useBlur && preblurredBackdrop != null) {
    canvas.drawImageRect(
      preblurredBackdrop,
      Rect.fromLTWH(
        0,
        0,
        preblurredBackdrop.width.toDouble(),
        preblurredBackdrop.height.toDouble(),
      ),
      camRect,
      Paint()..filterQuality = FilterQuality.high,
    );
    _drawBackdropScrim(canvas, camRect, strong: false);
    ink = _white;
    mutedInk = _white.withValues(alpha: 0.86);
  } else if (useBlur && photo != null) {
    final double safeBlur =
        (shortCam * 0.068 * style.cameraBgBlur).clamp(1.0, 48.0);
    final Rect coverSrc = computeCoverSourceRect(
      Size(photo.width.toDouble(), photo.height.toDouble()),
      camRect.size,
    );
    final Rect overscanDst = camRect.inflate(safeBlur * 0.5);
    canvas.saveLayer(
      camRect,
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
    _drawBackdropScrim(canvas, camRect, strong: false);
    ink = _white;
    mutedInk = _white.withValues(alpha: 0.86);
  } else if (useImage) {
    final Rect coverSrc = computeCoverSourceRect(
      Size(bgImage.width.toDouble(), bgImage.height.toDouble()),
      camRect.size,
    );
    canvas.drawImageRect(
      bgImage,
      coverSrc,
      camRect,
      Paint()..filterQuality = FilterQuality.high,
    );
    _drawBackdropScrim(canvas, camRect, strong: true);
    ink = _white;
    mutedInk = _white.withValues(alpha: 0.86);
  } else {
    final Color background = style.topColor;
    canvas.drawRect(camRect, Paint()..color = background);
    ink = inkOn(background);
    mutedInk = mutedInkOn(background);
  }

  // 2. Camera artwork + title/subtitle inside camRect
  final String title = style.resolvedTitle(template);
  final String subtitle = style.subtitle.trim().toUpperCase();
  final double refSpan = plan.isSideBySide ? cw * 1.32 : cw;
  final double margin = refSpan * 0.026;
  final double titleSize = math.max(8, refSpan * 0.0335);
  final double subtitleSize = math.max(5, refSpan * 0.0118);
  final double gap = refSpan * 0.012;

  final List<Shadow>? textShadows = (useBlur || useImage)
      ? <Shadow>[
          Shadow(
            color: const Color(0x99000000),
            blurRadius: math.max(2, refSpan * 0.012),
            offset: Offset(0, math.max(1, refSpan * 0.002)),
          ),
        ]
      : null;

  final TextPainter? titlePainter = style.showTitle
      ? layoutSingleLine(
          title,
          TextStyle(
            color: ink,
            fontSize: titleSize,
            height: 1.05,
            fontWeight: FontWeight.w700,
            letterSpacing: -refSpan * 0.00035,
            shadows: textShadows,
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
          ),
          maxWidth: cw * 0.90,
          ellipsis: '…',
        )
      : null;

  final TextPainter? subtitlePainter = (style.showTitle && subtitle.isNotEmpty)
      ? layoutSingleLine(
          subtitle,
          TextStyle(
            color: mutedInk,
            fontSize: subtitleSize,
            height: 1.0,
            fontWeight: FontWeight.w500,
            letterSpacing: refSpan * 0.0025,
            shadows: textShadows,
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
          ),
          maxWidth: cw * 0.88,
          ellipsis: '…',
        )
      : null;

  try {
    final double titleBlock = titlePainter != null
        ? titlePainter.height +
              (subtitlePainter == null
                  ? 0
                  : gap * 0.55 + subtitlePainter.height)
        : 0;
    final double topPadding = margin;
    final double titleReserve = titlePainter != null
        ? titleBlock + gap * 1.2
        : 0;
    final bool rotateCw =
        plan.isSideBySide &&
        style.portraitCameraOrientation == PortraitCameraOrientation.cw90;
    final bool rotateCcw =
        plan.isSideBySide &&
        style.portraitCameraOrientation == PortraitCameraOrientation.ccw90;
    final bool isRotated = rotateCw || rotateCcw;
    final double rawAspect = math.max(0.1, template.aspect);
    final double displayAspect = isRotated ? (1.0 / rawAspect) : rawAspect;

    final double maxArtW = cw * 0.88;
    final double maxArtH = math.max(
      cw * 0.12,
      ch - topPadding * 2 - titleReserve,
    );
    double artW;
    double artH;
    if (isRotated) {
      artH = math.min(
        maxArtH,
        ch * (style.cameraScale * 1.08).clamp(0.34, 0.82),
      );
      artW = artH * displayAspect;
      if (artW > maxArtW) {
        artW = maxArtW;
        artH = artW / displayAspect;
      }
    } else {
      artW = math.min(
        maxArtW,
        cw *
            (plan.isSideBySide ? style.cameraScale * 1.22 : style.cameraScale)
                .clamp(0.34, 0.88),
      );
      artH = artW / rawAspect;
      if (artH > maxArtH) {
        artH = maxArtH;
        artW = artH * template.aspect;
      }
    }

    final double contentH = artH + titleReserve;
    final double startY =
        camRect.top +
        topPadding +
        math.max(0, (ch - topPadding * 2 - contentH) / 2);
    final Rect artRect = Rect.fromLTWH(
      camRect.left + (cw - artW) / 2,
      startY,
      artW,
      artH,
    );

    // Soft studio shadow under the cutout.
    final double shadowRefH = isRotated ? math.min(artW, artH) : artH;
    final double shadowRefW = isRotated ? math.min(artW, artH) : artW;
    final Rect shadowRect = Rect.fromCenter(
      center: Offset(camRect.center.dx, artRect.bottom - shadowRefH * 0.035),
      width: artW * 0.72,
      height: math.max(2, shadowRefH * 0.085),
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = _black.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          math.max(1, shadowRefW * 0.018),
        ),
    );

    if (camera != null) {
      if (isRotated) {
        final Rect localArtRect = Rect.fromCenter(
          center: Offset.zero,
          width: artH,
          height: artW,
        );
        canvas.save();
        canvas.translate(artRect.center.dx, artRect.center.dy);
        canvas.rotate(rotateCw ? math.pi / 2 : -math.pi / 2);
        canvas.drawImageRect(
          camera,
          Rect.fromLTWH(0, 0, camera.width.toDouble(), camera.height.toDouble()),
          localArtRect,
          Paint()..filterQuality = FilterQuality.high,
        );
        canvas.restore();
      } else {
        canvas.drawImageRect(
          camera,
          Rect.fromLTWH(0, 0, camera.width.toDouble(), camera.height.toDouble()),
          artRect,
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    } else {
      final RRect fallback = RRect.fromRectAndRadius(
        artRect,
        Radius.circular(shadowRefW * 0.02),
      );
      canvas.drawRRect(fallback, Paint()..color = const Color(0xFF24262A));
      final TextPainter fallbackText = TextPainter(
        text: TextSpan(
          text: template.displayName,
          style: TextStyle(color: _white70, fontSize: shadowRefW * 0.045),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      try {
        fallbackText.paint(
          canvas,
          Offset(
            artRect.center.dx - fallbackText.width / 2,
            artRect.center.dy - fallbackText.height / 2,
          ),
        );
      } finally {
        fallbackText.dispose();
      }
    }

    if (template.hasScreen) {
      final Rect s = template.screen;
      final Rect screen;
      if (rotateCw) {
        screen = Rect.fromLTWH(
          artRect.left + (1.0 - s.bottom) * artW,
          artRect.top + s.left * artH,
          s.height * artW,
          s.width * artH,
        );
      } else if (rotateCcw) {
        screen = Rect.fromLTWH(
          artRect.left + s.top * artW,
          artRect.top + (1.0 - s.right) * artH,
          s.height * artW,
          s.width * artH,
        );
      } else {
        screen = Rect.fromLTWH(
          artRect.left + s.left * artW,
          artRect.top + s.top * artH,
          s.width * artW,
          s.height * artH,
        );
      }
      final RRect screenRRect = RRect.fromRectAndRadius(
        screen,
        Radius.circular(shadowRefW * 0.006),
      );
      canvas.drawRRect(screenRRect, Paint()..color = _black);
      canvas.save();
      canvas.clipRRect(screenRRect);
      if (photo != null) {
        final double inset =
            math.min(screen.width, screen.height) * template.screenInset;
        final Rect photoArea = inset <= 0
            ? screen
            : Rect.fromLTRB(
                screen.left + inset,
                screen.top + inset,
                screen.right - inset,
                screen.bottom - inset,
              );
        canvas.save();
        canvas.clipRect(photoArea);
        _drawScreenPhoto(canvas, photo, photoArea, style.screenFit);
        canvas.restore();
      } else {
        canvas.drawRect(
          screen,
          Paint()
            ..shader = ui.Gradient.linear(
              screen.topLeft,
              screen.bottomRight,
              <Color>[const Color(0xFF1F2124), const Color(0xFF0C0D0E)],
            ),
        );
      }
      if (style.screenGlare) {
        final Paint glare = Paint()
          ..shader = ui.Gradient.linear(
            screen.topLeft,
            screen.bottomRight,
            <Color>[
              _white.withValues(alpha: 0.20),
              _white.withValues(alpha: 0.015),
              _white.withValues(alpha: 0.08),
            ],
            <double>[0.0, 0.52, 1.0],
          );
        canvas.drawRect(screen, glare);
      }
      canvas.restore();
    }

    if (titlePainter != null) {
      final double titleY = artRect.bottom + gap;
      titlePainter.paint(
        canvas,
        Offset(camRect.left + (cw - titlePainter.width) / 2, titleY),
      );
      if (subtitlePainter != null) {
        subtitlePainter.paint(
          canvas,
          Offset(
            camRect.left + (cw - subtitlePainter.width) / 2,
            titleY + titlePainter.height + gap * 0.55,
          ),
        );
      }
    }
  } finally {
    titlePainter?.dispose();
    subtitlePainter?.dispose();
  }
  canvas.restore();

  // 3. Full photo half
  final Rect photoRect = plan.photoRect;
  if (photo != null) {
    canvas.drawImageRect(
      photo,
      Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
      photoRect,
      Paint()..filterQuality = FilterQuality.high,
    );
  } else {
    canvas.drawRect(
      photoRect,
      Paint()
        ..shader = ui.Gradient.linear(
          photoRect.topLeft,
          photoRect.bottomRight,
          <Color>[const Color(0xFF202327), const Color(0xFF101113)],
        ),
    );
  }
}

void _drawBackdropScrim(Canvas canvas, Rect rect, {required bool strong}) {
  // Bottom-weighted scrim keeps white title/subtitle ink readable even over
  // bright snow/sky photos or white studio background images.
  final Paint scrim = Paint()
    ..shader = ui.Gradient.linear(
      rect.topCenter,
      rect.bottomCenter,
      <Color>[
        Color(strong ? 0x3D000000 : 0x42000000),
        Color(strong ? 0x52000000 : 0x56000000),
        Color(strong ? 0x7A000000 : 0x7E000000),
      ],
      const <double>[0.0, 0.58, 1.0],
    );
  canvas.drawRect(rect, scrim);
}

void _drawScreenPhoto(
  Canvas canvas,
  ui.Image photo,
  Rect screen,
  ScreenFitMode mode,
) {
  final double iw = photo.width.toDouble();
  final double ih = photo.height.toDouble();
  final double scale = mode == ScreenFitMode.fill
      ? math.max(screen.width / iw, screen.height / ih)
      : math.min(screen.width / iw, screen.height / ih);
  final double dw = iw * scale;
  final double dh = ih * scale;
  final Rect dst = Rect.fromLTWH(
    screen.center.dx - dw / 2,
    screen.center.dy - dh / 2,
    dw,
    dh,
  );
  canvas.drawImageRect(
    photo,
    Rect.fromLTWH(0, 0, iw, ih),
    dst,
    Paint()..filterQuality = FilterQuality.high,
  );
}

/// Pre-renders a compact (`<= 320px`) Gaussian-blurred frosted backdrop for the
/// camera panel so live preview and export stay fast and identical.
Future<ui.Image> buildBlurredPosterBackdrop({
  required ui.Image photo,
  required PosterPlan plan,
  required double bgBlur,
}) async {
  final Size camSize = plan.cameraRect.size;
  final double maxDim = bgBlur >= 0.45 ? 200.0 : 320.0;
  final double scale = math.min(
    1.0,
    maxDim / math.max(camSize.width, camSize.height),
  );
  final int w = math.max(16, (camSize.width * scale).round());
  final int h = math.max(16, (camSize.height * scale).round());
  final Size smallSize = Size(w.toDouble(), h.toDouble());
  final Rect smallBounds = Offset.zero & smallSize;
  final double smallShort = math.min(smallSize.width, smallSize.height);
  final double sigma = (smallShort * 0.068 * bgBlur).clamp(1.0, 32.0);
  final Rect coverSrc = computeCoverSourceRect(
    Size(photo.width.toDouble(), photo.height.toDouble()),
    smallSize,
  );
  return recordCanvasImage(w, h, (Canvas canvas) {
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
  }, cullRect: smallBounds);
}

Future<ui.Image> renderPoster({
  required PosterPlan plan,
  required StyleSettings style,
  required CameraTemplate template,
  required ui.Image? camera,
  required ui.Image? photo,
  ui.Image? bgImage,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) async {
  final ui.Image? blurredBackdrop =
      style.cameraBgStyle == CameraBgStyle.blur && photo != null
      ? await buildBlurredPosterBackdrop(
          photo: photo,
          plan: plan,
          bgBlur: style.cameraBgBlur,
        )
      : null;
  try {
    return await recordCanvasImage(
      plan.width.round(),
      plan.height.round(),
      (Canvas canvas) => paintPoster(
        canvas,
        plan,
        style,
        template,
        camera,
        photo,
        preblurredBackdrop: blurredBackdrop,
        bgImage: bgImage,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      ),
    );
  } finally {
    blurredBackdrop?.dispose();
  }
}

class PosterPainter extends CustomPainter {
  PosterPainter({
    required StyleSettings style,
    required this.template,
    required this.photo,
    required this.camera,
    this.preblurredBackdrop,
    this.bgImage,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : style = style.clone(),
       _signature = Object.hashAll(<Object?>[
         template.id,
         style.cameraScale,
         style.showTitle,
         style.title,
         style.subtitle,
         style.screenFit,
         style.screenGlare,
         style.topColor.toARGB32(),
         style.cameraBgStyle,
         style.cameraBgBlur,
         style.cameraBgImagePath,
         style.portraitOrder,
         style.portraitCameraOrientation,
         identityHashCode(photo),
         identityHashCode(camera),
         identityHashCode(preblurredBackdrop),
         identityHashCode(bgImage),
         fontFamily,
         fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback),
       ]);

  final StyleSettings style;
  final CameraTemplate template;
  final ui.Image? photo;
  final ui.Image? camera;
  final ui.Image? preblurredBackdrop;
  final ui.Image? bgImage;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;
  final int _signature;

  @override
  void paint(Canvas canvas, Size size) {
    final double aspect = photo == null ? 1.5 : photo!.width / photo!.height;
    final PosterPlan plan = PosterPlan.forWidth(
      size.width,
      aspect,
      portraitOrder: style.portraitOrder,
    );
    paintPoster(
      canvas,
      plan,
      style,
      template,
      camera,
      photo,
      preblurredBackdrop: preblurredBackdrop,
      bgImage: bgImage,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  @override
  bool shouldRepaint(covariant PosterPainter oldDelegate) =>
      oldDelegate._signature != _signature ||
      !identical(oldDelegate.photo, photo) ||
      !identical(oldDelegate.camera, camera) ||
      !identical(oldDelegate.preblurredBackdrop, preblurredBackdrop) ||
      !identical(oldDelegate.bgImage, bgImage);
}
