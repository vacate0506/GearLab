import 'dart:math' as math;
import 'dart:ui' as ui;

import 'canvas_utils.dart';
import 'dart:ui' show Color, Offset, Rect;

import 'exif_metadata.dart';

enum ComposeMode { camera, watermark, collage }

enum CameraCategory { digital, film }

enum ScreenFitMode { fill, fit }

enum ExportFormat { jpg }

enum ExportScope { current, all }

enum CameraFinish { black, silver, green, white, orange }

enum CameraBgStyle { solid, blur, image }

enum LandscapePosterLayout { stackBalanced, stackCompact, stackSquare, stackPortrait45 }

enum PortraitPosterLayout { sideBalanced, sideCompact, sideSquare, sideWide169 }

enum PortraitSplitOrder { photoLeft, cameraLeft }

enum PortraitCameraOrientation { cw90, ccw90, horizontal }

enum CollageTemplate {
  grid9,
  grid9Numbered,
  grid4,
  grid6,
  triptych,
  longVertical,
  longHorizontal,
  beforeAfterH,
  beforeAfterV,
  sliceGrid9,
  sliceStrip3,
  sliceGrid4,
}

extension CollageTemplateInfo on CollageTemplate {
  bool get isSlice =>
      this == CollageTemplate.sliceGrid9 ||
      this == CollageTemplate.sliceStrip3 ||
      this == CollageTemplate.sliceGrid4;

  bool get isLongStrip =>
      this == CollageTemplate.longVertical ||
      this == CollageTemplate.longHorizontal;

  bool get supportsCellPan => !isLongStrip;

  /// Fixed slot capacity for grid/strip/comparison collage templates, or
  /// `null` for unconstrained long strips (`longVertical` / `longHorizontal`).
  int? get maxSlots => switch (this) {
    CollageTemplate.grid9 || CollageTemplate.grid9Numbered => 9,
    CollageTemplate.grid4 => 4,
    CollageTemplate.grid6 => 6,
    CollageTemplate.triptych => 3,
    CollageTemplate.beforeAfterH || CollageTemplate.beforeAfterV => 2,
    CollageTemplate.longVertical || CollageTemplate.longHorizontal => null,
    CollageTemplate.sliceGrid9 ||
    CollageTemplate.sliceStrip3 ||
    CollageTemplate.sliceGrid4 => 1,
  };

  int get sliceCols => switch (this) {
    CollageTemplate.sliceGrid9 => 3,
    CollageTemplate.sliceStrip3 => 3,
    CollageTemplate.sliceGrid4 => 2,
    _ => 1,
  };

  int get sliceRows => switch (this) {
    CollageTemplate.sliceGrid9 => 3,
    CollageTemplate.sliceStrip3 => 1,
    CollageTemplate.sliceGrid4 => 2,
    _ => 1,
  };

  int get sliceCount => sliceCols * sliceRows;
}

enum CollageAspect { auto, r3x4, r4x5, r1x1, r9x16, r16x9 }

enum WatermarkBgStyle { blur, solid }

enum WatermarkLayout { centered, splitBar, film }

enum FilmStockId {
  // Slide / Reversal (正片)
  provia100f,
  velvia100,
  ektachrome100,
  kodachrome64,
  // Color Negative & Cinema (负片)
  cinestill800t,
  fujiC200,
  pro400h,
  fujiXtra400,
  ektar100,
  gold200,
  portra160,
  portra400,
  portra800,
  portra800Push1,
  portra800Push2,
  ultramax400,
  verita200d,
  vision3_200t,
  vision3_250d,
  vision3_500t,
  vision3_50d,
  // Black & White (黑白)
  acros100,
  hp5Plus,
  tmax100,
  trix400,
}

enum FilmFormat { f135, f135Half, f135Xpan, f120 }

extension FilmFormatInfo on FilmFormat {
  bool get is135 => this != FilmFormat.f120;

  /// Physical maximum frame number printed on the film rebate:
  /// 36 exposures for 135 rolls (ISO 1007), 16 exposures for 120 rolls (ISO 732).
  int get maxFrameNumber => is135 ? 36 : 16;

