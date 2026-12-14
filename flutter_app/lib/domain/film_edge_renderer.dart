import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'canvas_utils.dart';
import 'collage_renderer.dart';
import 'exif_metadata.dart';
import 'models.dart';

/// Visual layout family used for rebate markings and DX barcodes.
enum FilmBrandLayout { kodak, fuji, ilford, cinema }

/// Emulsion category used to group film stocks in the picker UI.
enum FilmStockCategory { slide, negative, bw }

/// Immutable physical/aesthetic specification for a film stock preset.
class FilmStockSpec {
  const FilmStockSpec({
    required this.id,
    required this.category,
    required this.displayName,
    required this.brandLine,
    required this.codeTag,
    required this.markingColor,
    required this.baseColor,
    required this.fogColor,
    required this.layout,
    required this.dxBits,
    required this.boxTopColor,
    required this.boxBottomColor,
    required this.boxAccentColor,
    required this.boxLabel,
    this.boxDarkInk = false,
    this.isMonochrome = false,
  });

  final FilmStockId id;
  final FilmStockCategory category;
  final String displayName;
  final String brandLine;
  final String codeTag;
  final Color markingColor;
  final Color baseColor;
  final Color fogColor;
  final FilmBrandLayout layout;
  final int dxBits;
  final Color boxTopColor;
  final Color boxBottomColor;
  final Color boxAccentColor;
  final String boxLabel;
  final bool boxDarkInk;
  final bool isMonochrome;
}

/// Catalog of supported film stock presets (4 Slide + 17 Negative + 4 B&W).
class FilmStockCatalog {
  const FilmStockCatalog._();

  static const List<FilmStockSpec> all = <FilmStockSpec>[
    // --- Slide / Reversal (正片) ---
    FilmStockSpec(
      id: FilmStockId.provia100f,
      category: FilmStockCategory.slide,
      displayName: 'Fujifilm Provia 100F',
      brandLine: 'FUJI RDP III 100F',
      codeTag: 'RDP III',
      markingColor: Color(0xFFE0E6E3),
      baseColor: Color(0xFF0A0B0C),
      fogColor: Color(0xFF6BA6C9),
      layout: FilmBrandLayout.fuji,
      dxBits: 0xA4B,
      boxTopColor: Color(0xFF0D2847),
      boxBottomColor: Color(0xFF151922),
      boxAccentColor: Color(0xFF2FA86E),
      boxLabel: '100F',
    ),
    FilmStockSpec(
      id: FilmStockId.velvia100,
      category: FilmStockCategory.slide,
      displayName: 'Fujifilm Velvia 100',
      brandLine: 'FUJI RVP 100',
      codeTag: 'RVP 100',
      markingColor: Color(0xFFE4E6DF),
      baseColor: Color(0xFF0A0B0B),
      fogColor: Color(0xFFD9687A),
      layout: FilmBrandLayout.fuji,
      dxBits: 0xB8C,
      boxTopColor: Color(0xFF1B4B6B),
      boxBottomColor: Color(0xFF1A7A4A),
      boxAccentColor: Color(0xFF42C77E),
      boxLabel: 'RVP',
    ),
    FilmStockSpec(
      id: FilmStockId.ektachrome100,
      category: FilmStockCategory.slide,
      displayName: 'Kodak Ektachrome 100',
      brandLine: 'KODAK E100',
      codeTag: 'E100',
      markingColor: Color(0xFFE4E8EF),
      baseColor: Color(0xFF0A0B0D),
      fogColor: Color(0xFF7CA4DE),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xC62,
      boxTopColor: Color(0xFF1D4F91),
      boxBottomColor: Color(0xFFF3B71B),
      boxAccentColor: Color(0xFFE5392A),
      boxLabel: 'E100',
    ),
    FilmStockSpec(
      id: FilmStockId.kodachrome64,
      category: FilmStockCategory.slide,
      displayName: 'Kodak Kodachrome 64',
      brandLine: 'KODAK KR 64',
      codeTag: '5032',
      markingColor: Color(0xFFE8DFCC),
      baseColor: Color(0xFF0C0B0A),
      fogColor: Color(0xFFD9874E),
      layout: FilmBrandLayout.kodak,
      dxBits: 0x954,
      boxTopColor: Color(0xFFF2B61E),
      boxBottomColor: Color(0xFFC82820),
      boxAccentColor: Color(0xFF191716),
      boxLabel: 'KR64',
      boxDarkInk: true,
    ),

    // --- Color Negative & Cinema (负片) ---
    FilmStockSpec(
      id: FilmStockId.cinestill800t,
      category: FilmStockCategory.negative,
      displayName: 'CineStill 800T',
      brandLine: 'CINESTILL 800T',
      codeTag: '5219',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0C0C0E),
      fogColor: Color(0xFFE6482E),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xD3A,
      boxTopColor: Color(0xFF1E242E),
      boxBottomColor: Color(0xFF12161D),
      boxAccentColor: Color(0xFFE2492F),
      boxLabel: '800T',
    ),
    FilmStockSpec(
      id: FilmStockId.fujiC200,
      category: FilmStockCategory.negative,
      displayName: 'Fujifilm C200',
      brandLine: 'FUJI 200',
      codeTag: 'CA 200',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0D0E0C),
      fogColor: Color(0xFFE38038),
      layout: FilmBrandLayout.fuji,
      dxBits: 0xA93,
      boxTopColor: Color(0xFF0E8A4E),
      boxBottomColor: Color(0xFFF6F5F0),
      boxAccentColor: Color(0xFFD92B2B),
      boxLabel: '200',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.pro400h,
      category: FilmStockCategory.negative,
      displayName: 'Fujifilm Pro 400H',
      brandLine: 'FUJI PRO 400H',
      codeTag: 'NPH',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0D0E0D),
      fogColor: Color(0xFFE07D3A),
      layout: FilmBrandLayout.fuji,
      dxBits: 0xC95,
      boxTopColor: Color(0xFF1C7A52),
      boxBottomColor: Color(0xFFE7ECE9),
      boxAccentColor: Color(0xFF7BB89C),
      boxLabel: '400H',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.fujiXtra400,
      category: FilmStockCategory.negative,
      displayName: 'Fujifilm X-Tra 400',
      brandLine: 'FUJI SUPERIA 400',
      codeTag: 'CH 400',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0D0E0C),
      fogColor: Color(0xFFE57835),
      layout: FilmBrandLayout.fuji,
      dxBits: 0xB2E,
      boxTopColor: Color(0xFF0B8A4B),
      boxBottomColor: Color(0xFFF7F7F5),
      boxAccentColor: Color(0xFF15693B),
      boxLabel: '400',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.ektar100,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Ektar 100',
      brandLine: 'KODAK EKTAR 100',
      codeTag: '5005',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFEA6626),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xE17,
      boxTopColor: Color(0xFFC82824),
      boxBottomColor: Color(0xFFF3B81E),
      boxAccentColor: Color(0xFF1B1817),
      boxLabel: '100',
    ),
    FilmStockSpec(
      id: FilmStockId.gold200,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Gold 200',
      brandLine: 'KODAK GB 200-7',
      codeTag: 'GB 200',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0F0D0B),
      fogColor: Color(0xFFEB7D28),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xA6D,
      boxTopColor: Color(0xFFF4C542),
      boxBottomColor: Color(0xFFE59A1B),
      boxAccentColor: Color(0xFFC63322),
      boxLabel: 'GOLD',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.portra160,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Portra 160',
      brandLine: 'KODAK PORTRA 160',
      codeTag: '5005',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFE67A34),
      layout: FilmBrandLayout.kodak,
      dxBits: 0x9C5,
      boxTopColor: Color(0xFF8E7AA8),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFC2B2D6),
      boxLabel: '160',
    ),
    FilmStockSpec(
      id: FilmStockId.portra400,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Portra 400',
      brandLine: 'KODAK PORTRA 400',
      codeTag: '5005',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFE8722B),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xB53,
      boxTopColor: Color(0xFFD6A85E),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFF9C699A),
      boxLabel: '400',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.portra800,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Portra 800',
      brandLine: 'KODAK PORTRA 800',
      codeTag: '5005',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFEA6E28),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xD69,
      boxTopColor: Color(0xFF7B578C),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFAE87BF),
      boxLabel: '800',
    ),
    FilmStockSpec(
      id: FilmStockId.portra800Push1,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Portra 800 (Push 1)',
      brandLine: 'KODAK PORTRA 800 +1',
      codeTag: 'PUSH 1',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFED6926),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xD6B,
      boxTopColor: Color(0xFF6B4A7C),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFC29CD4),
      boxLabel: '+1',
    ),
    FilmStockSpec(
      id: FilmStockId.portra800Push2,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Portra 800 (Push 2)',
      brandLine: 'KODAK PORTRA 800 +2',
      codeTag: 'PUSH 2',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0E0D0C),
      fogColor: Color(0xFFF06024),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xD6F,
      boxTopColor: Color(0xFF5A3D6A),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFD0AEE0),
      boxLabel: '+2',
    ),
    FilmStockSpec(
      id: FilmStockId.ultramax400,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Ultramax 400',
      brandLine: 'KODAK GC 400-8',
      codeTag: 'GC 400',
      markingColor: Color(0xFFEFA25B),
      baseColor: Color(0xFF0F0D0B),
      fogColor: Color(0xFFEC7A2B),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xC4A,
      boxTopColor: Color(0xFFF4BF28),
      boxBottomColor: Color(0xFF2A6EB5),
      boxAccentColor: Color(0xFFD63022),
      boxLabel: '400',
      boxDarkInk: true,
    ),
    FilmStockSpec(
      id: FilmStockId.verita200d,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Verita 200D',
      brandLine: 'KODAK VERITA 200D',
      codeTag: 'CINE',
      markingColor: Color(0xFF8FAEF0),
      baseColor: Color(0xFF0A0C0F),
      fogColor: Color(0xFFD9693A),
      layout: FilmBrandLayout.cinema,
      dxBits: 0xE2B,
      boxTopColor: Color(0xFF1F242E),
      boxBottomColor: Color(0xFF141820),
      boxAccentColor: Color(0xFFD4973B),
      boxLabel: 'CINE',
    ),
    FilmStockSpec(
      id: FilmStockId.vision3_200t,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Vision3 200T',
      brandLine: 'KODAK 5213 200T',
      codeTag: 'ECN-2',
      markingColor: Color(0xFF8FAEF0),
      baseColor: Color(0xFF0A0C0F),
      fogColor: Color(0xFFD95A38),
      layout: FilmBrandLayout.cinema,
      dxBits: 0xF0A,
      boxTopColor: Color(0xFF1F242E),
      boxBottomColor: Color(0xFF141820),
      boxAccentColor: Color(0xFFD4973B),
      boxLabel: 'CINE',
    ),
    FilmStockSpec(
      id: FilmStockId.vision3_250d,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Vision3 250D',
      brandLine: 'KODAK 5207 250D',
      codeTag: 'ECN-2',
      markingColor: Color(0xFF8FAEF0),
      baseColor: Color(0xFF0A0C0F),
      fogColor: Color(0xFFD96438),
      layout: FilmBrandLayout.cinema,
      dxBits: 0xF1C,
      boxTopColor: Color(0xFF1F242E),
      boxBottomColor: Color(0xFF141820),
      boxAccentColor: Color(0xFFD4973B),
      boxLabel: 'CINE',
    ),
    FilmStockSpec(
      id: FilmStockId.vision3_500t,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Vision3 500T',
      brandLine: 'KODAK 5219 500T',
      codeTag: 'ECN-2',
      markingColor: Color(0xFF8FAEF0),
      baseColor: Color(0xFF0A0C0F),
      fogColor: Color(0xFFE05232),
      layout: FilmBrandLayout.cinema,
      dxBits: 0xF3E,
      boxTopColor: Color(0xFF1F242E),
      boxBottomColor: Color(0xFF141820),
      boxAccentColor: Color(0xFFD4973B),
      boxLabel: 'CINE',
    ),
    FilmStockSpec(
      id: FilmStockId.vision3_50d,
      category: FilmStockCategory.negative,
      displayName: 'Kodak Vision3 50D',
      brandLine: 'KODAK 5203 50D',
      codeTag: 'ECN-2',
      markingColor: Color(0xFF8FAEF0),
      baseColor: Color(0xFF0A0C0F),
      fogColor: Color(0xFFD46A3C),
      layout: FilmBrandLayout.cinema,
      dxBits: 0xE8D,
      boxTopColor: Color(0xFF1F242E),
      boxBottomColor: Color(0xFF141820),
      boxAccentColor: Color(0xFFD4973B),
      boxLabel: 'CINE',
    ),

    // --- Black & White (黑白) ---
    FilmStockSpec(
      id: FilmStockId.acros100,
      category: FilmStockCategory.bw,
      displayName: 'Fujifilm Neopan 100 Acros II',
      brandLine: 'FUJI ACROS 100 II',
      codeTag: 'ACROS',
      markingColor: Color(0xFFDCDAD4),
      baseColor: Color(0xFF0B0B0C),
      fogColor: Color(0xFFBEB9AF),
      layout: FilmBrandLayout.fuji,
      dxBits: 0x9B2,
      boxTopColor: Color(0xFF202226),
      boxBottomColor: Color(0xFFD8D7D2),
      boxAccentColor: Color(0xFF168A52),
      boxLabel: '100',
      isMonochrome: true,
    ),
    FilmStockSpec(
      id: FilmStockId.hp5Plus,
      category: FilmStockCategory.bw,
      displayName: 'Ilford HP5 Plus 400',
      brandLine: 'ILFORD HP5 PLUS',
      codeTag: '400',
      markingColor: Color(0xFFDCDAD4),
      baseColor: Color(0xFF0A0A0B),
      fogColor: Color(0xFFB8B5AE),
      layout: FilmBrandLayout.ilford,
      dxBits: 0xE49,
      boxTopColor: Color(0xFF1C1C1E),
      boxBottomColor: Color(0xFFECEBE7),
      boxAccentColor: Color(0xFF7D7B76),
      boxLabel: 'HP5',
      isMonochrome: true,
    ),
    FilmStockSpec(
      id: FilmStockId.tmax100,
      category: FilmStockCategory.bw,
      displayName: 'Kodak T-Max 100',
      brandLine: 'KODAK 100TMX',
      codeTag: '5052',
      markingColor: Color(0xFFDCDAD4),
      baseColor: Color(0xFF0B0B0B),
      fogColor: Color(0xFFC4C0B8),
      layout: FilmBrandLayout.kodak,
      dxBits: 0x8E7,
      boxTopColor: Color(0xFF2B2B2E),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFB8B6B0),
      boxLabel: 'TMX',
      isMonochrome: true,
    ),
    FilmStockSpec(
      id: FilmStockId.trix400,
      category: FilmStockCategory.bw,
      displayName: 'Kodak Tri-X 400',
      brandLine: 'KODAK 400TX',
      codeTag: '5063',
      markingColor: Color(0xFFDCDAD4),
      baseColor: Color(0xFF0B0B0B),
      fogColor: Color(0xFFC2BEB5),
      layout: FilmBrandLayout.kodak,
      dxBits: 0xA7E,
      boxTopColor: Color(0xFF18181A),
      boxBottomColor: Color(0xFFF2B61E),
      boxAccentColor: Color(0xFFD93829),
      boxLabel: '400TX',
      isMonochrome: true,
    ),
  ];

  static List<FilmStockSpec> byCategory(FilmStockCategory category) =>
      all.where((FilmStockSpec s) => s.category == category).toList(growable: false);

  static FilmStockSpec of(FilmStockId id) {
    for (final FilmStockSpec spec in all) {
      if (spec.id == id) return spec;
    }
    return all.first;
  }
}

