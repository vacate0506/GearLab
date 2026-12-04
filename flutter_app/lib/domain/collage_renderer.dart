import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'models.dart';
import 'poster_renderer.dart' show inkOn, mutedInkOn;

/// Applies tasteful editorial defaults when switching [CollageTemplate].
void applyCollageTemplateDefaults(
  CollageSettings settings,
  CollageTemplate template,
) {
  settings.template = template;
  switch (template) {
    case CollageTemplate.grid9:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.045;
      settings.spacing = 0.016;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.grid9Numbered:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.055;
      settings.spacing = 0.018;
      settings.cornerRadius = 0.0;
      settings.showHeader = true;
      settings.showNumbers = true;
    case CollageTemplate.grid4:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.045;
      settings.spacing = 0.016;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.grid6:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.048;
      settings.spacing = 0.016;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.triptych:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.085;
      settings.spacing = 0.024;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.longVertical:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.auto;
      settings.outerPadding = 0.035;
      settings.spacing = 0.018;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.longHorizontal:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.auto;
      settings.outerPadding = 0.030;
      settings.spacing = 0.016;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.beforeAfterH:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r4x5;
      settings.outerPadding = 0.030;
      settings.spacing = 0.012;
      settings.showHeader = false;
      settings.showNumbers = false;
      settings.showBeforeAfterLabels = false;
    case CollageTemplate.beforeAfterV:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.030;
      settings.spacing = 0.012;
      settings.showHeader = false;
      settings.showNumbers = false;
      settings.showBeforeAfterLabels = false;
  }
}

/// A single photo cell inside a computed [CollagePlan].
class CollageCell {
  const CollageCell({
    required this.photoIndex,
    required this.rect,
    this.numberLabel,
    this.badgeLabel,
  });

  final int photoIndex;
  final Rect rect;
  final String? numberLabel;
  final String? badgeLabel;
}

/// Geometry plan shared by live preview and export so both render identically.
class CollagePlan {
  const CollagePlan({
    required this.canvasWidth,
    required this.canvasHeight,
    required this.cells,
    required this.headerRect,
    required this.cornerRadius,
    required this.numberHeight,
  });

  final double canvasWidth;
  final double canvasHeight;
  final List<CollageCell> cells;
  final Rect? headerRect;
  final double cornerRadius;
  final double numberHeight;

  Size get size => Size(canvasWidth, canvasHeight);
  double get aspect => canvasWidth / math.max(1.0, canvasHeight);

