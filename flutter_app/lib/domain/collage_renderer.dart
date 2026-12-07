import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'models.dart';
import 'poster_renderer.dart' show inkOn, mutedInkOn;

/// Returns a fresh [CollageSettings] populated with the editorial defaults for [template].
CollageSettings collageDefaultsFor(CollageTemplate template) {
  final CollageSettings defaults = CollageSettings();
  applyCollageTemplateDefaults(defaults, template);
  return defaults;
}

/// Whether [settings] diverges from its active template's default layout or
/// carries user-customized spacing/radius preferences.
bool hasCustomCollageLayoutSettings(CollageSettings settings) {
  final CollageSettings defaults = collageDefaultsFor(settings.template);
  if (!settings.template.isLongStrip && settings.aspect != defaults.aspect) {
    return true;
  }
  if (!settings.template.isSlice) {
    if ((settings.outerPadding - defaults.outerPadding).abs() > 0.0005 ||
        (settings.spacing - defaults.spacing).abs() > 0.0005 ||
        settings.preferredOuterPadding != null ||
        settings.preferredSpacing != null) {
      return true;
    }
  }
  return (settings.cornerRadius - defaults.cornerRadius).abs() > 0.0005 ||
      settings.preferredCornerRadius != null;
}

/// Applies tasteful editorial defaults when switching [CollageTemplate].
///
/// When [preserveUserStyle] is true, any padding, spacing, corner radius, or
/// background color explicitly customized by the user is carried over onto the
/// newly selected template (slice templates always stay zero-margin).
void applyCollageTemplateDefaults(
  CollageSettings settings,
  CollageTemplate template, {
  bool preserveUserStyle = false,
}) {
  settings.template = template;
  switch (template) {
    case CollageTemplate.grid9:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.grid9Numbered:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.03;
      settings.spacing = 0.01;
      settings.cornerRadius = 0.0;
      settings.showHeader = true;
      settings.showNumbers = true;
    case CollageTemplate.grid4:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.grid6:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.triptych:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.04;
      settings.spacing = 0.01;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.longVertical:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.auto;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.longHorizontal:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.auto;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.beforeAfterH:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r4x5;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
      settings.showBeforeAfterLabels = false;
    case CollageTemplate.beforeAfterV:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r3x4;
      settings.outerPadding = 0.01;
      settings.spacing = 0.005;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
      settings.showBeforeAfterLabels = false;
    case CollageTemplate.sliceGrid9:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.0;
      settings.spacing = 0.0;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.sliceStrip3:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.auto;
      settings.outerPadding = 0.0;
      settings.spacing = 0.0;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
    case CollageTemplate.sliceGrid4:
      settings.bgColor = const Color(0xFFFFFFFF);
      settings.aspect = CollageAspect.r1x1;
      settings.outerPadding = 0.0;
      settings.spacing = 0.0;
      settings.cornerRadius = 0.0;
      settings.showHeader = false;
      settings.showNumbers = false;
  }
  if (preserveUserStyle) {
    if (!template.isSlice) {
      if (settings.preferredOuterPadding != null) {
        settings.outerPadding = settings.preferredOuterPadding!;
      }
      if (settings.preferredSpacing != null) {
        settings.spacing = settings.preferredSpacing!;
      }
    }
    if (settings.preferredCornerRadius != null) {
      settings.cornerRadius = settings.preferredCornerRadius!;
    }
    if (settings.preferredBgColor != null) {
      settings.bgColor = settings.preferredBgColor!;
    }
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

    if (settings.template.isSlice) {
      return _computeSlice(
        w: w,
        photoAspect: safeAspects.first,
        settings: settings,
      );
    }

    final int maxSlots = settings.template.maxSlots ?? safeAspects.length;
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
        final String beforeText = settings.beforeLabel.trim().isEmpty
            ? 'Before'
            : settings.beforeLabel.trim();
        final String afterText = settings.afterLabel.trim().isEmpty
            ? 'After'
            : settings.afterLabel.trim();
        badge = i == 0 ? beforeText : afterText;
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

  static CollagePlan _computeSlice({
    required double w,
    required double photoAspect,
    required CollageSettings settings,
  }) {
    final int cols = settings.template.sliceCols;
    final int rows = settings.template.sliceRows;
    final double targetAspect = switch (settings.aspect) {
      CollageAspect.auto =>
        settings.template == CollageTemplate.sliceStrip3
            ? photoAspect.clamp(1.15, 3.0).toDouble()
            : 1.0,
      CollageAspect.r3x4 => 3.0 / 4.0,
      CollageAspect.r4x5 => 4.0 / 5.0,
      CollageAspect.r1x1 => 1.0,
      CollageAspect.r9x16 => 9.0 / 16.0,
      CollageAspect.r16x9 => 16.0 / 9.0,
    };
    final double h = math.max(16.0, (w / targetAspect).roundToDouble());
    final double cellW = w / cols;
    final double cellH = h / rows;
    final List<CollageCell> cells = <CollageCell>[];
    for (int i = 0; i < cols * rows; i++) {
      final int r = i ~/ cols;
      final int c = i % cols;
      cells.add(
        CollageCell(
          photoIndex: 0,
          rect: Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH),
          numberLabel: (i + 1).toString().padLeft(2, '0'),
        ),
      );
    }
    return CollagePlan(
      canvasWidth: w,
      canvasHeight: h,
      cells: cells,
      headerRect: null,
      cornerRadius: math.min(cellW, cellH) * settings.cornerRadius,
      numberHeight: 0.0,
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

/// Paints a collage frame (or social-slice preview with optical cut guides)
/// onto [canvas]. Shared by live preview and export.
void paintCollage({
  required Canvas canvas,
  required CollagePlan plan,
  required CollageSettings settings,
  required List<ui.Image> photos,
  List<Offset>? cellAlignments,
  int? activeCellIndex,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final Rect bounds = Offset.zero & plan.size;
  canvas.save();
  canvas.clipRect(bounds);
  canvas.drawRect(bounds, Paint()..color = settings.bgColor);

  if (settings.template.isSlice) {
    _paintSlicePreview(
      canvas: canvas,
      plan: plan,
      settings: settings,
      photo: photos.isNotEmpty ? photos.first : null,
      align: cellAlignments != null && cellAlignments.isNotEmpty
          ? cellAlignments.first
          : Offset.zero,
      activeHighlight: activeCellIndex != null,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    canvas.restore();
    return;
  }

  final Color ink = inkOn(settings.bgColor);
  final Color muted = mutedInkOn(settings.bgColor);

  _paintCollageHeader(
    canvas: canvas,
    plan: plan,
    settings: settings,
    muted: muted,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
  );

  for (int i = 0; i < plan.cells.length; i++) {
    final CollageCell cell = plan.cells[i];
    final RRect rrect = _paintCollageCell(
      canvas: canvas,
      cell: cell,
      cornerRadius: plan.cornerRadius,
      photos: photos,
      cellAlignments: cellAlignments,
      muted: muted,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );

    if (activeCellIndex == i) {
      canvas.drawRRect(
        rrect.deflate(1.0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xE6FFFFFF),
      );
      canvas.drawRRect(
        rrect.deflate(2.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0x80000000),
      );
    }

    _paintCollageNumber(
      canvas: canvas,
      cell: cell,
      numberHeight: plan.numberHeight,
      ink: ink,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  canvas.restore();
}

void _paintCollageHeader({
  required Canvas canvas,
  required CollagePlan plan,
  required CollageSettings settings,
  required Color muted,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  if (plan.headerRect == null || settings.headerTitle.trim().isEmpty) return;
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
  try {
    final double y =
        plan.headerRect!.top +
        (plan.headerRect!.height - titlePainter.height) * 0.5;
    titlePainter.paint(canvas, Offset(plan.headerRect!.left, y));
  } finally {
    titlePainter.dispose();
  }
}

RRect _paintCollageCell({
  required Canvas canvas,
  required CollageCell cell,
  required double cornerRadius,
  required List<ui.Image> photos,
  required List<Offset>? cellAlignments,
  required Color muted,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final RRect rrect = RRect.fromRectAndRadius(
    cell.rect,
    Radius.circular(cornerRadius),
  );
  canvas.save();
  canvas.clipRRect(rrect);
  if (cell.photoIndex >= 0 && cell.photoIndex < photos.length) {
    final ui.Image photo = photos[cell.photoIndex];
    final Offset align =
        cellAlignments != null && cell.photoIndex < cellAlignments.length
        ? cellAlignments[cell.photoIndex]
        : Offset.zero;
    final Rect src = computeCoverSourceRect(
      Size(photo.width.toDouble(), photo.height.toDouble()),
      cell.rect.size,
      align: align,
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
  return rrect;
}

void _paintCollageNumber({
  required Canvas canvas,
  required CollageCell cell,
  required double numberHeight,
  required Color ink,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  if (cell.numberLabel == null || numberHeight <= 0) return;
  final double numSize = (numberHeight * 0.56).clamp(5.0, 48.0);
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
  try {
    final double nx =
        cell.rect.left + (cell.rect.width - numPainter.width) * 0.5;
    final double ny =
        cell.rect.bottom + (numberHeight - numPainter.height) * 0.55;
    numPainter.paint(canvas, Offset(nx, ny));
  } finally {
    numPainter.dispose();
  }
}

void _paintSlicePreview({
  required Canvas canvas,
  required CollagePlan plan,
  required CollageSettings settings,
  required ui.Image? photo,
  required Offset align,
  required bool activeHighlight,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final Rect bounds = Offset.zero & plan.size;
  if (photo != null) {
    final Rect src = computeCoverSourceRect(
      Size(photo.width.toDouble(), photo.height.toDouble()),
      plan.size,
      align: align,
    );
    canvas.drawImageRect(
      photo,
      src,
      bounds,
      Paint()..filterQuality = FilterQuality.high,
    );
  } else {
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF202226));
  }

  // Crisp dual-contrast optical slice guide lines (preview only; exported tiles
  // are individually cropped without guide lines).
  final int cols = settings.template.sliceCols;
  final int rows = settings.template.sliceRows;
  final double cellW = plan.canvasWidth / cols;
  final double cellH = plan.canvasHeight / rows;
  final Paint shadowLine = Paint()
    ..color = const Color(0x66000000)
    ..strokeWidth = 2.4;
  final Paint whiteLine = Paint()
    ..color = const Color(0xE6FFFFFF)
    ..strokeWidth = 1.2;

  for (int c = 1; c < cols; c++) {
    final double x = c * cellW;
    canvas.drawLine(Offset(x, 0), Offset(x, plan.canvasHeight), shadowLine);
    canvas.drawLine(Offset(x, 0), Offset(x, plan.canvasHeight), whiteLine);
  }
  for (int r = 1; r < rows; r++) {
    final double y = r * cellH;
    canvas.drawLine(Offset(0, y), Offset(plan.canvasWidth, y), shadowLine);
    canvas.drawLine(Offset(0, y), Offset(plan.canvasWidth, y), whiteLine);
  }

  // Subtle tile order badges (01..09 / 01..03 / 01..04)
  for (final CollageCell cell in plan.cells) {
    final String? label = cell.numberLabel;
    if (label == null) continue;
    final double fontSize = (math.min(cell.rect.width, cell.rect.height) * 0.13)
        .clamp(9.0, 22.0);
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: const Color(0xFFFFFFFF),
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    try {
      final double padH = fontSize * 0.45;
      final double padV = fontSize * 0.22;
      final double inset = math.max(5.0, fontSize * 0.45);
      final Rect pill = Rect.fromLTWH(
        cell.rect.left + inset,
        cell.rect.top + inset,
        tp.width + padH * 2,
        tp.height + padV * 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pill, Radius.circular(fontSize * 0.3)),
        Paint()..color = const Color(0x7A000000),
      );
      tp.paint(canvas, Offset(pill.left + padH, pill.top + padV));
    } finally {
      tp.dispose();
    }
  }

  if (activeHighlight) {
    canvas.drawRect(
      bounds.deflate(1.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xE6FFFFFF),
    );
  }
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
  try {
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
  } finally {
    tp.dispose();
  }
}

/// Computes the source crop rectangle inside [src] that covers [dst], shifted
/// by normalized focus [align] (`-1..1` on each axis, `Offset.zero` centered).
Rect computeCoverSourceRect(
  Size src,
  Size dst, {
  Offset align = Offset.zero,
}) {
  final double srcAspect = src.width / math.max(1.0, src.height);
  final double dstAspect = dst.width / math.max(1.0, dst.height);
  final double tx = (align.dx.clamp(-1.0, 1.0) + 1.0) * 0.5;
  final double ty = (align.dy.clamp(-1.0, 1.0) + 1.0) * 0.5;
  if (srcAspect > dstAspect) {
    final double w = src.height * dstAspect;
    return Rect.fromLTWH((src.width - w) * tx, 0, w, src.height);
  }
  final double h = src.width / dstAspect;
  return Rect.fromLTWH(0, (src.height - h) * ty, src.width, h);
}

/// Converts a screen-space pointer drag [dragDelta] inside a cell of [cellSize]
/// displaying [photoSize] into an updated normalized crop alignment in `[-1, 1]`.
Offset panCropAlignment({
  required Offset current,
  required Offset dragDelta,
  required Size photoSize,
  required Size cellSize,
}) {
  if (photoSize.width <= 0 ||
      photoSize.height <= 0 ||
      cellSize.width <= 0 ||
      cellSize.height <= 0) {
    return current;
  }
  final double scale = math.max(
    cellSize.width / photoSize.width,
    cellSize.height / photoSize.height,
  );
  final double slackX = photoSize.width * scale - cellSize.width;
  final double slackY = photoSize.height * scale - cellSize.height;
  final double nextX = slackX > 0.5
      ? (current.dx - dragDelta.dx * 2.0 / slackX).clamp(-1.0, 1.0).toDouble()
      : 0.0;
  final double nextY = slackY > 0.5
      ? (current.dy - dragDelta.dy * 2.0 / slackY).clamp(-1.0, 1.0).toDouble()
      : 0.0;
  return Offset(nextX, nextY);
}

/// Renders one individual seamless tile (`0 <= tileIndex < cols * rows`) for
/// social-slicing templates (`sliceGrid9`, `sliceStrip3`, `sliceGrid4`).
Future<ui.Image> renderSliceTile({
  required ui.Image photo,
  required CollageSettings settings,
  required Offset cropAlign,
  required int tileIndex,
  required int tileWidth,
}) async {
  final int cols = settings.template.sliceCols;
  final int rows = settings.template.sliceRows;
  final double photoAspect = photo.width / math.max(1, photo.height);
  final CollagePlan plan = CollagePlan.compute(
    outputWidth: (tileWidth * cols).toDouble(),
    photoAspects: <double>[photoAspect],
    settings: settings,
  );
  final int outW = math.max(16, tileWidth);
  final double cellAspect = (plan.canvasWidth / cols) /
      math.max(1.0, plan.canvasHeight / rows);
  final int outH = math.max(16, (outW / cellAspect).round());

  final Rect totalSrc = computeCoverSourceRect(
    Size(photo.width.toDouble(), photo.height.toDouble()),
    plan.size,
    align: cropAlign,
  );
  final int row = tileIndex ~/ cols;
  final int col = tileIndex % cols;
  final double srcTileW = totalSrc.width / cols;
  final double srcTileH = totalSrc.height / rows;
  final Rect tileSrc = Rect.fromLTWH(
    totalSrc.left + col * srcTileW,
    totalSrc.top + row * srcTileH,
    srcTileW,
    srcTileH,
  );
  final Rect dst = Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble());

  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder, dst);
  if (settings.cornerRadius > 0.001) {
    canvas.drawRect(dst, Paint()..color = settings.bgColor);
    final double r = math.min(outW, outH) * settings.cornerRadius;
    canvas.clipRRect(RRect.fromRectAndRadius(dst, Radius.circular(r)));
  }
  canvas.drawImageRect(
    photo,
    tileSrc,
    dst,
    Paint()..filterQuality = FilterQuality.high,
  );
  final ui.Picture picture = recorder.endRecording();
  try {
    return await picture.toImage(outW, outH);
  } finally {
    picture.dispose();
  }
}

/// Renders the two static PNG plates used by Android Media3 GPU Motion Photo
/// compositing:
/// - `basePng`: opaque canvas background + all non-live static photo cells.
/// - `overlayPng`: transparent top layer carrying anti-aliased rounded-corner
///   cutout wedges around live cells, `Before/After` badges, `01..09` numbers,
///   and the optional top header title.
Future<({Uint8List basePng, Uint8List overlayPng})> renderCollageMotionPlates({
  required CollagePlan plan,
  required CollageSettings settings,
  required List<ui.Image> photos,
  required Set<int> livePhotoIndices,
  List<Offset>? cellAlignments,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) async {
  final int w = math.max(2, plan.canvasWidth.round());
  final int h = math.max(2, plan.canvasHeight.round());
  final Rect bounds = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  final Color ink = inkOn(settings.bgColor);
  final Color muted = mutedInkOn(settings.bgColor);

  // 1. Base plate: background + static photo cells only.
  final ui.PictureRecorder baseRec = ui.PictureRecorder();
  final Canvas baseCanvas = Canvas(baseRec, bounds);
  baseCanvas.clipRect(bounds);
  baseCanvas.drawRect(bounds, Paint()..color = settings.bgColor);
  for (final CollageCell cell in plan.cells) {
    if (livePhotoIndices.contains(cell.photoIndex)) continue;
    _paintCollageCell(
      canvas: baseCanvas,
      cell: cell,
      cornerRadius: plan.cornerRadius,
      photos: photos,
      cellAlignments: cellAlignments,
      muted: muted,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }
  final ui.Picture basePic = baseRec.endRecording();
  final ui.Image baseImg;
  try {
    baseImg = await basePic.toImage(w, h);
  } finally {
    basePic.dispose();
  }
  final Uint8List basePng;
  try {
    final ByteData? data = await baseImg.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (data == null) throw StateError('Failed to encode base plate PNG');
    basePng = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    baseImg.dispose();
  }

  // 2. Overlay plate: transparent canvas with rounded-corner masks around live
  //    cells + badges + header + cell numbers.
  final ui.PictureRecorder ovRec = ui.PictureRecorder();
  final Canvas ovCanvas = Canvas(ovRec, bounds);
  ovCanvas.clipRect(bounds);

  final Paint bgPaint = Paint()..color = settings.bgColor;
  for (final CollageCell cell in plan.cells) {
    if (!livePhotoIndices.contains(cell.photoIndex)) continue;
    final RRect rrect = RRect.fromRectAndRadius(
      cell.rect,
      Radius.circular(plan.cornerRadius),
    );
    if (plan.cornerRadius > 0.5) {
      final Path outer = Path()..addRect(cell.rect.inflate(1.0));
      final Path inner = Path()..addRRect(rrect);
      final Path corners = Path.combine(PathOperation.difference, outer, inner);
      ovCanvas.drawPath(corners, bgPaint);
    }
    if (cell.badgeLabel != null) {
      ovCanvas.save();
      ovCanvas.clipRRect(rrect);
      _paintBadge(
        ovCanvas,
        cell.rect,
        cell.badgeLabel!,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      );
      ovCanvas.restore();
    }
  }

  _paintCollageHeader(
    canvas: ovCanvas,
    plan: plan,
    settings: settings,
    muted: muted,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
  );

  for (final CollageCell cell in plan.cells) {
    _paintCollageNumber(
      canvas: ovCanvas,
      cell: cell,
      numberHeight: plan.numberHeight,
      ink: ink,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  final ui.Picture ovPic = ovRec.endRecording();
  final ui.Image ovImg;
  try {
    ovImg = await ovPic.toImage(w, h);
  } finally {
    ovPic.dispose();
  }
  final Uint8List overlayPng;
  try {
    final ByteData? data = await ovImg.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (data == null) throw StateError('Failed to encode overlay plate PNG');
    overlayPng = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    ovImg.dispose();
  }

  return (basePng: basePng, overlayPng: overlayPng);
}

/// Renders an optional transparent corner-mask PNG for rounded social slice
/// live tiles; returns null when corner radius is zero.
Future<Uint8List?> renderSliceCornerOverlayPng({
  required int width,
  required int height,
  required CollageSettings settings,
}) async {
  if (settings.cornerRadius <= 0.001) return null;
  final Rect dst = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final double r = math.min(width, height) * settings.cornerRadius;
  final ui.PictureRecorder rec = ui.PictureRecorder();
  final Canvas canvas = Canvas(rec, dst);
  final Path outer = Path()..addRect(dst);
  final Path inner = Path()..addRRect(RRect.fromRectAndRadius(dst, Radius.circular(r)));
  canvas.drawPath(
    Path.combine(PathOperation.difference, outer, inner),
    Paint()..color = settings.bgColor,
  );
  final ui.Picture pic = rec.endRecording();
  final ui.Image img;
  try {
    img = await pic.toImage(width, height);
  } finally {
    pic.dispose();
  }
  try {
    final ByteData? data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    img.dispose();
  }
}

/// Off-screen export entry point for collage mode.
Future<ui.Image> renderCollage({
  required CollagePlan plan,
  required CollageSettings settings,
  required List<ui.Image> photos,
  List<Offset>? cellAlignments,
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
    cellAlignments: cellAlignments,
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
    List<Offset>? cellAlignments,
    this.activeCellIndex,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : settings = settings.clone(),
       photos = List<ui.Image>.unmodifiable(photos),
       cellAlignments = cellAlignments == null
           ? const <Offset>[]
           : List<Offset>.unmodifiable(cellAlignments),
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
         settings.beforeLabel,
         settings.afterLabel,
         activeCellIndex,
         cellAlignments == null ? null : Object.hashAll(cellAlignments),
         Object.hashAll(photos.map(identityHashCode)),
         fontFamily,
         fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback),
       ]);

  final CollageSettings settings;
  final List<ui.Image> photos;
  final List<Offset> cellAlignments;
  final int? activeCellIndex;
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
      cellAlignments: cellAlignments,
      activeCellIndex: activeCellIndex,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  @override
  bool shouldRepaint(covariant CollagePainter oldDelegate) {
    if (oldDelegate._signature != _signature ||
        oldDelegate.photos.length != photos.length ||
        oldDelegate.cellAlignments.length != cellAlignments.length) {
      return true;
    }
    for (int i = 0; i < photos.length; i++) {
      if (!identical(oldDelegate.photos[i], photos[i])) return true;
    }
    for (int i = 0; i < cellAlignments.length; i++) {
      if (oldDelegate.cellAlignments[i] != cellAlignments[i]) return true;
    }
    return false;
  }
}