/// Deterministic 32-bit SplitMix/Mulberry-style PRNG for repeatable film craft.
class _FilmRng {
  _FilmRng(int seed) : _state = (seed ^ 0x9E3779B9) & 0xFFFFFFFF;

  int _state;

  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = _state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// Returns a deterministic value in `[0.0, 1.0)`.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Returns a deterministic value in `[min, max)`.
  double range(double min, double max) => min + (max - min) * nextDouble();

  static int _imul(int a, int b) {
    final int ah = (a >>> 16) & 0xFFFF;
    final int al = a & 0xFFFF;
    final int bh = (b >>> 16) & 0xFFFF;
    final int bl = b & 0xFFFF;
    return ((al * bl) + (((ah * bl + al * bh) & 0xFFFF) << 16)) & 0xFFFFFFFF;
  }
}

/// Computed millimeter-accurate geometry for a film edge frame.
class FilmEdgePlan {
  const FilmEdgePlan({
    required this.canvasWidth,
    required this.canvasHeight,
    required this.photoRect,
    required this.pxPerMm,
    required this.rebateMm,
    required this.interFrameGapMm,
    required this.gateCornerRadius,
    required this.isVerticalStrip,
    required this.forcedCropAspect,
    required this.showSprockets,
  });

  final double canvasWidth;
  final double canvasHeight;
  final Rect photoRect;
  final double pxPerMm;
  final double rebateMm;
  final double interFrameGapMm;
  final double gateCornerRadius;
  final bool isVerticalStrip;
  final double? forcedCropAspect;
  final bool showSprockets;

  Size get size => Size(canvasWidth, canvasHeight);
  double get aspect => canvasWidth / math.max(1.0, canvasHeight);