  static CollagePlan compute({
    required double outputWidth,
    required List<double> photoAspects,
    required CollageSettings settings,
  }) {
    final List<double> safeAspects = photoAspects.isEmpty
        ? <double>[1.5]
        : photoAspects.map((double a) => a.clamp(0.35, 3.0).toDouble()).toList();
    final double w = math.max(64.0, outputWidth);
    final double pad = w * settings.outerPadding;
    final double gap = w * settings.spacing;
    final bool hasHeader =
        settings.showHeader && settings.headerTitle.trim().isNotEmpty;
    final double headerH = hasHeader ? w * 0.072 : 0.0;
    final double headerGap = hasHeader ? w * 0.028 : 0.0;

    if (settings.template == CollageTemplate.longVertical) {
      return _computeLongVertical(
        w: w,
        aspects: safeAspects,
        pad: pad,
        gap: gap,
        headerH: headerH,
        headerGap: headerGap,
        settings: settings,
      );
    }

    if (settings.template == CollageTemplate.longHorizontal) {
      return _computeLongHorizontal(
        w: w,
        aspects: safeAspects,
        pad: pad,
        gap: gap,
        headerH: headerH,
        headerGap: headerGap,
        settings: settings,
      );
    }

    final int maxSlots = switch (settings.template) {
      CollageTemplate.grid9 || CollageTemplate.grid9Numbered => 9,
      CollageTemplate.grid4 => 4,
      CollageTemplate.grid6 => 6,
      CollageTemplate.triptych => 3,
      CollageTemplate.beforeAfterH || CollageTemplate.beforeAfterV => 2,
      _ => safeAspects.length,
    };
    final int count = math.min(safeAspects.length, maxSlots);

    final int cols;
    final int rows;
    switch (settings.template) {
      case CollageTemplate.grid9:
      case CollageTemplate.grid9Numbered:
        cols = count <= 1 ? 1 : (count <= 4 ? 2 : 3);
        rows = (count / cols).ceil();
      case CollageTemplate.grid4:
        cols = count <= 1 ? 1 : 2;
        rows = (count / cols).ceil();
      case CollageTemplate.grid6:
        cols = count <= 1 ? 1 : 2;
        rows = (count / cols).ceil();
      case CollageTemplate.triptych:
        cols = 1;
        rows = math.max(1, count);
      case CollageTemplate.beforeAfterH:
        cols = math.max(1, count);
        rows = 1;
      case CollageTemplate.beforeAfterV:
        cols = 1;
        rows = math.max(1, count);
      default:
        cols = 1;
        rows = math.max(1, count);
    }

    final double targetAspect = _resolveAspect(
      settings.aspect,
      template: settings.template,
      cols: cols,
      rows: rows,
    );
    final double h = (w / targetAspect).roundToDouble();

    final bool numbered =
        settings.showNumbers &&
        settings.template != CollageTemplate.beforeAfterH &&
        settings.template != CollageTemplate.beforeAfterV;
    final double numberH = numbered ? math.max(6.0, w * 0.036) : 0.0;
    final double rowExtraGap = numbered ? math.max(3.0, w * 0.012) : 0.0;

    final Rect? headerRect = hasHeader
        ? Rect.fromLTWH(pad, pad, w - pad * 2, headerH)
        : null;
    final double contentTop = pad + headerH + headerGap;
    final double contentW = math.max(10.0, w - pad * 2);
    final double contentH = math.max(10.0, h - contentTop - pad);

    final double cellW = (contentW - gap * (cols - 1)) / cols;
    final double totalRowGaps = (gap + rowExtraGap) * (rows - 1);
    final double cellH = math.max(
      8.0,
      (contentH - totalRowGaps - numberH * rows) / rows,
    );

    final List<CollageCell> cells = <CollageCell>[];
    final bool showBa =
        settings.showBeforeAfterLabels &&
        (settings.template == CollageTemplate.beforeAfterH ||
            settings.template == CollageTemplate.beforeAfterV);

    for (int i = 0; i < count; i++) {
      final int r = i ~/ cols;
      final int c = i % cols;
      final double x = pad + c * (cellW + gap);
      final double y = contentTop + r * (cellH + numberH + gap + rowExtraGap);
      String? badge;
      if (showBa) {
        badge = i == 0 ? 'Before' : 'After';
      }
      cells.add(
        CollageCell(
          photoIndex: i,
          rect: Rect.fromLTWH(x, y, cellW, cellH),
          numberLabel: numbered ? (i + 1).toString().padLeft(2, '0') : null,
          badgeLabel: badge,
        ),
      );
    }

    return CollagePlan(
      canvasWidth: w,
      canvasHeight: h,
      cells: cells,
      headerRect: headerRect,
      cornerRadius: math.min(cellW, cellH) * settings.cornerRadius,
      numberHeight: numberH,
    );
  }

  static CollagePlan _computeLongVertical({
    required double w,
    required List<double> aspects,
    required double pad,
    required double gap,
    required double headerH,
    required double headerGap,
    required CollageSettings settings,
  }) {
    final double innerW = math.max(10.0, w - pad * 2);
    final double numberH = settings.showNumbers ? math.max(6.0, w * 0.036) : 0.0;
    final Rect? headerRect = headerH > 0
        ? Rect.fromLTWH(pad, pad, innerW, headerH)
        : null;
    double y = pad + headerH + headerGap;
    final List<CollageCell> cells = <CollageCell>[];
    for (int i = 0; i < aspects.length; i++) {
      final double itemH = (innerW / aspects[i]).roundToDouble();
      cells.add(
        CollageCell(
          photoIndex: i,
          rect: Rect.fromLTWH(pad, y, innerW, itemH),
          numberLabel: settings.showNumbers
              ? (i + 1).toString().padLeft(2, '0')
              : null,
        ),
      );
      y += itemH + numberH;
      if (i < aspects.length - 1) y += gap;
    }
    final double totalH = (y + pad).roundToDouble();
    return CollagePlan(
      canvasWidth: w,
      canvasHeight: totalH,
      cells: cells,
      headerRect: headerRect,
      cornerRadius: innerW * settings.cornerRadius * 0.5,
      numberHeight: numberH,
    );
  }