  /// Fixed target crop aspect ratio for half-frame (3:4) and XPan (65:24),
  /// or `null` when preserving the original photo aspect ratio.
  double? get forcedCropAspect => switch (this) {
    FilmFormat.f135Half => 18.0 / 24.0,
    FilmFormat.f135Xpan => 65.0 / 24.0,
    FilmFormat.f135 || FilmFormat.f120 => null,
  };
}

enum FilmViewMode { strip, frame }

enum FilmSprocketBg { white, black }

enum DateBackStyle { lcd, dotMatrix }

enum DateBackOrder { ymd, mdy }

enum DateBackPosition { inFrame, interFrame }

enum DateBackCorner { topLeft, topRight, bottomLeft, bottomRight }

class FilmEdgeSettings {
  FilmEdgeSettings({
    this.stock = FilmStockId.portra400,
    this.format = FilmFormat.f135,
    this.viewMode = FilmViewMode.strip,
    this.sprocketBg = FilmSprocketBg.white,
    this.frameNumber = 0,
    this.edgeFog = 0.35,
    this.lightLeak = 0.0,
    this.cameraSeed = 104729,
    this.frameSeed = 1,
    this.customEdgeText = '',
    this.cropAlign = Offset.zero,
  });

  FilmStockId stock;
  FilmFormat format;
  FilmViewMode viewMode;
  FilmSprocketBg sprocketBg;

  /// `0` = automatic sequential numbering from batch index (`1, 2, 3...`),
  /// `1..99` = manual frame number.
  int frameNumber;

  /// Edge fog density (`0.0..2.0`).
  double edgeFog;

  /// Spool light leak intensity (`0.0..2.0`).
  double lightLeak;

  /// Deterministic camera body seed (gate radius & micro-tolerances).
  int cameraSeed;

  /// Deterministic per-frame seed (sprocket phase, fog & leak variations).
  int frameSeed;

  /// Optional custom rebate text overriding the preset stock markings.
  String customEdgeText;

  /// Normalized crop focus offset in `[-1.0, 1.0]` used by Half-frame & XPan.
  Offset cropAlign;

  bool get hasCustomCropAlign =>
      cropAlign.dx.abs() > 0.001 || cropAlign.dy.abs() > 0.001;

  FilmEdgeSettings clone() => FilmEdgeSettings()..copyFrom(this);

  void copyFrom(FilmEdgeSettings other) {
    stock = other.stock;
    format = other.format;
    viewMode = other.viewMode;
    sprocketBg = other.sprocketBg;
    frameNumber = other.frameNumber;
    edgeFog = other.edgeFog;
    lightLeak = other.lightLeak;
    cameraSeed = other.cameraSeed;
    frameSeed = other.frameSeed;
    customEdgeText = other.customEdgeText;
    cropAlign = other.cropAlign;
  }

  void clamp() {
    frameNumber = frameNumber.clamp(0, format.maxFrameNumber);
    edgeFog = edgeFog.isFinite ? edgeFog.clamp(0.0, 2.0).toDouble() : 0.35;
    lightLeak = lightLeak.isFinite ? lightLeak.clamp(0.0, 2.0).toDouble() : 0.0;
    if (customEdgeText.length > 48) {
      customEdgeText = customEdgeText.substring(0, 48);
    }
    final double dx = cropAlign.dx.isFinite
        ? cropAlign.dx.clamp(-1.0, 1.0).toDouble()
        : 0.0;
    final double dy = cropAlign.dy.isFinite
        ? cropAlign.dy.clamp(-1.0, 1.0).toDouble()
        : 0.0;
    cropAlign = (dx.abs() <= 0.001 && dy.abs() <= 0.001)
        ? Offset.zero
        : Offset(dx, dy);
  }
}

class DateBackSettings {
  DateBackSettings({
    this.enabled = false,
    this.style = DateBackStyle.lcd,
    this.dateOrder = DateBackOrder.ymd,
    this.position = DateBackPosition.inFrame,
    this.corner = DateBackCorner.bottomRight,
    this.showShootingData = false,
    this.scale = 1.0,
    this.intensity = 3.5,
    this.customText = '',
  });