  static FilmEdgePlan compute({
    required double outputWidth,
    required double photoAspect,
    required FilmEdgeSettings settings,
  }) {
    final double safePhotoAspect = photoAspect.clamp(0.35, 3.2).toDouble();
    final FilmFormat format = settings.format;
    final bool isStrip = settings.viewMode == FilmViewMode.strip;
    final double? forcedAspect = format.forcedCropAspect;
    final double effectiveAspect = forcedAspect ?? safePhotoAspect;

    // Auto-orient 135 & 120 portrait photos vertically so sprockets/markings
    // sit along the left & right edges. Half-frame & XPan always run on a
    // horizontal 35mm strip (matching physical camera film transport).
    final bool isVerticalStrip =
        forcedAspect == null && safePhotoAspect < 0.98;

    final double imageWidthMm;
    final double imageHeightMm;
    final double rebateMm;
    final double interFrameGapMm;
    final bool showSprockets = format.is135 && isStrip;

    if (format.is135) {
      rebateMm = isStrip ? 5.5 : 1.35;
      interFrameGapMm = isStrip ? 1.35 : 1.1;
      if (format == FilmFormat.f135Half) {
        imageWidthMm = 18.0;
        imageHeightMm = 24.0;
      } else if (format == FilmFormat.f135Xpan) {
        imageWidthMm = 65.0;
        imageHeightMm = 24.0;
      } else if (isVerticalStrip) {
        imageWidthMm = 24.0;
        imageHeightMm = 24.0 / effectiveAspect;
      } else {
        imageHeightMm = 24.0;
        imageWidthMm = 24.0 * effectiveAspect;
      }
    } else {
      // 120 medium format (ISO 732: 61mm strip, 56mm image gate, no sprockets).
      rebateMm = isStrip ? 2.8 : 1.4;
      interFrameGapMm = isStrip ? 1.8 : 1.4;
      if (isVerticalStrip) {
        imageWidthMm = 56.0;
        imageHeightMm = 56.0 / effectiveAspect;
      } else {
        imageHeightMm = 56.0;
        imageWidthMm = 56.0 * effectiveAspect;
      }
    }

    final double padLeftMm = isVerticalStrip ? rebateMm : interFrameGapMm;
    final double padRightMm = isVerticalStrip ? rebateMm : interFrameGapMm;
    final double padTopMm = isVerticalStrip ? interFrameGapMm : rebateMm;
    final double padBottomMm = isVerticalStrip ? interFrameGapMm : rebateMm;

    final double totalWidthMm = imageWidthMm + padLeftMm + padRightMm;
    final double totalHeightMm = imageHeightMm + padTopMm + padBottomMm;

    final double pxPerMm = outputWidth / totalWidthMm;
    final double canvasW = outputWidth;
    final double canvasH = (totalHeightMm * pxPerMm).roundToDouble();

    final Rect photoRect = Rect.fromLTWH(
      padLeftMm * pxPerMm,
      padTopMm * pxPerMm,
      imageWidthMm * pxPerMm,
      imageHeightMm * pxPerMm,
    );

    final _FilmRng cameraRng = _FilmRng(settings.cameraSeed);
    final double baseGateRadiusMm = format.is135 ? 0.36 : 0.55;
    final double gateRadiusMm = baseGateRadiusMm * cameraRng.range(0.45, 1.95);

    return FilmEdgePlan(
      canvasWidth: canvasW,
      canvasHeight: canvasH,
      photoRect: photoRect,
      pxPerMm: pxPerMm,
      rebateMm: rebateMm,
      interFrameGapMm: interFrameGapMm,
      gateCornerRadius: gateRadiusMm * pxPerMm,
      isVerticalStrip: isVerticalStrip,
      forcedCropAspect: forcedAspect,
      showSprockets: showSprockets,
    );
  }
}

/// Resolves the effective frame number (`1..36` for 135, `1..16` for 120) from
/// manual override or batch index + roll advance count (`frameSeed - 1`).
int resolveEffectiveFilmFrameNumber({
  required FilmEdgeSettings settings,
  required int frameIndex,
}) {
  final int maxFrame = settings.format.maxFrameNumber;
  if (settings.frameNumber > 0) {
    return ((settings.frameNumber - 1) % maxFrame) + 1;
  }
  final int advanceOffset = math.max(0, settings.frameSeed - 1);
  return ((frameIndex + advanceOffset) % maxFrame) + 1;
}

/// Resolves EXIF shooting data imprinted in the left inter-frame gap
/// (e.g. `1/500 F2.8 50mm`), omitting missing fields.
String resolveShootingDataText({
  required PhotoExif exif,
  bool use35mmFocal = true,
}) {
  final List<String> parts = <String>[];
  if (exif.exposureTimeSeconds != null && exif.exposureTimeSeconds! > 0) {
    parts.add(_formatDataShutter(exif.exposureTimeSeconds!));
  }
  if (exif.fNumber != null && exif.fNumber! > 0) {
    parts.add('F${_formatDataAperture(exif.fNumber!)}');
  }
  final int? focal = use35mmFocal
      ? (exif.focalLength35mm ?? exif.focalLength?.round())
      : (exif.focalLength?.round() ?? exif.focalLength35mm);
  if (focal != null && focal > 0) {
    parts.add('${focal}mm');
  }
  return parts.join(' ');
}

/// Resolves the date string imprinted by the date back for [settings] and [exif].
String resolveDateBackText({
  required DateBackSettings settings,
  required PhotoExif exif,
  DateTime? fallbackDate,
}) {
  final String custom = settings.customText.trim();
  if (custom.isNotEmpty) return custom.toUpperCase();

  final ({int year, int month, int day}) date = _extractDateParts(
    exif,
    fallbackDate: fallbackDate,
  );
  final String yy = (date.year % 100).toString().padLeft(2, '0');
  final String mm = date.month.toString().padLeft(2, '0');
  final String dd = date.day.toString().padLeft(2, '0');
  return switch (settings.dateOrder) {
    DateBackOrder.ymd => "'$yy $mm $dd",
    DateBackOrder.mdy => "$mm $dd '$yy",
  };
}

({int year, int month, int day}) _extractDateParts(
  PhotoExif exif, {
  DateTime? fallbackDate,
}) {
  final String source = exif.hasCustomDate
      ? exif.customDate!.trim()
      : exif.dateTimeOriginal.trim();
  // Match YYYY-MM-DD / YYYY:MM:DD / YYYY.MM.DD first.
  final RegExpMatch? ymdMatch = RegExp(
    r'(\d{4})[:.\-/](\d{1,2})[:.\-/](\d{1,2})',
  ).firstMatch(source);
  if (ymdMatch != null) {
    final int y = int.tryParse(ymdMatch.group(1)!) ?? 2026;
    final int m = (int.tryParse(ymdMatch.group(2)!) ?? 1).clamp(1, 12);
    final int d = (int.tryParse(ymdMatch.group(3)!) ?? 1).clamp(1, 31);
    return (year: y, month: m, day: d);
  }
  // Match MM/DD/YYYY or DD/MM/YYYY with trailing 4-digit year.
  final RegExpMatch? mdyMatch = RegExp(
    r'(\d{1,2})[:.\-/](\d{1,2})[:.\-/](\d{4})',
  ).firstMatch(source);
  if (mdyMatch != null) {
    final int a = (int.tryParse(mdyMatch.group(1)!) ?? 1).clamp(1, 31);
    final int b = (int.tryParse(mdyMatch.group(2)!) ?? 1).clamp(1, 31);
    final int y = int.tryParse(mdyMatch.group(3)!) ?? 2026;
    final int m = a <= 12 ? a : b.clamp(1, 12);
    final int d = a <= 12 ? b.clamp(1, 31) : a.clamp(1, 31);
    return (year: y, month: m, day: d);
  }
  // Match 2-digit YY-MM-DD fallback.
  final RegExpMatch? shortMatch = RegExp(
    r'(\d{2})[:.\-/](\d{1,2})[:.\-/](\d{1,2})',
  ).firstMatch(source);
  if (shortMatch != null) {
    final int y = 2000 + (int.tryParse(shortMatch.group(1)!) ?? 26);
    final int m = (int.tryParse(shortMatch.group(2)!) ?? 1).clamp(1, 12);
    final int d = (int.tryParse(shortMatch.group(3)!) ?? 1).clamp(1, 31);
    return (year: y, month: m, day: d);
  }
  final DateTime now = fallbackDate ?? DateTime.now();
  return (year: now.year, month: now.month, day: now.day);
}