  static CollagePlan _computeLongHorizontal({
    required double w,
    required List<double> aspects,
    required double pad,
    required double gap,
    required double headerH,
    required double headerGap,
    required CollageSettings settings,
  }) {
    final double sumAspects = aspects.fold<double>(
      0.0,
      (double s, double a) => s + a,
    );
    // Size padding and gaps proportionally to the strip's row height (mirroring
    // _computeLongVertical), so every photo fits cleanly inside [0, w] with
    // zero horizontal clipping regardless of photo count.
    final double widthFactor =
        sumAspects +
        settings.outerPadding * 2.0 +
        settings.spacing * math.max(0, aspects.length - 1);
    final double rowH = (w / math.max(0.5, widthFactor));
    final double hPad = rowH * settings.outerPadding;
    final double hGap = rowH * settings.spacing;
    final bool hasHeader = headerH > 0;
    final double hHeaderH = hasHeader ? math.max(8.0, rowH * 0.14) : 0.0;
    final double hHeaderGap = hasHeader ? rowH * 0.05 : 0.0;
    final double numberH = settings.showNumbers
        ? math.max(4.0, rowH * 0.08)
        : 0.0;
    final Rect? headerRect = hasHeader
        ? Rect.fromLTWH(hPad, hPad, math.max(10.0, w - hPad * 2), hHeaderH)
        : null;
    final double top = hPad + hHeaderH + hHeaderGap;
    double x = hPad;
    final List<CollageCell> cells = <CollageCell>[];
    for (int i = 0; i < aspects.length; i++) {
      final double cellW = rowH * aspects[i];
      cells.add(
        CollageCell(
          photoIndex: i,
          rect: Rect.fromLTWH(x, top, cellW, rowH),
          numberLabel: settings.showNumbers
              ? (i + 1).toString().padLeft(2, '0')
              : null,
        ),
      );
      x += cellW + hGap;
    }
    final double totalH = math.max(16.0, (top + rowH + numberH + hPad).roundToDouble());
    return CollagePlan(
      canvasWidth: w,
      canvasHeight: totalH,
      cells: cells,
      headerRect: headerRect,
      cornerRadius: rowH * settings.cornerRadius,
      numberHeight: numberH,
    );
  }

  static double _resolveAspect(
    CollageAspect aspect, {
    required CollageTemplate template,
    required int cols,
    required int rows,
  }) {
    return switch (aspect) {
      CollageAspect.r3x4 => 3.0 / 4.0,
      CollageAspect.r4x5 => 4.0 / 5.0,
      CollageAspect.r1x1 => 1.0,
      CollageAspect.r9x16 => 9.0 / 16.0,
      CollageAspect.r16x9 => 16.0 / 9.0,
      CollageAspect.auto => switch (template) {
        CollageTemplate.triptych => 3.0 / 4.0,
        CollageTemplate.beforeAfterH => 4.0 / 3.0,
        CollageTemplate.beforeAfterV => 3.0 / 4.0,
        _ => (cols / math.max(1, rows)).clamp(0.60, 1.65),
      },
    };
  }
}