  bool enabled;
  DateBackStyle style;
  DateBackOrder dateOrder;
  DateBackPosition position;
  DateBackCorner corner;

  /// Whether to imprint EXIF exposure data (`1/200 F8 50mm`) in the left
  /// inter-frame gap alongside the date stamp.
  bool showShootingData;

  /// Relative glyph scale (`0.60..1.60`).
  double scale;

  /// Optical halation / LED bloom intensity in EV (`0.0..6.0`).
  double intensity;

  /// Optional custom override text; empty falls back to EXIF date.
  String customText;

  DateBackSettings clone() => DateBackSettings()..copyFrom(this);

  void copyFrom(DateBackSettings other) {
    enabled = other.enabled;
    style = other.style;
    dateOrder = other.dateOrder;
    position = other.position;
    corner = other.corner;
    showShootingData = other.showShootingData;
    scale = other.scale;
    intensity = other.intensity;
    customText = other.customText;
  }

  void clamp() {
    scale = scale.isFinite ? scale.clamp(0.60, 1.60).toDouble() : 1.0;
    intensity = intensity.isFinite ? intensity.clamp(0.0, 6.0).toDouble() : 3.5;
    if (customText.length > 40) {
      customText = customText.substring(0, 40);
    }
  }
}

enum WatermarkFont {
  system,
  sans,
  serif,
  mono,
  typewriter,
  editorial,
  script,
  retroMono,
}

/// Metadata for a user-imported local `.ttf` / `.otf` font stored under
/// managed app storage (`appData/fonts/`).
class CustomFontEntry {
  const CustomFontEntry({
    required this.id,
    required this.name,
    required this.path,
  });

  /// Stable family name registered with Flutter's `FontLoader`.
  String get family => 'GearLabCustom_$id';

  final String id;
  final String name;
  final String path;
}

enum WatermarkAspect {
  original,
  landscape,
  r9x16,
  r16x9,
  r4x3,
  r3x2,
  r1x1,
  r4x5,
}

enum WatermarkField { model, params, lens, date, custom }

class CameraTemplate {
  const CameraTemplate({
    required this.id,
    required this.asset,
    required this.brand,
    required this.model,
    required this.displayName,
    required this.aspect,
    required this.screen,
    this.screenInset = 0.06,
    this.finish,
    this.category = CameraCategory.digital,
  });

  final String id;
  final String asset;
  final String brand;
  final String model;
  final String displayName;
  final double aspect;

  /// Normalized screen rectangle inside the camera artwork.
  final Rect screen;

  /// Fraction of the screen's short side kept as a border around the photo.
  /// Zero restores the original edge-to-edge screen fill.
  final double screenInset;

  /// Optional finish label shown when a body ships in multiple colourways
  /// (e.g. black vs silver α7C II / S9).
  final CameraFinish? finish;

  /// Digital back-view camera (photo rendered inside LCD) vs front-view film
  /// camera (no screen cutout, pure camera body paired with the photo).
  final CameraCategory category;

  bool get isFilm => category == CameraCategory.film;
  bool get hasScreen => !isFilm && !screen.isEmpty;
}

class WatermarkSettings {
  WatermarkSettings({
    this.layout = WatermarkLayout.centered,
    this.font = WatermarkFont.system,
    this.customFontFamily = '',
    this.bgStyle = WatermarkBgStyle.blur,
    this.bgColor = const Color(0xFFFFFFFF),
    this.bgBlur = 0.85,
    this.aspect = WatermarkAspect.original,
    this.photoWidthRatio = 0.90,
    this.showRadius = true,
    this.cornerRadius = 2.1,
    this.showShadow = true,
    this.shadowBlur = 6.0,
    List<WatermarkField>? fieldOrder,
    Set<WatermarkField>? enabledFields,
    this.customText = '',
    this.textColor,
    this.use35mmFocal = true,
    this.textScale = 1.0,
    this.bold = true,
    this.italic = false,
    FilmEdgeSettings? filmEdge,
    DateBackSettings? dateBack,
  }) : fieldOrder = _normalizeFieldOrder(fieldOrder),
       enabledFields = enabledFields == null
           ? <WatermarkField>{WatermarkField.model, WatermarkField.params}
           : Set<WatermarkField>.from(enabledFields),
       filmEdge = filmEdge ?? FilmEdgeSettings(),
       dateBack = dateBack ?? DateBackSettings();