String _formatDataShutter(double seconds) {
  if (seconds >= 1.0) {
    final double rounded = (seconds * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? '${rounded.round()}S'
        : '${rounded.toStringAsFixed(1)}S';
  }
  final int denom = (1.0 / seconds).round();
  return denom <= 1 ? '1S' : '1/$denom';
}

String _formatDataAperture(double value) {
  final double rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.round().toString()
      : rounded.toStringAsFixed(1);
}

/// Renders a complete film edge + optional date back frame onto [canvas].
void paintFilmEdge({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required FilmEdgeSettings film,
  required DateBackSettings dateBack,
  required PhotoExif exif,
  required ui.Image? photo,
  int frameIndex = 0,
  bool use35mmFocal = true,
  bool showCropGuides = false,
  String? fontFamily,
  List<String>? fontFamilyFallback,
  DateTime? fallbackDate,
}) {
  final FilmStockSpec spec = FilmStockCatalog.of(film.stock);
  final int effectiveFrame = resolveEffectiveFilmFrameNumber(
    settings: film,
    frameIndex: frameIndex,
  );
  final int frameBaseSeed =
      film.cameraSeed ^
      (film.frameSeed * 0x9E3779B1) ^
      (effectiveFrame * 0x85EBCA6B);
  final _FilmRng frameRng = _FilmRng(frameBaseSeed);
  final _FilmRng fogRng = _FilmRng(frameBaseSeed ^ 0x243F6A88);
  final _FilmRng leakRng = _FilmRng(frameBaseSeed ^ 0x85A308D3);

  final Rect bounds = Offset.zero & plan.size;
  canvas.save();
  canvas.clipRect(bounds);

  // 1. Film base acetate fill + subtle sheen gradient
  canvas.drawRect(bounds, Paint()..color = spec.baseColor);
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(plan.canvasWidth, plan.canvasHeight),
        const <Color>[Color(0x0DFFFFFF), Color(0x00000000), Color(0x14000000)],
        const <double>[0.0, 0.5, 1.0],
      ),
  );

  // 2. Sprocket perforations (135 strip mode) — full pitch phase variation
  final double sprocketPhaseMm = frameRng.range(0.0, 4.75);
  if (plan.showSprockets) {
    _paintSprockets(
      canvas: canvas,
      plan: plan,
      sprocketBg: film.sprocketBg,
      phaseMm: sprocketPhaseMm,
    );
  }

  // 3. Film rebate markings & DX barcodes (strip mode)
  if (film.viewMode == FilmViewMode.strip) {
    final _FilmRng cameraRebateRng = _FilmRng(film.cameraSeed ^ 0x2C1B3C6D);
    _paintRebateMarkings(
      canvas: canvas,
      plan: plan,
      spec: spec,
      film: film,
      effectiveFrame: effectiveFrame,
      brandOffsetFrac: cameraRebateRng.range(-0.04, 0.08),
      dxSeedBits: frameRng.nextUint32(),
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  // 4. Exposed image gate
  final RRect gateRRect = RRect.fromRectAndRadius(
    plan.photoRect,
    Radius.circular(plan.gateCornerRadius),
  );
  canvas.save();
  canvas.clipRRect(gateRRect);
  if (photo != null) {
    final Size photoSize = Size(
      photo.width.toDouble(),
      photo.height.toDouble(),
    );
    final double srcAspect = photoSize.width / math.max(1.0, photoSize.height);
    final double dstAspect =
        plan.photoRect.width / math.max(1.0, plan.photoRect.height);
    final bool needsCoverCrop =
        plan.forcedCropAspect != null || (srcAspect - dstAspect).abs() > 0.01;
    final Rect src = needsCoverCrop
        ? computeCoverSourceRect(
            photoSize,
            plan.photoRect.size,
            align: film.cropAlign,
          )
        : Offset.zero & photoSize;
    canvas.drawImageRect(
      photo,
      src,
      plan.photoRect,
      Paint()..filterQuality = FilterQuality.high,
    );
  } else {
    canvas.drawRect(plan.photoRect, Paint()..color = const Color(0xFF1D1E21));
  }

  // 5a. Edge fog & spool light leak inside the exposed gate (independent PRNGs)
  if (film.edgeFog > 0.001) {
    _paintEdgeFog(
      canvas: canvas,
      rect: plan.photoRect,
      spec: spec,
      amount: film.edgeFog,
      rng: fogRng,
    );
  }
  ({bool onLeft, double anchorY})? leakAnchor;
  if (film.lightLeak > 0.001) {
    leakAnchor = _paintLightLeak(
      canvas: canvas,
      rect: plan.photoRect,
      spec: spec,
      amount: film.lightLeak,
      rng: leakRng,
    );
  }

  // Subtle physical film gate edge feather
  canvas.drawRRect(
    gateRRect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, 0.22 * plan.pxPerMm)
      ..color = const Color(0x66000000),
  );
  if (showCropGuides && plan.forcedCropAspect != null) {
    _paintRuleOfThirdsGuides(canvas, plan.photoRect);
  }
  canvas.restore();

  // 5b. Subtle bleed of light leak onto the adjacent rebate (aligned with photo leak)
  if (leakAnchor != null && film.lightLeak > 0.25) {
    _paintRebateLightBleed(
      canvas: canvas,
      bounds: bounds,
      spec: spec,
      amount: film.lightLeak * 0.35,
      onLeft: leakAnchor.onLeft,
      anchorY: leakAnchor.anchorY,
    );
  }

  // 6. Quartz / LED Date Back & Shooting Data imprints
  if (dateBack.enabled) {
    final String dateText = resolveDateBackText(
      settings: dateBack,
      exif: exif,
      fallbackDate: fallbackDate,
    );
    if (dateText.isNotEmpty) {
      _paintDateBack(
        canvas: canvas,
        plan: plan,
        settings: dateBack,
        text: dateText,
        // Inter-frame date sits on the LEFT by default; when shooting data is
        // enabled (occupying the left gap), inter-frame date shifts to RIGHT.
        preferLeftInterFrame: !dateBack.showShootingData,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      );
    }
    if (dateBack.showShootingData) {
      final String dataText = resolveShootingDataText(
        exif: exif,
        use35mmFocal: use35mmFocal,
      );
      if (dataText.isNotEmpty) {
        _paintShootingDataInterFrame(
          canvas: canvas,
          plan: plan,
          settings: dateBack,
          text: dataText,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        );
      }
    }
  }

  canvas.restore();
}

void _paintSprockets({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required FilmSprocketBg sprocketBg,
  required double phaseMm,
}) {
  final double px = plan.pxPerMm;
  const double pitchMm = 4.75;
  const double holeAlongMm = 1.98;
  const double holeAcrossMm = 2.80;
  const double holeRadiusMm = 0.50;
  // ISO 1007: center sits 3.45mm from outer film edge (2.05mm from gate),
  // leaving a crisp 2.05mm outer track for bold brand text & full-height DX bars.
  const double centerFromOuterMm = 3.45;

  final Color fillColor = sprocketBg == FilmSprocketBg.white
      ? const Color(0xFFFDFCFA)
      : const Color(0xFF040405);
  final Color rimColor = sprocketBg == FilmSprocketBg.white
      ? const Color(0x28000000)
      : const Color(0x22FFFFFF);

  final Paint fillPaint = Paint()..color = fillColor;
  final Paint rimPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(0.6, 0.09 * px)
    ..color = rimColor;

  final double stripLengthMm =
      (plan.isVerticalStrip ? plan.canvasHeight : plan.canvasWidth) / px;
  final double startMm = -pitchMm + phaseMm;

  for (double pos = startMm; pos < stripLengthMm + pitchMm; pos += pitchMm) {
    if (plan.isVerticalStrip) {
      final double y = pos * px;
      final double leftX = (centerFromOuterMm - holeAcrossMm * 0.5) * px;
      final double rightX =
          plan.canvasWidth - (centerFromOuterMm + holeAcrossMm * 0.5) * px;
      final RRect leftHole = RRect.fromRectAndRadius(
        Rect.fromLTWH(leftX, y, holeAcrossMm * px, holeAlongMm * px),
        Radius.circular(holeRadiusMm * px),
      );
      final RRect rightHole = RRect.fromRectAndRadius(
        Rect.fromLTWH(rightX, y, holeAcrossMm * px, holeAlongMm * px),
        Radius.circular(holeRadiusMm * px),
      );
      canvas.drawRRect(leftHole, fillPaint);
      canvas.drawRRect(leftHole, rimPaint);
      canvas.drawRRect(rightHole, fillPaint);
      canvas.drawRRect(rightHole, rimPaint);
    } else {
      final double x = pos * px;
      final double topY = (centerFromOuterMm - holeAcrossMm * 0.5) * px;
      final double bottomY =
          plan.canvasHeight - (centerFromOuterMm + holeAcrossMm * 0.5) * px;
      final RRect topHole = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, topY, holeAlongMm * px, holeAcrossMm * px),
        Radius.circular(holeRadiusMm * px),
      );
      final RRect bottomHole = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, bottomY, holeAlongMm * px, holeAcrossMm * px),
        Radius.circular(holeRadiusMm * px),
      );
      canvas.drawRRect(topHole, fillPaint);
      canvas.drawRRect(topHole, rimPaint);
      canvas.drawRRect(bottomHole, fillPaint);
      canvas.drawRRect(bottomHole, rimPaint);
    }
  }
}