/// Paints a collage frame onto [canvas]. Shared by live preview and export.
void paintCollage({
  required Canvas canvas,
  required CollagePlan plan,
  required CollageSettings settings,
  required List<ui.Image> photos,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final Rect bounds = Offset.zero & plan.size;
  canvas.save();
  canvas.clipRect(bounds);
  canvas.drawRect(bounds, Paint()..color = settings.bgColor);

  final Color ink = inkOn(settings.bgColor);
  final Color muted = mutedInkOn(settings.bgColor);

  if (plan.headerRect != null && settings.headerTitle.trim().isNotEmpty) {
    final double fontSize = math.min(
      plan.headerRect!.height * 0.62,
      (plan.canvasWidth * 0.036).clamp(6.0, plan.canvasWidth * 0.06),
    ).clamp(6.0, plan.canvasWidth * 0.06);
    final TextPainter titlePainter = TextPainter(
      text: TextSpan(
        text: settings.headerTitle.trim(),
        style: TextStyle(
          color: muted.withValues(alpha: 0.85),
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          letterSpacing: fontSize * 0.03,
          height: 1.2,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: plan.headerRect!.width);
    final double y =
        plan.headerRect!.top + (plan.headerRect!.height - titlePainter.height) * 0.5;
    titlePainter.paint(canvas, Offset(plan.headerRect!.left, y));
  }

  for (final CollageCell cell in plan.cells) {
    final RRect rrect = RRect.fromRectAndRadius(
      cell.rect,
      Radius.circular(plan.cornerRadius),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    if (cell.photoIndex >= 0 && cell.photoIndex < photos.length) {
      final ui.Image photo = photos[cell.photoIndex];
      final Rect src = _coverSrc(
        Size(photo.width.toDouble(), photo.height.toDouble()),
        cell.rect.size,
      );
      canvas.drawImageRect(
        photo,
        src,
        cell.rect,
        Paint()..filterQuality = FilterQuality.high,
      );
    } else {
      canvas.drawRect(cell.rect, Paint()..color = muted.withValues(alpha: 0.14));
    }
    if (cell.badgeLabel != null) {
      _paintBadge(
        canvas,
        cell.rect,
        cell.badgeLabel!,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      );
    }
    canvas.restore();

    if (cell.numberLabel != null && plan.numberHeight > 0) {
      final double numSize = (plan.numberHeight * 0.56).clamp(5.0, 48.0);
      final TextPainter numPainter = TextPainter(
        text: TextSpan(
          text: cell.numberLabel,
          style: TextStyle(
            color: ink.withValues(alpha: 0.72),
            fontSize: numSize,
            fontWeight: FontWeight.w500,
            letterSpacing: numSize * 0.08,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: cell.rect.width);
      final double nx = cell.rect.left + (cell.rect.width - numPainter.width) * 0.5;
      final double ny =
          cell.rect.bottom + (plan.numberHeight - numPainter.height) * 0.55;
      numPainter.paint(canvas, Offset(nx, ny));
    }
  }

  canvas.restore();
}

void _paintBadge(
  Canvas canvas,
  Rect rect,
  String label, {
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final double fontSize = (math.min(rect.width, rect.height) * 0.068).clamp(
    6.5,
    46.0,
  );
  final TextPainter tp = TextPainter(
    text: TextSpan(
      text: label,
      style: TextStyle(
        color: const Color(0xFFFFFFFF),
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final double padH = fontSize * 0.55;
  final double padV = fontSize * 0.28;
  final double margin = math.max(4.0, fontSize * 0.7);
  final Rect pill = Rect.fromLTWH(
    rect.left + margin,
    rect.bottom - margin - tp.height - padV * 2,
    tp.width + padH * 2,
    tp.height + padV * 2,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(pill, Radius.circular(fontSize * 0.35)),
    Paint()..color = const Color(0x8A000000),
  );
  tp.paint(canvas, Offset(pill.left + padH, pill.top + padV));
}

Rect _coverSrc(Size src, Size dst) {
  final double srcAspect = src.width / math.max(1.0, src.height);
  final double dstAspect = dst.width / math.max(1.0, dst.height);
  if (srcAspect > dstAspect) {
    final double w = src.height * dstAspect;
    return Rect.fromLTWH((src.width - w) * 0.5, 0, w, src.height);
  }
  final double h = src.width / dstAspect;
  return Rect.fromLTWH(0, (src.height - h) * 0.5, src.width, h);
}

/// Off-screen export entry point for collage mode.
Future<ui.Image> renderCollage({
  required CollagePlan plan,
  required CollageSettings settings,
  required List<ui.Image> photos,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder, Offset.zero & plan.size);
  paintCollage(
    canvas: canvas,
    plan: plan,
    settings: settings,
    photos: photos,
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
}

class CollagePainter extends CustomPainter {
  CollagePainter({
    required CollageSettings settings,
    required List<ui.Image> photos,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : settings = settings.clone(),
       photos = List<ui.Image>.unmodifiable(photos),
       _signature = Object.hashAll(<Object?>[
         settings.template,
         settings.aspect,
         settings.bgColor.toARGB32(),
         settings.outerPadding,
         settings.spacing,
         settings.cornerRadius,
         settings.showHeader,
         settings.headerTitle,
         settings.showNumbers,
         settings.showBeforeAfterLabels,
         Object.hashAll(photos.map(identityHashCode)),
         fontFamily,
         fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback),
       ]);

  final CollageSettings settings;
  final List<ui.Image> photos;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;
  final int _signature;

  @override
  void paint(Canvas canvas, Size size) {
    final List<double> aspects = photos
        .map((ui.Image img) => img.width / math.max(1, img.height))
        .toList(growable: false);
    final CollagePlan plan = CollagePlan.compute(
      outputWidth: size.width,
      photoAspects: aspects,
      settings: settings,
    );
    paintCollage(
      canvas: canvas,
      plan: plan,
      settings: settings,
      photos: photos,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  @override
  bool shouldRepaint(covariant CollagePainter oldDelegate) {
    if (oldDelegate._signature != _signature ||
        oldDelegate.photos.length != photos.length) {
      return true;
    }
    for (int i = 0; i < photos.length; i++) {
      if (!identical(oldDelegate.photos[i], photos[i])) return true;
    }
    return false;
  }
}