  static const List<WatermarkField> defaultFieldOrder = <WatermarkField>[
    WatermarkField.model,
    WatermarkField.params,
    WatermarkField.lens,
    WatermarkField.date,
    WatermarkField.custom,
  ];

  static List<WatermarkField> _normalizeFieldOrder(List<WatermarkField>? raw) {
    final List<WatermarkField> result = <WatermarkField>[];
    if (raw != null) {
      for (final WatermarkField f in raw) {
        if (!result.contains(f)) result.add(f);
      }
    }
    for (final WatermarkField f in defaultFieldOrder) {
      if (!result.contains(f)) result.add(f);
    }
    return result;
  }

  WatermarkLayout layout;
  WatermarkFont font;

  /// Non-empty when a user-imported custom font family is active, overriding [font].
  String customFontFamily;
  WatermarkBgStyle bgStyle;
  Color bgColor;
  double bgBlur;
  WatermarkAspect aspect;
  double photoWidthRatio;
  bool showRadius;
  double cornerRadius;
  bool showShadow;
  double shadowBlur;
  List<WatermarkField> fieldOrder;
  Set<WatermarkField> enabledFields;
  String customText;

  /// Null = automatic contrast against the backdrop; non-null = explicit color.
  Color? textColor;
  bool use35mmFocal;
  double textScale;
  bool bold;
  bool italic;
  FilmEdgeSettings filmEdge;
  DateBackSettings dateBack;

  WatermarkSettings clone() => WatermarkSettings()..copyFrom(this);

  void copyFrom(WatermarkSettings other) {
    layout = other.layout;
    font = other.font;
    customFontFamily = other.customFontFamily;
    bgStyle = other.bgStyle;
    bgColor = other.bgColor;
    bgBlur = other.bgBlur;
    aspect = other.aspect;
    photoWidthRatio = other.photoWidthRatio;
    showRadius = other.showRadius;
    cornerRadius = other.cornerRadius;
    showShadow = other.showShadow;
    shadowBlur = other.shadowBlur;
    fieldOrder = _normalizeFieldOrder(other.fieldOrder);
    enabledFields = Set<WatermarkField>.from(other.enabledFields);
    customText = other.customText;
    textColor = other.textColor;
    use35mmFocal = other.use35mmFocal;
    textScale = other.textScale;
    bold = other.bold;
    italic = other.italic;
    filmEdge.copyFrom(other.filmEdge);
    dateBack.copyFrom(other.dateBack);
  }

  void clamp() {
    bgBlur = bgBlur.clamp(0.20, 1.00).toDouble();
    photoWidthRatio = photoWidthRatio.clamp(0.72, 0.96).toDouble();
    cornerRadius = cornerRadius.clamp(0.0, 5.0).toDouble();
    shadowBlur = shadowBlur.clamp(0.0, 10.0).toDouble();
    textScale = textScale.clamp(0.70, 1.40).toDouble();
    fieldOrder = _normalizeFieldOrder(fieldOrder);
    if (customText.length > 120) {
      customText = customText.substring(0, 120);
    }
    filmEdge.clamp();
    dateBack.clamp();
  }
}

class CollageSettings {
  CollageSettings({
    this.template = CollageTemplate.grid9,
    this.aspect = CollageAspect.r1x1,
    this.bgColor = const Color(0xFFFFFFFF),
    this.outerPadding = 0.01,
    this.spacing = 0.005,
    this.cornerRadius = 0.0,
    this.preferredOuterPadding,
    this.preferredSpacing,
    this.preferredCornerRadius,
    this.preferredBgColor,
    this.showHeader = false,
    this.headerTitle = '',
    this.showNumbers = false,
    this.showBeforeAfterLabels = false,
    this.beforeLabel = 'Before',
    this.afterLabel = 'After',
    this.font = WatermarkFont.system,
    this.customFontFamily = '',
    Map<String, Offset>? cellCropAlign,
  }) : cellCropAlign = cellCropAlign == null
           ? <String, Offset>{}
           : Map<String, Offset>.from(cellCropAlign);