void _paintRebateMarkings({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required FilmStockSpec spec,
  required FilmEdgeSettings film,
  required int effectiveFrame,
  double brandOffsetFrac = 0.0,
  int dxSeedBits = 0,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final String custom = film.customEdgeText.trim().toUpperCase();
  final String brandText = custom.isNotEmpty ? custom : spec.brandLine;
  final String secondaryText = custom.isNotEmpty && film.format.is135
      ? custom
      : spec.codeTag;

  if (plan.isVerticalStrip) {
    // Rotate coordinate space so rebate painting logic runs along horizontal axis.
    canvas.save();
    canvas.translate(plan.canvasWidth, 0);
    canvas.rotate(math.pi / 2);
    _paintHorizontalRebateBands(
      canvas: canvas,
      stripWidthPx: plan.canvasHeight,
      stripHeightPx: plan.canvasWidth,
      pxPerMm: plan.pxPerMm,
      rebateMm: plan.rebateMm,
      is135: film.format.is135,
      spec: spec,
      brandText: brandText,
      secondaryText: secondaryText,
      effectiveFrame: effectiveFrame,
      brandOffsetFrac: brandOffsetFrac,
      dxSeedBits: dxSeedBits,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    canvas.restore();
  } else {
    _paintHorizontalRebateBands(
      canvas: canvas,
      stripWidthPx: plan.canvasWidth,
      stripHeightPx: plan.canvasHeight,
      pxPerMm: plan.pxPerMm,
      rebateMm: plan.rebateMm,
      is135: film.format.is135,
      spec: spec,
      brandText: brandText,
      secondaryText: secondaryText,
      effectiveFrame: effectiveFrame,
      brandOffsetFrac: brandOffsetFrac,
      dxSeedBits: dxSeedBits,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }
}

void _paintHorizontalRebateBands({
  required Canvas canvas,
  required double stripWidthPx,
  required double stripHeightPx,
  required double pxPerMm,
  required double rebateMm,
  required bool is135,
  required FilmStockSpec spec,
  required String brandText,
  required String secondaryText,
  required int effectiveFrame,
  double brandOffsetFrac = 0.0,
  int dxSeedBits = 0,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  // Position text inside the clean outer band above/below the sprocket holes
  // (for 135: 0..2.05mm from outer edge; for 120: centered in 2.8mm rebate).
  final double topBandCenterY = is135
      ? 1.05 * pxPerMm
      : (rebateMm * 0.50) * pxPerMm;
  final double bottomBandCenterY = is135
      ? stripHeightPx - 1.05 * pxPerMm
      : stripHeightPx - (rebateMm * 0.50) * pxPerMm;

  final double fontSize = (is135 ? 1.48 : 1.55) * pxPerMm;
  if (fontSize < 2.2) return;

  final Color ink = spec.markingColor.withValues(alpha: 0.94);
  final List<Shadow> glow = <Shadow>[
    Shadow(
      color: spec.markingColor.withValues(alpha: 0.30),
      blurRadius: (0.25 * pxPerMm).clamp(0.8, 10.0),
    ),
  ];

  // Authentic bold sans-serif for Kodak/Fuji rebate lettering (matches real
  // optical exposure markings on 35mm & 120 film strips).
  final String rebateFont = spec.layout == FilmBrandLayout.cinema
      ? 'GearLabMono'
      : 'GearLabSans';
  final TextStyle mainStyle = TextStyle(
    color: ink,
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    letterSpacing: fontSize * 0.05,
    height: 1.0,
    fontFamily: rebateFont,
    fontFamilyFallback: <String>[
      if (fontFamily != null && fontFamily.isNotEmpty) fontFamily,
      ...?fontFamilyFallback,
    ],
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    shadows: glow,
  );

  final TextStyle numStyle = mainStyle.copyWith(
    fontSize: fontSize * 1.04,
    fontWeight: FontWeight.w800,
    letterSpacing: fontSize * 0.03,
  );

  final TextStyle halfNumStyle = mainStyle.copyWith(
    fontSize: fontSize * 0.78,
    fontWeight: FontWeight.w700,
    letterSpacing: fontSize * 0.04,
  );

  double drawRebateText(
    String text,
    double x,
    double centerY,
    TextStyle style, {
    double maxWidth = double.infinity,
  }) {
    if (maxWidth <= 4.0) return 0;
    final TextPainter tp = layoutSingleLine(
      text,
      style,
      maxWidth: maxWidth,
      ellipsis: '…',
    );
    try {
      tp.paint(canvas, Offset(x, centerY - tp.height * 0.5));
      return tp.width;
    } finally {
      tp.dispose();
    }
  }

  double drawRightAlignedRebateText(
    String text,
    double rightEdgeX,
    double centerY,
    TextStyle style,
  ) {
    final TextPainter tp = layoutSingleLine(text, style);
    try {
      final double x = math.max(0.0, rightEdgeX - tp.width);
      tp.paint(canvas, Offset(x, centerY - tp.height * 0.5));
      return x;
    } finally {
      tp.dispose();
    }
  }

  void drawArrowLine(double x1, double x2, double y, double thickness) {
    if (x2 - x1 < thickness * 3.0) return;
    final Paint p = Paint()
      ..color = ink
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(x1, y), Offset(x2 - thickness * 1.4, y), p);
    final Path head = Path()
      ..moveTo(x2, y)
      ..lineTo(x2 - thickness * 2.4, y - thickness * 1.35)
      ..lineTo(x2 - thickness * 2.4, y + thickness * 1.35)
      ..close();
    canvas.drawPath(head, Paint()..color = ink);
  }

  final double padX = (is135 ? 2.0 : 3.2) * pxPerMm;
  final double stripMm = stripWidthPx / pxPerMm;
  final int maxFrame = is135 ? 36 : 16;
  final String frameStr = effectiveFrame.toString();
  final String prevHalfStr =
      '${effectiveFrame > 1 ? effectiveFrame - 1 : maxFrame}A';

  // Top rebate: measure right frame number first so brandText never collides.
  final double topNumX = drawRightAlignedRebateText(
    frameStr,
    stripWidthPx - padX,
    topBandCenterY,
    numStyle,
  );
  final double brandX = stripMm < 26.0
      ? padX
      : stripWidthPx * (0.11 + brandOffsetFrac).clamp(0.04, 0.22);
  final double maxBrandW = math.max(0.0, topNumX - brandX - 1.4 * pxPerMm);
  drawRebateText(
    brandText,
    brandX,
    topBandCenterY,
    mainStyle,
    maxWidth: maxBrandW,
  );

  // Bottom rebate: adaptive non-overlapping slots for Half-frame, 1:1, 35mm, XPan & 120.
  if (is135) {
    final double dxTopY = stripHeightPx - 1.98 * pxPerMm;
    final double dxHeight = 1.98 * pxPerMm;
    if (spec.layout == FilmBrandLayout.kodak ||
        spec.layout == FilmBrandLayout.fuji) {
      // Trailing sync bar + measured bottom frame number
      final double trailStart = stripWidthPx - 2.4 * pxPerMm;
      _paintFullDxTrack(
        canvas: canvas,
        startX: trailStart,
        endX: stripWidthPx,
        topY: dxTopY,
        height: dxHeight,
        pxPerMm: pxPerMm,
        bits: 0xFFF,
        color: ink,
      );
      final double btmNumX = drawRightAlignedRebateText(
        frameStr,
        trailStart - 1.2 * pxPerMm,
        bottomBandCenterY,
        numStyle,
      );

      if (stripMm < 31.0) {
        // Compact non-overlapping layout for Half-frame (20.7mm) & 1:1 (26.7mm)
        final double halfX = padX;
        final double halfW = drawRebateText(
          prevHalfStr,
          halfX,
          bottomBandCenterY - 0.28 * pxPerMm,
          halfNumStyle,
          maxWidth: math.max(0.0, btmNumX - halfX - 1.5 * pxPerMm),
        );
        drawArrowLine(
          halfX,
          halfX + halfW + 0.4 * pxPerMm,
          bottomBandCenterY + 0.48 * pxPerMm,
          math.max(1.0, 0.20 * pxPerMm),
        );
        final double dxStart = halfX + halfW + 1.8 * pxPerMm;
        final double dxEnd = btmNumX - 1.4 * pxPerMm;
        if (dxEnd - dxStart > 2.2 * pxPerMm) {
          _paintFullDxTrack(
            canvas: canvas,
            startX: dxStart,
            endX: dxEnd,
            topY: dxTopY,
            height: dxHeight,
            pxPerMm: pxPerMm,
            bits: spec.dxBits ^ (dxSeedBits & 0xFFF),
            color: ink,
          );
        }
      } else {
        // Full Kodak/Fuji dual-track layout (>= 31mm wide)
        final double leftDxEnd = stripWidthPx * 0.28;
        _paintFullDxTrack(
          canvas: canvas,
          startX: 0.4 * pxPerMm,
          endX: leftDxEnd,
          topY: dxTopY,
          height: dxHeight,
          pxPerMm: pxPerMm,
          bits: spec.dxBits,
          color: ink,
        );

        final double midX = leftDxEnd + 1.6 * pxPerMm;
        final double halfW = drawRebateText(
          prevHalfStr,
          midX,
          bottomBandCenterY - 0.28 * pxPerMm,
          halfNumStyle,
          maxWidth: math.max(0.0, btmNumX - midX - 2.0 * pxPerMm),
        );
        drawArrowLine(
          midX - 0.2 * pxPerMm,
          midX + halfW + 0.4 * pxPerMm,
          bottomBandCenterY + 0.48 * pxPerMm,
          math.max(1.0, 0.22 * pxPerMm),
        );

        final double rightDxStart = midX + halfW + 1.8 * pxPerMm;
        final double rightDxEnd = btmNumX - 1.4 * pxPerMm;
        if (rightDxEnd - rightDxStart > 2.4 * pxPerMm) {
          _paintFullDxTrack(
            canvas: canvas,
            startX: rightDxStart,
            endX: rightDxEnd,
            topY: dxTopY,
            height: dxHeight,
            pxPerMm: pxPerMm,
            bits: spec.dxBits ^ 0x5A3 ^ (dxSeedBits & 0xFFF),
            color: ink,
          );
        }
      }
    } else if (spec.layout == FilmBrandLayout.cinema) {
      final double secW = drawRebateText(
        secondaryText,
        padX,
        bottomBandCenterY,
        mainStyle,
        maxWidth: stripWidthPx * 0.34,
      );
      final double rightEdgeX = stripMm >= 30.0
          ? drawRightAlignedRebateText(
              'KEYKODE ${spec.codeTag}',
              stripWidthPx - padX,
              bottomBandCenterY,
              halfNumStyle,
            )
          : drawRightAlignedRebateText(
              frameStr,
              stripWidthPx - padX,
              bottomBandCenterY,
              numStyle,
            );
      final double dxStart = padX + secW + 1.6 * pxPerMm;
      final double dxEnd = rightEdgeX - 1.6 * pxPerMm;
      if (dxEnd - dxStart > 2.4 * pxPerMm) {
        _paintFullDxTrack(
          canvas: canvas,
          startX: dxStart,
          endX: dxEnd,
          topY: dxTopY,
          height: dxHeight,
          pxPerMm: pxPerMm,
          bits: spec.dxBits ^ (dxSeedBits & 0xFFF),
          color: ink,
        );
      }
    } else {
      // Ilford B&W classic minimal bottom rebate
      final double btmNumX = drawRightAlignedRebateText(
        frameStr,
        stripWidthPx - padX,
        bottomBandCenterY,
        numStyle,
      );
      drawRebateText(
        secondaryText,
        padX,
        bottomBandCenterY,
        mainStyle,
        maxWidth: math.max(0.0, (btmNumX - padX) * 0.52),
      );
      if (stripMm >= 28.0) {
        drawRebateText(
          prevHalfStr,
          stripWidthPx * 0.48,
          bottomBandCenterY,
          halfNumStyle,
          maxWidth: math.max(0.0, btmNumX - stripWidthPx * 0.48 - 1.2 * pxPerMm),
        );
      }
    }

    // Extra mid-strip marker on wide XPan panoramic strips
    if (stripMm > 52.0) {
      drawRebateText(
        prevHalfStr,
        stripWidthPx * 0.52,
        topBandCenterY,
        numStyle,
      );
    }
  } else {
    // 120 bottom rebate: stock code + brand + measured right frame number
    final double btmNumX = drawRightAlignedRebateText(
      frameStr,
      stripWidthPx - padX,
      bottomBandCenterY,
      numStyle,
    );
    final double secW = drawRebateText(
      secondaryText,
      padX,
      bottomBandCenterY,
      mainStyle,
      maxWidth: math.max(0.0, (btmNumX - padX) * 0.30),
    );
    final double midX = math.max(stripWidthPx * 0.36, padX + secW + 2.4 * pxPerMm);
    drawRebateText(
      brandText,
      midX,
      bottomBandCenterY,
      mainStyle,
      maxWidth: math.max(0.0, btmNumX - midX - 2.0 * pxPerMm),
    );
  }
}

/// Paints authentic full-height Kodak/Fuji dual-track optical DX edge bars
/// (upper clock bars + lower data bars flush to the bottom film edge).
void _paintFullDxTrack({
  required Canvas canvas,
  required double startX,
  required double endX,
  required double topY,
  required double height,
  required double pxPerMm,
  required int bits,
  required Color color,
}) {
  if (endX <= startX) return;
  final double clockW = 0.52 * pxPerMm;
  final double gapW = 0.34 * pxPerMm;
  final double step = clockW + gapW;
  final double upperH = height * 0.46;
  final Paint p = Paint()..color = color;

  int i = 0;
  for (double x = startX; x + clockW <= endX; x += step) {
    final bool dataOn = ((bits >> (i % 12)) & 1) == 1;
    final bool wideData = ((bits >> ((i + 5) % 12)) & 1) == 1;
    // Upper clock tooth (every cell)
    canvas.drawRect(Rect.fromLTWH(x, topY, clockW, upperH), p);
    // Lower data bar (extends flush to bottom edge when active)
    if (dataOn) {
      final double w = wideData ? math.min(step, endX - x) : clockW;
      canvas.drawRect(Rect.fromLTWH(x, topY + upperH * 0.85, w, height - upperH * 0.85), p);
    }
    i++;
  }
}

void _paintEdgeFog({
  required Canvas canvas,
  required Rect rect,
  required FilmStockSpec spec,
  required double amount,
  required _FilmRng rng,
}) {
  final double clamped = amount.clamp(0.0, 2.0);
  final double alpha = (0.14 * clamped).clamp(0.0, 0.34);
  final Color fog = spec.fogColor;
  final double bandFrac = (0.08 + 0.06 * clamped).clamp(0.06, 0.22);

  // Top & bottom subtle fog
  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.linear(
        rect.topCenter,
        rect.bottomCenter,
        <Color>[
          fog.withValues(alpha: alpha * rng.range(0.7, 1.15)),
          fog.withValues(alpha: 0.0),
          fog.withValues(alpha: 0.0),
          fog.withValues(alpha: alpha * rng.range(0.6, 1.1)),
        ],
        <double>[0.0, bandFrac, 1.0 - bandFrac, 1.0],
      ),
  );

  // Left & right subtle fog
  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.linear(
        rect.centerLeft,
        rect.centerRight,
        <Color>[
          fog.withValues(alpha: alpha * rng.range(0.5, 0.95)),
          fog.withValues(alpha: 0.0),
          fog.withValues(alpha: 0.0),
          fog.withValues(alpha: alpha * rng.range(0.5, 0.95)),
        ],
        <double>[0.0, bandFrac * 0.85, 1.0 - bandFrac * 0.85, 1.0],
      ),
  );
}

({bool onLeft, double anchorY}) _paintLightLeak({
  required Canvas canvas,
  required Rect rect,
  required FilmStockSpec spec,
  required double amount,
  required _FilmRng rng,
}) {
  final double clamped = amount.clamp(0.0, 2.0);
  final bool onLeft = rng.nextDouble() < 0.5;
  final double anchorX = onLeft
      ? rect.left + rect.width * rng.range(0.0, 0.08)
      : rect.right - rect.width * rng.range(0.0, 0.08);
  final double anchorY = rect.top + rect.height * rng.range(0.18, 0.82);
  final double radius = math.max(rect.width, rect.height) *
      (0.32 + 0.22 * clamped) *
      rng.range(0.85, 1.15);

  final Color core = spec.isMonochrome
      ? const Color(0xFFF5F3EE)
      : const Color(0xFFFF8A33);
  final Color mid = spec.isMonochrome
      ? const Color(0xFFD2CEC6)
      : const Color(0xFFE83A1A);
  final double peakAlpha = (0.34 * clamped).clamp(0.0, 0.68);

  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.radial(
        Offset(anchorX, anchorY),
        radius,
        <Color>[
          core.withValues(alpha: peakAlpha),
          mid.withValues(alpha: peakAlpha * 0.55),
          mid.withValues(alpha: 0.0),
        ],
        const <double>[0.0, 0.42, 1.0],
      ),
  );

  // Secondary vertical spool streak
  final double streakX = onLeft
      ? rect.left + rect.width * rng.range(0.03, 0.16)
      : rect.right - rect.width * rng.range(0.03, 0.16);
  final double streakW = rect.width * rng.range(0.06, 0.14);
  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.linear(
        Offset(streakX - streakW, rect.top),
        Offset(streakX + streakW, rect.top),
        <Color>[
          mid.withValues(alpha: 0.0),
          core.withValues(alpha: peakAlpha * 0.45),
          mid.withValues(alpha: 0.0),
        ],
        const <double>[0.0, 0.5, 1.0],
      ),
  );
  return (onLeft: onLeft, anchorY: anchorY);
}

