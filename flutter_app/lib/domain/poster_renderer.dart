import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'canvas_utils.dart';
import 'collage_renderer.dart';
import 'exif_metadata.dart';
import 'models.dart';
import 'watermark_renderer.dart'
    show resolveWatermarkFontFallback, resolveWatermarkFontFamily;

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

  static const double kPortraitCompactPhotoShare = 0.62;
  static const double kPortraitMinSquareCameraShare = 0.32;
  static const double kPortraitMaxSquareCameraShare = 0.50;
  static const double kPortraitWide169Aspect = 16.0 / 9.0;
  static const double kLandscapeCompactCameraRatio = 0.38 / 0.62;
  static const double kLandscapeMinSquareCameraHeightShare = 0.28;
  static const double kLandscapeMaxSquareCameraHeightShare = 0.55;
  static const double kLandscapePortrait45HeightRatio = 5.0 / 4.0;
  static const double kLandscapeMinPortrait45CameraHeightShare = 0.28;
  static const double kLandscapeMaxPortrait45CameraHeightShare = 0.72;

  static PosterPlan forWidth(
    double width,
    double aspect, {
    LandscapePosterLayout landscapeLayout = LandscapePosterLayout.stackBalanced,
    PortraitPosterLayout portraitLayout = PortraitPosterLayout.sideBalanced,
    PortraitSplitOrder portraitOrder = PortraitSplitOrder.photoLeft,
  }) {
    final int w = math.max(2, width.round());
    final double safeAspect = (aspect.isFinite && aspect > 0.01 ? aspect : 1.5)
        .clamp(0.35, 3.0)
        .toDouble();
    if (safeAspect < 0.99) {
      final double photoShare = switch (portraitLayout) {
        PortraitPosterLayout.sideBalanced => 0.50,
        PortraitPosterLayout.sideCompact => kPortraitCompactPhotoShare,
        PortraitPosterLayout.sideSquare =>
          1.0 -
              (1.0 - safeAspect).clamp(
                kPortraitMinSquareCameraShare,
                kPortraitMaxSquareCameraShare,
              ),
        PortraitPosterLayout.sideWide169 =>
          (safeAspect / kPortraitWide169Aspect).clamp(0.25, 0.68),
      };
      final int photoW = math.max(1, math.min(w - 1, (w * photoShare).round()));
      final int camW = math.max(1, w - photoW);
      final double totalW = (photoW + camW).toDouble();
      final int h = math.max(1, (photoW / safeAspect).round());
      final double totalH = h.toDouble();
      final bool photoLeft = portraitOrder == PortraitSplitOrder.photoLeft;
      final Rect photoRect = photoLeft
          ? Rect.fromLTWH(0, 0, photoW.toDouble(), totalH)
          : Rect.fromLTWH(camW.toDouble(), 0, photoW.toDouble(), totalH);
      final Rect cameraRect = photoLeft
          ? Rect.fromLTWH(photoW.toDouble(), 0, camW.toDouble(), totalH)
          : Rect.fromLTWH(0, 0, camW.toDouble(), totalH);
      return PosterPlan(
        width: totalW,
        height: totalH,
        band: camW.toDouble(),
        cameraRect: cameraRect,
        photoRect: photoRect,
        isSideBySide: true,
      );
    }
    final int photoH = math.max(1, (w / safeAspect).round());
    final int camH = switch (landscapeLayout) {
      LandscapePosterLayout.stackBalanced => photoH,
      LandscapePosterLayout.stackCompact => math.max(
        1,
        (photoH * kLandscapeCompactCameraRatio).round(),
      ),
      LandscapePosterLayout.stackSquare => (w - photoH)
          .clamp(
            math.max(1, (w * kLandscapeMinSquareCameraHeightShare).round()),
            math.max(1, (w * kLandscapeMaxSquareCameraHeightShare).round()),
          )
          .toInt(),
      LandscapePosterLayout.stackPortrait45 =>
        ((w * kLandscapePortrait45HeightRatio).round() - photoH)
            .clamp(
              math.max(1, (w * kLandscapeMinPortrait45CameraHeightShare).round()),
              math.max(1, (w * kLandscapeMaxPortrait45CameraHeightShare).round()),
            )
            .toInt(),
    };
    final double totalW = w.toDouble();
    final double camHD = camH.toDouble();
    final double photoHD = photoH.toDouble();
    return PosterPlan(
      width: totalW,
      height: camHD + photoHD,
      band: camHD,
      cameraRect: Rect.fromLTWH(0, 0, totalW, camHD),
      photoRect: Rect.fromLTWH(0, camHD, totalW, photoHD),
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
  PhotoExif? exif,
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
  final String subtitle = style.showSubtitle ? style.resolvedSubtitle(exif) : '';
  final double refSpan = plan.isSideBySide ? cw * 1.32 : cw;
  final double margin = refSpan * 0.026;
  final double titleScale = style.titleScale.isFinite
      ? style.titleScale
            .clamp(StyleSettings.kMinTitleScale, StyleSettings.kMaxTitleScale)
            .toDouble()
      : 1.0;
  final double subtitleScale = style.subtitleScale.isFinite
      ? style.subtitleScale
            .clamp(
              StyleSettings.kMinSubtitleScale,
              StyleSettings.kMaxSubtitleScale,
            )
            .toDouble()
      : 1.0;
  final double titleSize = math.max(8, refSpan * 0.0335 * titleScale);
  final double subtitleSize = math.max(6, refSpan * 0.0175 * subtitleScale);
  final double captionLeadSize = style.showTitle
      ? titleSize * 0.95
      : subtitleSize * 1.15;
  final double cameraToTitleGap = math.min(
    ch * 0.085,
    math.max(refSpan * 0.020, captionLeadSize),
  );
  final double titleToSubtitleGap = math.min(
    ch * 0.045,
    math.max(titleSize * 0.36, subtitleSize * 0.55),
  );

  final List<Shadow>? textShadows = (useBlur || useImage)
      ? <Shadow>[
          Shadow(
            color: const Color(0x99000000),
            blurRadius: math.max(2, refSpan * 0.012),
            offset: Offset(0, math.max(1, refSpan * 0.002)),
          ),
        ]
      : null;

  final String? effectiveFont = resolveWatermarkFontFamily(
    style.cameraFont,
    systemFamily: fontFamily,
    customFontFamily: style.cameraCustomFontFamily,
  );
  final List<String>? effectiveFallback = resolveWatermarkFontFallback(
    style.cameraFont,
    systemFamily: fontFamily,
    baseFallback: fontFamilyFallback,
    customFontFamily: style.cameraCustomFontFamily,
  );

  final TextPainter? titlePainter = style.showTitle
      ? layoutSingleLine(
          title,
          TextStyle(
            color: ink,
            fontSize: titleSize,
            height: 1.10,
            fontWeight: FontWeight.w700,
            letterSpacing: -refSpan * 0.00035,
            shadows: textShadows,
            fontFamily: effectiveFont,
            fontFamilyFallback: effectiveFallback,
          ),
          maxWidth: cw * 0.90,
          ellipsis: '…',
        )
      : null;

  final TextPainter? subtitlePainter =
      (style.showSubtitle && subtitle.isNotEmpty)
      ? layoutSingleLine(
          subtitle,
          TextStyle(
            color: mutedInk,
            fontSize: subtitleSize,
            height: 1.15,
            fontWeight: FontWeight.w500,
            letterSpacing: refSpan * 0.0018,
            shadows: textShadows,
            fontFamily: effectiveFont,
            fontFamilyFallback: effectiveFallback,
          ),
          maxWidth: cw * 0.88,
          ellipsis: '…',
        )
      : null;

  try {
    final bool hasCaption = titlePainter != null || subtitlePainter != null;
    final double titleBlock = titlePainter != null
        ? titlePainter.height +
              (subtitlePainter == null
                  ? 0
                  : titleToSubtitleGap + subtitlePainter.height)
        : (subtitlePainter?.height ?? 0);
    final double topPadding = math.min(margin, ch * 0.06);
    final double titleReserve = hasCaption
        ? cameraToTitleGap + titleBlock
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
    final double minArtHFloor = math.min(ch * 0.30, cw * 0.12);
    final double maxArtH = math.max(
      minArtHFloor,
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
        artW = artH * rawAspect;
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
      final double titleY = artRect.bottom + cameraToTitleGap;
      titlePainter.paint(
        canvas,
        Offset(camRect.left + (cw - titlePainter.width) / 2, titleY),
      );
      if (subtitlePainter != null) {
        subtitlePainter.paint(
          canvas,
          Offset(
            camRect.left + (cw - subtitlePainter.width) / 2,
            titleY + titlePainter.height + titleToSubtitleGap,
          ),
        );
      }
    } else if (subtitlePainter != null) {
      subtitlePainter.paint(
        canvas,
        Offset(
          camRect.left + (cw - subtitlePainter.width) / 2,
          artRect.bottom + cameraToTitleGap,
        ),
      );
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
  PhotoExif? exif,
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
        exif: exif,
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
    this.exif,
    this.preblurredBackdrop,
    this.bgImage,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : style = style.clone(),
       _signature = Object.hashAll(<Object?>[
         template.id,
         style.cameraScale,
         style.showTitle,
         style.showSubtitle,
         style.title,
         style.subtitle,
         style.titleScale,
         style.subtitleScale,
         style.watermark.use35mmFocal,
         exif,
         style.screenFit,
         style.screenGlare,
         style.topColor.toARGB32(),
         style.cameraBgStyle,
         style.cameraBgBlur,
         style.cameraBgImagePath,
         style.landscapeLayout,
         style.portraitLayout,
         style.portraitOrder,
         style.portraitCameraOrientation,
         style.cameraFont,
         style.cameraCustomFontFamily,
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
  final PhotoExif? exif;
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
      landscapeLayout: style.landscapeLayout,
      portraitLayout: style.portraitLayout,
      portraitOrder: style.portraitOrder,
    );
    paintPoster(
      canvas,
      plan,
      style,
      template,
      camera,
      photo,
      exif: exif,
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