  CollageTemplate template;
  CollageAspect aspect;
  Color bgColor;
  double outerPadding;
  double spacing;
  double cornerRadius;
  double? preferredOuterPadding;
  double? preferredSpacing;
  double? preferredCornerRadius;
  Color? preferredBgColor;
  bool showHeader;
  String headerTitle;
  bool showNumbers;
  bool showBeforeAfterLabels;
  String beforeLabel;
  String afterLabel;
  WatermarkFont font;
  String customFontFamily;

  /// Normalized per-photo crop focus offset in `[-1.0, 1.0]` keyed by photo path.
  /// `Offset.zero` is center; `-1` aligns to top/left; `+1` aligns to bottom/right.
  Map<String, Offset> cellCropAlign;

  Offset cropAlignFor(String key) => cellCropAlign[key] ?? Offset.zero;

  bool get hasCustomCropAlign => cellCropAlign.values.any(
    (Offset o) => o.dx.abs() > 0.001 || o.dy.abs() > 0.001,
  );

  CollageSettings clone() => CollageSettings()..copyFrom(this);

  void copyFrom(CollageSettings other) {
    template = other.template;
    aspect = other.aspect;
    bgColor = other.bgColor;
    outerPadding = other.outerPadding;
    spacing = other.spacing;
    cornerRadius = other.cornerRadius;
    preferredOuterPadding = other.preferredOuterPadding;
    preferredSpacing = other.preferredSpacing;
    preferredCornerRadius = other.preferredCornerRadius;
    preferredBgColor = other.preferredBgColor;
    showHeader = other.showHeader;
    headerTitle = other.headerTitle;
    showNumbers = other.showNumbers;
    showBeforeAfterLabels = other.showBeforeAfterLabels;
    beforeLabel = other.beforeLabel;
    afterLabel = other.afterLabel;
    font = other.font;
    customFontFamily = other.customFontFamily;
    cellCropAlign = Map<String, Offset>.from(other.cellCropAlign);
  }

  void clamp() {
    outerPadding = outerPadding.clamp(0.0, 0.14).toDouble();
    spacing = spacing.clamp(0.0, 0.06).toDouble();
    cornerRadius = cornerRadius.clamp(0.0, 0.08).toDouble();
    preferredOuterPadding = preferredOuterPadding?.clamp(0.0, 0.14).toDouble();
    preferredSpacing = preferredSpacing?.clamp(0.0, 0.06).toDouble();
    preferredCornerRadius = preferredCornerRadius?.clamp(0.0, 0.08).toDouble();
    if (headerTitle.length > 80) headerTitle = headerTitle.substring(0, 80);
    if (beforeLabel.length > 24) beforeLabel = beforeLabel.substring(0, 24);
    if (afterLabel.length > 24) afterLabel = afterLabel.substring(0, 24);
    final Map<String, Offset> sanitized = <String, Offset>{};
    for (final MapEntry<String, Offset> entry in cellCropAlign.entries) {
      final double dx = entry.value.dx.isFinite
          ? entry.value.dx.clamp(-1.0, 1.0).toDouble()
          : 0.0;
      final double dy = entry.value.dy.isFinite
          ? entry.value.dy.clamp(-1.0, 1.0).toDouble()
          : 0.0;
      if (dx.abs() > 0.001 || dy.abs() > 0.001) {
        sanitized[entry.key] = Offset(dx, dy);
      }
    }
    cellCropAlign = sanitized;
  }
}

class StyleSettings {
  static const double kMinTitleScale = 0.60;
  static const double kMaxTitleScale = 1.60;
  static const double kMinSubtitleScale = 0.60;
  static const double kMaxSubtitleScale = 1.80;