void _paintRebateLightBleed({
  required Canvas canvas,
  required Rect bounds,
  required FilmStockSpec spec,
  required double amount,
  required bool onLeft,
  required double anchorY,
}) {
  final Color tint = spec.isMonochrome
      ? const Color(0xFFE0DDD6)
      : const Color(0xFFE8481C);
  final Offset center = Offset(
    onLeft ? bounds.left : bounds.right,
    anchorY,
  );
  final double r = math.max(bounds.width, bounds.height) * 0.35;
  canvas.drawRect(
    bounds,
    Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.radial(
        center,
        r,
        <Color>[
          tint.withValues(alpha: (0.28 * amount).clamp(0.0, 0.35)),
          tint.withValues(alpha: 0.0),
        ],
        const <double>[0.0, 1.0],
      ),
  );
}

// ---------------------------------------------------------------------------
// Quartz / LED Date Back Pure-Vector Renderer
// ---------------------------------------------------------------------------

void _paintShootingDataInterFrame({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required DateBackSettings settings,
  required String text,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final double shortGate = math.min(
    plan.photoRect.width,
    plan.photoRect.height,
  );
  final double maxInterFrameH = math.max(
    3.8,
    math.min(plan.interFrameGapMm * 0.78 * plan.pxPerMm, shortGate * 0.055),
  );
  final double glyphH =
      (plan.interFrameGapMm * 0.62 * plan.pxPerMm * settings.scale).clamp(
        3.8,
        maxInterFrameH,
      );
  final double maxAvailW =
      (plan.isVerticalStrip ? plan.photoRect.width : plan.photoRect.height) *
      0.90;

  final double ev = settings.intensity.clamp(0.0, 6.0);
  final double glowFactor = (ev / 3.5).clamp(0.0, 1.8);
  final double coreAlpha = (0.68 + 0.08 * ev).clamp(0.50, 1.0);
  final Color coreColor = Color.lerp(
    const Color(0xFFFF6820),
    const Color(0xFFFFCA7A),
    (ev / 6.0).clamp(0.0, 1.0),
  )!.withValues(alpha: coreAlpha);
  final Color midBloom = const Color(0xFFFF3B10).withValues(
    alpha: (0.52 * glowFactor).clamp(0.0, 0.80),
  );
  final Color outerHalo = const Color(0xFFD91400).withValues(
    alpha: (0.36 * glowFactor).clamp(0.0, 0.58),
  );
  final double outerBlur = (glyphH * 0.35 * glowFactor).clamp(0.0, 36.0);
  final double innerBlur = (glyphH * 0.14 * glowFactor).clamp(0.0, 16.0);

  final TextPainter tp = layoutSingleLine(
    text,
    TextStyle(
      color: coreColor,
      fontSize: glyphH,
      fontWeight: FontWeight.w500,
      letterSpacing: glyphH * 0.06,
      height: 1.0,
      fontFamily: 'GearLabMono',
      fontFamilyFallback: <String>[
        if (fontFamily != null && fontFamily.isNotEmpty) fontFamily,
        ...?fontFamilyFallback,
      ],
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      shadows: ev > 0.15
          ? <Shadow>[
              Shadow(color: outerHalo, blurRadius: outerBlur),
              Shadow(color: midBloom, blurRadius: innerBlur),
            ]
          : null,
    ),
  );
  try {
    final double fitScale = tp.width > maxAvailW
        ? (maxAvailW / tp.width).clamp(0.25, 1.0)
        : 1.0;
    final DateBackSettings forcedInterFrame = settings.clone()
      ..position = DateBackPosition.interFrame;
    _placeAndDrawDateBack(
      canvas: canvas,
      plan: plan,
      settings: forcedInterFrame,
      width: tp.width * fitScale,
      height: tp.height * fitScale,
      preferLeftInterFrame: true,
      drawAtOrigin: (Offset origin) {
        canvas.save();
        canvas.translate(origin.dx, origin.dy);
        if (fitScale < 0.999) canvas.scale(fitScale, fitScale);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      },
    );
  } finally {
    tp.dispose();
  }
}

void _paintDateBack({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required DateBackSettings settings,
  required String text,
  required bool preferLeftInterFrame,
  String? fontFamily,
  List<String>? fontFamilyFallback,
}) {
  final double shortGate = math.min(
    plan.photoRect.width,
    plan.photoRect.height,
  );
  final bool isInterFrame = settings.position == DateBackPosition.interFrame;
  final bool hasNonAscii = text.codeUnits.any((int c) => c > 127);

  final double maxInterFrameH = math.max(
    3.8,
    math.min(plan.interFrameGapMm * 0.78 * plan.pxPerMm, shortGate * 0.055),
  );
  final double glyphH = isInterFrame
      ? (plan.interFrameGapMm *
                (hasNonAscii ? 0.62 : 0.56) *
                plan.pxPerMm *
                settings.scale)
            .clamp(3.8, maxInterFrameH)
      : (shortGate * (hasNonAscii ? 0.036 : 0.044) * settings.scale).clamp(
          5.0,
          shortGate * 0.10,
        );

  final double insetX = plan.photoRect.width * 0.048;
  final double maxAvailW = isInterFrame
      ? (plan.isVerticalStrip ? plan.photoRect.width : plan.photoRect.height) *
            0.90
      : math.max(16.0, plan.photoRect.width - insetX * 2.0);

  final double ev = settings.intensity.clamp(0.0, 6.0);
  final double glowFactor = (ev / 3.5).clamp(0.0, 1.8);
  final double coreAlpha = (0.68 + 0.08 * ev).clamp(0.50, 1.0);
  final Color coreColor = Color.lerp(
    const Color(0xFFFF6820),
    const Color(0xFFFFCA7A),
    (ev / 6.0).clamp(0.0, 1.0),
  )!.withValues(alpha: coreAlpha);
  final Color midBloom = const Color(0xFFFF3B10).withValues(
    alpha: (0.52 * glowFactor).clamp(0.0, 0.80),
  );
  final Color outerHalo = const Color(0xFFD91400).withValues(
    alpha: (0.36 * glowFactor).clamp(0.0, 0.58),
  );

  if (hasNonAscii) {
    final double outerBlur = (glyphH * 0.35 * glowFactor).clamp(0.0, 36.0);
    final double innerBlur = (glyphH * 0.14 * glowFactor).clamp(0.0, 16.0);
    final TextPainter tp = layoutSingleLine(
      text,
      TextStyle(
        color: coreColor,
        fontSize: glyphH,
        fontWeight: FontWeight.w500,
        letterSpacing: glyphH * 0.06,
        height: 1.0,
        fontFamily: 'GearLabMono',
        fontFamilyFallback: <String>[
          if (fontFamily != null && fontFamily.isNotEmpty) fontFamily,
          ...?fontFamilyFallback,
        ],
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        shadows: ev > 0.15
            ? <Shadow>[
                Shadow(color: outerHalo, blurRadius: outerBlur),
                Shadow(color: midBloom, blurRadius: innerBlur),
              ]
            : null,
      ),
    );
    try {
      final double fitScale = tp.width > maxAvailW
          ? (maxAvailW / tp.width).clamp(0.25, 1.0)
          : 1.0;
      _placeAndDrawDateBack(
        canvas: canvas,
        plan: plan,
        settings: settings,
        width: tp.width * fitScale,
        height: tp.height * fitScale,
        preferLeftInterFrame: preferLeftInterFrame,
        drawAtOrigin: (Offset origin) {
          canvas.save();
          canvas.translate(origin.dx, origin.dy);
          if (fitScale < 0.999) canvas.scale(fitScale, fitScale);
          tp.paint(canvas, Offset.zero);
          canvas.restore();
        },
      );
    } finally {
      tp.dispose();
    }
    return;
  }

  // Build ONE combined Path for all 7-segment polygons or 5x7 LED dots so
  // off-screen high-res exports perform at most 2 blur passes instead of 500+.
  final ({Path path, double width}) built = settings.style == DateBackStyle.lcd
      ? _buildSevenSegmentPath(text, glyphH)
      : _buildDotMatrixPath(text, glyphH);
  if (built.width <= 0) return;

  final double fitScale = built.width > maxAvailW
      ? (maxAvailW / built.width).clamp(0.25, 1.0)
      : 1.0;
  final double outerSigma = (glyphH * 0.24 * glowFactor).clamp(0.8, 42.0);
  final double midSigma = (glyphH * 0.10 * glowFactor).clamp(0.5, 18.0);

  _placeAndDrawDateBack(
    canvas: canvas,
    plan: plan,
    settings: settings,
    width: built.width * fitScale,
    height: glyphH * fitScale,
    preferLeftInterFrame: preferLeftInterFrame,
    drawAtOrigin: (Offset origin) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      if (fitScale < 0.999) canvas.scale(fitScale, fitScale);
      if (ev > 0.15) {
        // Subtle srcOver base halo keeps legibility on bright white highlights.
        canvas.drawPath(
          built.path,
          Paint()
            ..color = outerHalo.withValues(alpha: outerHalo.a * 0.55)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, midSigma),
        );
        canvas.drawPath(
          built.path,
          Paint()
            ..color = outerHalo
            ..blendMode = BlendMode.screen
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, outerSigma),
        );
        canvas.drawPath(
          built.path,
          Paint()
            ..color = midBloom
            ..blendMode = BlendMode.screen
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, midSigma),
        );
      }
      canvas.drawPath(built.path, Paint()..color = coreColor);
      canvas.restore();
    },
  );
}