  StyleSettings({
    this.mode = ComposeMode.camera,
    this.cameraId = 'ricoh-gr4',
    this.cameraScale = 0.50,
    this.showTitle = true,
    this.showSubtitle = true,
    this.title = '',
    this.subtitle = '',
    this.titleScale = 1.0,
    this.subtitleScale = 1.0,
    this.screenFit = ScreenFitMode.fill,
    this.screenGlare = false,
    this.topColor = const Color(0xFFFFFFFF),
    this.cameraBgStyle = CameraBgStyle.solid,
    this.cameraBgBlur = 0.70,
    this.cameraBgImagePath = '',
    this.landscapeLayout = LandscapePosterLayout.stackBalanced,
    this.portraitLayout = PortraitPosterLayout.sideBalanced,
    this.portraitOrder = PortraitSplitOrder.photoLeft,
    this.portraitCameraOrientation = PortraitCameraOrientation.cw90,
    this.cameraFont = WatermarkFont.system,
    this.cameraCustomFontFamily = '',
    WatermarkSettings? watermark,
    CollageSettings? collage,
  }) : watermark = watermark ?? WatermarkSettings(),
       collage = collage ?? CollageSettings();

  ComposeMode mode;
  String cameraId;
  double cameraScale;
  bool showTitle;
  bool showSubtitle;
  String title;
  String subtitle;
  double titleScale;
  double subtitleScale;
  ScreenFitMode screenFit;
  bool screenGlare;
  Color topColor;
  CameraBgStyle cameraBgStyle;
  double cameraBgBlur;
  String cameraBgImagePath;
  LandscapePosterLayout landscapeLayout;
  PortraitPosterLayout portraitLayout;
  PortraitSplitOrder portraitOrder;
  PortraitCameraOrientation portraitCameraOrientation;
  WatermarkFont cameraFont;
  String cameraCustomFontFamily;
  WatermarkSettings watermark;
  CollageSettings collage;

  StyleSettings clone() => StyleSettings()..copyFrom(this);

  void copyFrom(StyleSettings other) {
    mode = other.mode;
    cameraId = other.cameraId;
    cameraScale = other.cameraScale;
    showTitle = other.showTitle;
    showSubtitle = other.showSubtitle;
    title = other.title;
    subtitle = other.subtitle;
    titleScale = other.titleScale;
    subtitleScale = other.subtitleScale;
    screenFit = other.screenFit;
    screenGlare = other.screenGlare;
    topColor = other.topColor;
    cameraBgStyle = other.cameraBgStyle;
    cameraBgBlur = other.cameraBgBlur;
    cameraBgImagePath = other.cameraBgImagePath;
    landscapeLayout = other.landscapeLayout;
    portraitLayout = other.portraitLayout;
    portraitOrder = other.portraitOrder;
    portraitCameraOrientation = other.portraitCameraOrientation;
    cameraFont = other.cameraFont;
    cameraCustomFontFamily = other.cameraCustomFontFamily;
    watermark.copyFrom(other.watermark);
    collage.copyFrom(other.collage);
  }

  void clamp() {
    cameraScale = cameraScale.clamp(0.34, 0.72);
    titleScale = titleScale.isFinite
        ? titleScale.clamp(kMinTitleScale, kMaxTitleScale).toDouble()
        : 1.0;
    subtitleScale = subtitleScale.isFinite
        ? subtitleScale.clamp(kMinSubtitleScale, kMaxSubtitleScale).toDouble()
        : 1.0;
    cameraBgBlur = cameraBgBlur.isFinite
        ? cameraBgBlur.clamp(0.15, 1.00).toDouble()
        : 0.70;
    if (title.length > 80) title = title.substring(0, 80);
    if (subtitle.length > 120) subtitle = subtitle.substring(0, 120);
    watermark.clamp();
    collage.clamp();
  }

  String resolvedTitle(CameraTemplate template) {
    final String value = title.trim();
    return value.isEmpty ? template.displayName : value;
  }

  String resolvedSubtitle(PhotoExif? exif) {
    final String value = subtitle.trim();
    if (value.isNotEmpty) return value.toUpperCase();
    if (exif == null) return '';
    if (exif.hasCustomParams) return exif.customParams!.trim();
    return exif.formatExposureSummary(use35mmFocal: watermark.use35mmFocal);
  }
}