void _placeAndDrawDateBack({
  required Canvas canvas,
  required FilmEdgePlan plan,
  required DateBackSettings settings,
  required double width,
  required double height,
  required bool preferLeftInterFrame,
  required void Function(Offset origin) drawAtOrigin,
}) {
  if (settings.position == DateBackPosition.interFrame) {
    canvas.save();
    if (plan.isVerticalStrip) {
      final double y = preferLeftInterFrame
          ? (plan.photoRect.top - height) * 0.5
          : plan.photoRect.bottom +
                (plan.canvasHeight - plan.photoRect.bottom - height) * 0.5;
      final double x = plan.photoRect.center.dx - width * 0.5;
      drawAtOrigin(Offset(x, y));
    } else {
      // Horizontal strip: data imprints on the left inter-frame gap (Nikon F6 /
      // SpektraLab style); date stamps on the right inter-frame gap.
      final double cx = preferLeftInterFrame
          ? plan.photoRect.left * 0.5
          : plan.photoRect.right +
                (plan.canvasWidth - plan.photoRect.right) * 0.5;
      final double cy = plan.photoRect.center.dy;
      canvas.translate(cx, cy);
      canvas.rotate(-math.pi / 2);
      drawAtOrigin(Offset(-width * 0.5, -height * 0.5));
    }
    canvas.restore();
    return;
  }

  final double insetX = plan.photoRect.width * 0.048;
  final double insetY = plan.photoRect.height * 0.052;
  final double x = switch (settings.corner) {
    DateBackCorner.topLeft || DateBackCorner.bottomLeft =>
      plan.photoRect.left + insetX,
    DateBackCorner.topRight || DateBackCorner.bottomRight =>
      plan.photoRect.right - insetX - width,
  };
  final double y = switch (settings.corner) {
    DateBackCorner.topLeft || DateBackCorner.topRight =>
      plan.photoRect.top + insetY,
    DateBackCorner.bottomLeft || DateBackCorner.bottomRight =>
      plan.photoRect.bottom - insetY - height,
  };
  drawAtOrigin(Offset(x, y));
}

// 7-segment bitmask: bit 0=A(top), 1=B(TR), 2=C(BR), 3=D(bottom), 4=E(BL), 5=F(TL), 6=G(mid)
const Map<String, int> _kSevenSegBits = <String, int>{
  '0': 0x3F,
  '1': 0x06,
  '2': 0x5B,
  '3': 0x4F,
  '4': 0x66,
  '5': 0x6D,
  '6': 0x7D,
  '7': 0x07,
  '8': 0x7F,
  '9': 0x6F,
  'A': 0x77,
  'B': 0x7C,
  'C': 0x39,
  'D': 0x5E,
  'E': 0x79,
  'F': 0x71,
  'G': 0x3D,
  'H': 0x76,
  'I': 0x06,
  'J': 0x1E,
  'L': 0x38,
  'N': 0x54,
  'O': 0x3F,
  'P': 0x73,
  'R': 0x50,
  'S': 0x6D,
  'T': 0x78,
  'U': 0x3E,
  'Y': 0x6E,
  '-': 0x40,
};

({Path path, double width}) _buildSevenSegmentPath(String text, double h) {
  final Path out = Path();
  final double charW = h * 0.56;
  final double gapW = h * 0.18;
  final double t = math.max(1.1, h * 0.125);
  final double pad = t * 0.35;
  const double slant = -0.11;

  double cursorX = 0;
  for (int i = 0; i < text.length; i++) {
    final String ch = text[i].toUpperCase();
    if (ch == ' ') {
      cursorX += charW * 0.55 + gapW;
      continue;
    }
    if (ch == "'") {
      out.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cursorX + charW * 0.08, 0, t * 0.95, h * 0.28),
          Radius.circular(t * 0.4),
        ),
      );
      cursorX += charW * 0.38 + gapW;
      continue;
    }
    if (ch == '.' || ch == ':') {
      final double dotR = t * 0.52;
      out.addOval(
        Rect.fromCircle(
          center: Offset(cursorX + charW * 0.16, h - dotR * 1.1),
          radius: dotR,
        ),
      );
      if (ch == ':') {
        out.addOval(
          Rect.fromCircle(
            center: Offset(cursorX + charW * 0.20, h * 0.34),
            radius: dotR,
          ),
        );
      }
      cursorX += charW * 0.38 + gapW;
      continue;
    }
    if (ch == '/') {
      out
        ..moveTo(cursorX + charW * 0.85, 0)
        ..lineTo(cursorX + charW * 0.85 + t * 0.9, 0)
        ..lineTo(cursorX + t * 0.9, h)
        ..lineTo(cursorX, h)
        ..close();
      cursorX += charW + gapW;
      continue;
    }

    final int? mask = _kSevenSegBits[ch];
    if (mask != null) {
      _addSevenSegGlyph(out, mask, cursorX, charW, h, t, pad, slant);
    } else {
      _addDotMatrixGlyph(out, ch, cursorX, 0, charW, h);
    }
    cursorX += charW + gapW;
  }

  final double totalW = cursorX > gapW ? cursorX - gapW : cursorX;
  return (path: out, width: totalW);
}

void _addSevenSegGlyph(
  Path out,
  int mask,
  double offsetX,
  double w,
  double h,
  double t,
  double pad,
  double slant,
) {
  final double midY = h * 0.5;
  final double halfT = t * 0.5;
  double sx(double x, double y) => offsetX + x + y * slant;

  void hSeg(double y) {
    out
      ..moveTo(sx(pad + halfT, y - halfT), y - halfT)
      ..lineTo(sx(w - pad - halfT, y - halfT), y - halfT)
      ..lineTo(sx(w - pad, y), y)
      ..lineTo(sx(w - pad - halfT, y + halfT), y + halfT)
      ..lineTo(sx(pad + halfT, y + halfT), y + halfT)
      ..lineTo(sx(pad, y), y)
      ..close();
  }

  void vSeg(double x, double y1, double y2) {
    out
      ..moveTo(sx(x, y1 + pad), y1 + pad)
      ..lineTo(sx(x + halfT, y1 + pad + halfT), y1 + pad + halfT)
      ..lineTo(sx(x + halfT, y2 - pad - halfT), y2 - pad - halfT)
      ..lineTo(sx(x, y2 - pad), y2 - pad)
      ..lineTo(sx(x - halfT, y2 - pad - halfT), y2 - pad - halfT)
      ..lineTo(sx(x - halfT, y1 + pad + halfT), y1 + pad + halfT)
      ..close();
  }

  if ((mask & 0x01) != 0) hSeg(halfT);
  if ((mask & 0x02) != 0) vSeg(w - halfT, halfT, midY);
  if ((mask & 0x04) != 0) vSeg(w - halfT, midY, h - halfT);
  if ((mask & 0x08) != 0) hSeg(h - halfT);
  if ((mask & 0x10) != 0) vSeg(halfT, midY, h - halfT);
  if ((mask & 0x20) != 0) vSeg(halfT, halfT, midY);
  if ((mask & 0x40) != 0) hSeg(midY);
}

// 5x7 LED dot-matrix bitmaps (7 rows of 5 bits, MSB = left column).
const Map<String, List<int>> _kDotMatrix5x7 = <String, List<int>>{
  '0': <int>[0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
  '1': <int>[0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
  '2': <int>[0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F],
  '3': <int>[0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
  '4': <int>[0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
  '5': <int>[0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
  '6': <int>[0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
  '7': <int>[0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
  '8': <int>[0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
  '9': <int>[0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
  'A': <int>[0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
  'B': <int>[0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
  'C': <int>[0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
  'D': <int>[0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
  'E': <int>[0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
  'F': <int>[0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
  'G': <int>[0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
  'H': <int>[0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
  'I': <int>[0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
  'J': <int>[0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
  'K': <int>[0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
  'L': <int>[0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
  'M': <int>[0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
  'N': <int>[0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
  'O': <int>[0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
  'P': <int>[0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
  'Q': <int>[0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
  'R': <int>[0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
  'S': <int>[0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
  'T': <int>[0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
  'U': <int>[0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
  'V': <int>[0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
  'W': <int>[0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
  'X': <int>[0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
  'Y': <int>[0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
  'Z': <int>[0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
  "'": <int>[0x04, 0x04, 0x08, 0x00, 0x00, 0x00, 0x00],
  '/': <int>[0x01, 0x01, 0x02, 0x04, 0x08, 0x10, 0x10],
  '.': <int>[0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
  ':': <int>[0x00, 0x0C, 0x0C, 0x00, 0x0C, 0x0C, 0x00],
  '-': <int>[0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
  '+': <int>[0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00],
};

({Path path, double width}) _buildDotMatrixPath(String text, double h) {
  final Path out = Path();
  final double charW = h * 0.62;
  final double gapW = h * 0.16;
  double cursorX = 0;

  for (int i = 0; i < text.length; i++) {
    final String ch = text[i].toUpperCase();
    if (ch == ' ') {
      cursorX += charW * 0.55 + gapW;
      continue;
    }
    final bool narrow = ch == "'" || ch == '.' || ch == ':';
    _addDotMatrixGlyph(out, ch, cursorX, 0, charW, h);
    cursorX += (narrow ? charW * 0.38 : charW) + gapW;
  }

  final double totalW = cursorX > gapW ? cursorX - gapW : cursorX;
  return (path: out, width: totalW);
}

void _addDotMatrixGlyph(
  Path out,
  String ch,
  double x,
  double y,
  double w,
  double h,
) {
  final List<int>? rows = _kDotMatrix5x7[ch];
  if (rows == null) return;
  final double stepX = w / 5.0;
  final double stepY = h / 7.0;
  final double dotR = math.min(stepX, stepY) * 0.39;
  for (int r = 0; r < 7; r++) {
    final int bits = rows[r];
    if (bits == 0) continue;
    final double cy = y + (r + 0.5) * stepY;
    for (int c = 0; c < 5; c++) {
      if ((bits & (1 << (4 - c))) != 0) {
        final double cx = x + (c + 0.5) * stepX;
        out.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: dotR));
      }
    }
  }
}

void _paintRuleOfThirdsGuides(Canvas canvas, Rect rect) {
  final Paint shadow = Paint()
    ..color = const Color(0x52000000)
    ..strokeWidth = 2.0;
  final Paint hairline = Paint()
    ..color = const Color(0xB8FFFFFF)
    ..strokeWidth = 1.0;
  for (int i = 1; i <= 2; i++) {
    final double x = rect.left + rect.width * (i / 3.0);
    final double y = rect.top + rect.height * (i / 3.0);
    canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), shadow);
    canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), hairline);
    canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), shadow);
    canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), hairline);
  }
}

/// Off-screen export entry point for film edge mode.
Future<ui.Image> renderFilmEdge({
  required FilmEdgePlan plan,
  required FilmEdgeSettings film,
  required DateBackSettings dateBack,
  required PhotoExif exif,
  required ui.Image photo,
  int frameIndex = 0,
  bool use35mmFocal = true,
  String? fontFamily,
  List<String>? fontFamilyFallback,
  DateTime? fallbackDate,
}) {
  return recordCanvasImage(
    plan.canvasWidth.round(),
    plan.canvasHeight.round(),
    (Canvas canvas) => paintFilmEdge(
      canvas: canvas,
      plan: plan,
      film: film,
      dateBack: dateBack,
      exif: exif,
      photo: photo,
      frameIndex: frameIndex,
      use35mmFocal: use35mmFocal,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fallbackDate: fallbackDate,
    ),
    cullRect: Offset.zero & plan.size,
  );
}

class FilmEdgePainter extends CustomPainter {
  FilmEdgePainter({
    required FilmEdgeSettings film,
    required DateBackSettings dateBack,
    required this.exif,
    required this.photo,
    this.frameIndex = 0,
    this.use35mmFocal = true,
    this.filmCropDragging = false,
    this.fontFamily,
    this.fontFamilyFallback,
  }) : film = film.clone(),
       dateBack = dateBack.clone(),
       _signature = _computeSignature(
         film: film,
         dateBack: dateBack,
         exif: exif,
         photo: photo,
         frameIndex: frameIndex,
         use35mmFocal: use35mmFocal,
         filmCropDragging: filmCropDragging,
         fontFamily: fontFamily,
         fontFamilyFallback: fontFamilyFallback,
       );

  final FilmEdgeSettings film;
  final DateBackSettings dateBack;
  final PhotoExif exif;
  final ui.Image? photo;
  final int frameIndex;
  final bool use35mmFocal;
  final bool filmCropDragging;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;
  final int _signature;

  static int _computeSignature({
    required FilmEdgeSettings film,
    required DateBackSettings dateBack,
    required PhotoExif exif,
    required ui.Image? photo,
    required int frameIndex,
    required bool use35mmFocal,
    required bool filmCropDragging,
    required String? fontFamily,
    required List<String>? fontFamilyFallback,
  }) {
    return Object.hashAll(<Object?>[
      film.stock,
      film.format,
      film.viewMode,
      film.sprocketBg,
      film.frameNumber,
      film.edgeFog,
      film.lightLeak,
      film.cameraSeed,
      film.frameSeed,
      film.customEdgeText,
      film.cropAlign.dx,
      film.cropAlign.dy,
      filmCropDragging,
      dateBack.enabled,
      dateBack.style,
      dateBack.dateOrder,
      dateBack.position,
      dateBack.corner,
      dateBack.showShootingData,
      dateBack.scale,
      dateBack.intensity,
      dateBack.customText,
      use35mmFocal,
      frameIndex,
      exif,
      identityHashCode(photo),
      fontFamily,
      fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback),
    ]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double photoAspect = photo == null
        ? 1.5
        : photo!.width / photo!.height;
    final FilmEdgePlan filmPlan = FilmEdgePlan.compute(
      outputWidth: size.width,
      photoAspect: photoAspect,
      settings: film,
    );
    paintFilmEdge(
      canvas: canvas,
      plan: filmPlan,
      film: film,
      dateBack: dateBack,
      exif: exif,
      photo: photo,
      frameIndex: frameIndex,
      use35mmFocal: use35mmFocal,
      showCropGuides: filmCropDragging,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
  }

  @override
  bool shouldRepaint(covariant FilmEdgePainter oldDelegate) =>
      _signature != oldDelegate._signature;
}