/// Extracted Motion Photo (Live Photo) sidecar video metadata attached to a [PhotoItem].
class MotionPhotoData {
  const MotionPhotoData({
    required this.videoPath,
    required this.presentationTimestampUs,
    required this.durationMs,
    required this.width,
    required this.height,
    required this.hasAudio,
  });

  final String videoPath;
  final int presentationTimestampUs;
  final int durationMs;
  final int width;
  final int height;
  final bool hasAudio;
}

class PhotoItem {
  PhotoItem({
    required this.path,
    required this.name,
    required ui.Image image,
    required this.style,
    this.exif = PhotoExif.empty,
    this.motionPhoto,
    bool? motionChecked,
    ui.Image? thumbnail,
    int? sourceWidth,
    int? sourceHeight,
  }) : _thumbnail = thumbnail ?? image,
       _stageImage = thumbnail != null ? image : null,
       motionChecked = motionChecked ?? (motionPhoto != null),
       sourceWidth = sourceWidth ?? image.width,
       sourceHeight = sourceHeight ?? image.height;

  final String path;
  final String name;
  final ui.Image _thumbnail;
  ui.Image? _stageImage;
  final int sourceWidth;
  final int sourceHeight;
  StyleSettings style;
  PhotoExif exif;
  MotionPhotoData? motionPhoto;
  bool motionChecked;
  bool exportSelected = true;
  bool managed = false;

  bool get isMotionPhoto => motionPhoto != null;

  /// High-resolution stage image when resident in the LRU cache, falling back
  /// seamlessly to the lightweight [_thumbnail].
  ui.Image get image => _stageImage ?? _thumbnail;

  /// Compact decoded thumbnail for library filmstrips and lists.
  ui.Image get previewThumbnail => _thumbnail;

  bool get hasStageImage => _stageImage != null;

  double get aspect => sourceWidth / math.max(1, sourceHeight);

  void attachStageImage(ui.Image next) {
    if (identical(_stageImage, next)) return;
    final ui.Image? previous = _stageImage;
    _stageImage = next;
    if (previous != null && !identical(previous, _thumbnail)) {
      deferDisposeImage(previous);
    }
  }

  void evictStageImage() {
    final ui.Image? previous = _stageImage;
    _stageImage = null;
    if (previous != null && !identical(previous, _thumbnail)) {
      deferDisposeImage(previous);
    }
  }

  void dispose() {
    evictStageImage();
    deferDisposeImage(_thumbnail);
  }
}

class ExportOptions {
  ExportOptions({
    this.scope = ExportScope.current,
    this.width = 2160,
    this.format = ExportFormat.jpg,
    this.quality = 90,
    this.folder = '',
    this.preserveMotionPhoto = true,
    this.keepMotionAudio = false,
  });

  final ExportScope scope;
  final int width;
  final ExportFormat format;
  final int quality;
  final String folder;
  final bool preserveMotionPhoto;
  final bool keepMotionAudio;

  ExportOptions copyWith({
    ExportScope? scope,
    int? width,
    ExportFormat? format,
    int? quality,
    String? folder,
    bool? preserveMotionPhoto,
    bool? keepMotionAudio,
  }) {
    return ExportOptions(
      scope: scope ?? this.scope,
      width: width ?? this.width,
      format: format ?? this.format,
      quality: quality ?? this.quality,
      folder: folder ?? this.folder,
      preserveMotionPhoto: preserveMotionPhoto ?? this.preserveMotionPhoto,
      keepMotionAudio: keepMotionAudio ?? this.keepMotionAudio,
    );
  }
}

class ExportProgress {
  const ExportProgress({
    this.done = 0,
    this.total = 1,
    this.message = '',
    this.currentFile = '',
  });

  final int done;
  final int total;
  final String message;
  final String currentFile;

  double get value => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);
}

class ExportResult {
  ExportResult({
    required this.files,
    required this.folder,
    this.errors = const [],
    this.gallerySaved = 0,
    this.notice,
    this.cancelled = false,
  });

  final List<String> files;
  final String folder;
  final List<String> errors;
  final int gallerySaved;
  final String? notice;
  final bool cancelled;

  bool get success => !cancelled && files.isNotEmpty && errors.isEmpty;
}
