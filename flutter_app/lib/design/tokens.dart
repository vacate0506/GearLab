import 'package:material_ui/material_ui.dart';

/// Semantic colour roles used by every GearLab surface and control.
///
/// Ratios against [surface] are enforced in `test/design_system_test.dart`:
/// light ink 17.0, ink2 8.1, ink3 5.2, accent 5.2, accentText 6.7,
/// onAccent/accent 5.6; dark ink 16.5, ink2 11.5, ink3 7.2, accent 6.6,
/// accentText 9.0, onAccent/accent 6.8.
@immutable
class GlPalette extends ThemeExtension<GlPalette> {
  const GlPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.raised,
    required this.sunken,
    required this.line,
    required this.lineSoft,
    required this.lineStrong,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.accent,
    required this.accentHover,
    required this.accentPressed,
    required this.accentSoft,
    required this.accentText,
    required this.onAccent,
    required this.onInverseAccent,
    required this.focus,
    required this.stage,
    required this.cameraStage,
    required this.danger,
    required this.dangerInk,
    required this.success,
    required this.warning,
    required this.scrim,
    required this.shadow,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color raised;
  final Color sunken;
  final Color line;
  final Color lineSoft;
  final Color lineStrong;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color accent;
  final Color accentHover;
  final Color accentPressed;
  final Color accentSoft;
  final Color accentText;
  final Color onAccent;
  final Color onInverseAccent;
  final Color focus;
  final Color stage;
  final Color cameraStage;
  final Color danger;
  final Color dangerInk;
  final Color success;
  final Color warning;
  final Color scrim;
  final Color shadow;

  bool get isLight => brightness == Brightness.light;

  static const GlPalette light = GlPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFECE9E2),
    surface: Color(0xFFF8F7F4),
    raised: Color(0xFFFFFFFF),
    sunken: Color(0xFFF0EDE7),
    line: Color(0xFFE4E0D8),
    lineSoft: Color(0xFFEDEAE3),
    lineStrong: Color(0xFF837E73),
    ink: Color(0xFF171513),
    ink2: Color(0xFF4E4A43),
    ink3: Color(0xFF6B665D),
    accent: Color(0xFFC93E0A),
    accentHover: Color(0xFFB53608),
    accentPressed: Color(0xFF9E2E06),
    accentSoft: Color(0xFFF9ECE6),
    accentText: Color(0xFFA83308),
    onAccent: Color(0xFFFFFFFF),
    onInverseAccent: Color(0xFFFF9470),
    focus: Color(0xFFB53608),
    stage: Color(0xFFE7E3DA),
    cameraStage: Color(0xFFF0EDE7),
    danger: Color(0xFFB3261E),
    dangerInk: Color(0xFFFFFFFF),
    success: Color(0xFF186449),
    warning: Color(0xFF9A6210),
    scrim: Color(0x990B0907),
    shadow: Color(0x1C120D08),
  );

  static const GlPalette dark = GlPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0D0D0F),
    surface: Color(0xFF141417),
    raised: Color(0xFF1C1C20),
    sunken: Color(0xFF0E0E11),
    line: Color(0xFF2E2E34),
    lineSoft: Color(0xFF242429),
    lineStrong: Color(0xFF76767D),
    ink: Color(0xFFF2F0EC),
    ink2: Color(0xFFC7C5C0),
    ink3: Color(0xFF999792),
    accent: Color(0xFFF06438),
    accentHover: Color(0xFFFF784E),
    accentPressed: Color(0xFFDC5228),
    accentSoft: Color(0xFF2E1D18),
    accentText: Color(0xFFFF9470),
    onAccent: Color(0xFF140A06),
    onInverseAccent: Color(0xFFA83308),
    focus: Color(0xFFFFAA8C),
    stage: Color(0xFF08080A),
    cameraStage: Color(0xFF26262C),
    danger: Color(0xFFE9A29A),
    dangerInk: Color(0xFF1A0A04),
    success: Color(0xFF7BC8A4),
    warning: Color(0xFFE7BE78),
    scrim: Color(0xB3000000),
    shadow: Color(0x66000000),
  );

  @override
  GlPalette copyWith({
    Brightness? brightness,
    Color? canvas,
    Color? surface,
    Color? raised,
    Color? sunken,
    Color? line,
    Color? lineSoft,
    Color? lineStrong,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? accent,
    Color? accentHover,
    Color? accentPressed,
    Color? accentSoft,
    Color? accentText,
    Color? onAccent,
    Color? onInverseAccent,
    Color? focus,
    Color? stage,
    Color? cameraStage,
    Color? danger,
    Color? dangerInk,
    Color? success,
    Color? warning,
    Color? scrim,
    Color? shadow,
  }) {
    return GlPalette(
      brightness: brightness ?? this.brightness,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      raised: raised ?? this.raised,
      sunken: sunken ?? this.sunken,
      line: line ?? this.line,
      lineSoft: lineSoft ?? this.lineSoft,
      lineStrong: lineStrong ?? this.lineStrong,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentPressed: accentPressed ?? this.accentPressed,
      accentSoft: accentSoft ?? this.accentSoft,
      accentText: accentText ?? this.accentText,
      onAccent: onAccent ?? this.onAccent,
      onInverseAccent: onInverseAccent ?? this.onInverseAccent,
      focus: focus ?? this.focus,
      stage: stage ?? this.stage,
      cameraStage: cameraStage ?? this.cameraStage,
      danger: danger ?? this.danger,
      dangerInk: dangerInk ?? this.dangerInk,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  GlPalette lerp(covariant GlPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GlPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: mix(canvas, other.canvas),
      surface: mix(surface, other.surface),
      raised: mix(raised, other.raised),
      sunken: mix(sunken, other.sunken),
      line: mix(line, other.line),
      lineSoft: mix(lineSoft, other.lineSoft),
      lineStrong: mix(lineStrong, other.lineStrong),
      ink: mix(ink, other.ink),
      ink2: mix(ink2, other.ink2),
      ink3: mix(ink3, other.ink3),
      accent: mix(accent, other.accent),
      accentHover: mix(accentHover, other.accentHover),
      accentPressed: mix(accentPressed, other.accentPressed),
      accentSoft: mix(accentSoft, other.accentSoft),
      accentText: mix(accentText, other.accentText),
      onAccent: mix(onAccent, other.onAccent),
      onInverseAccent: mix(onInverseAccent, other.onInverseAccent),
      focus: mix(focus, other.focus),
      stage: mix(stage, other.stage),
      cameraStage: mix(cameraStage, other.cameraStage),
      danger: mix(danger, other.danger),
      dangerInk: mix(dangerInk, other.dangerInk),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      scrim: mix(scrim, other.scrim),
      shadow: mix(shadow, other.shadow),
    );
  }
}

/// Product type scale. Colours are applied at the call site so the same scale
/// works for every theme and for poster-independent surfaces.
abstract final class GlType {
  static const FontFeature tabular = FontFeature.tabularFigures();

  /// Platform primary UI font family shared by theme and offscreen export so
  /// live previews match exported images.
  static String? platformFontFamily(TargetPlatform platform) =>
      platform == TargetPlatform.windows ? 'Segoe UI' : null;

  /// Explicit CJK fallback chain per desktop OS. Without this on Windows,
  /// DirectWrite splits medium/semibold CJK weights across `Yu Gothic UI` and
  /// `Microsoft YaHei UI`, causing mixed-weight tearing inside a single word.
  static List<String>? platformFontFallback(TargetPlatform platform) =>
      switch (platform) {
        TargetPlatform.windows => const <String>[
          'Microsoft YaHei UI',
          'Microsoft YaHei',
          'Segoe UI',
        ],
        TargetPlatform.macOS => const <String>[
          'PingFang SC',
          'Hiragino Sans GB',
          'Helvetica Neue',
        ],
        _ => null,
      };

  static const TextStyle display = TextStyle(
    fontSize: 28,
    height: 1.22,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle title = TextStyle(
    fontSize: 22,
    height: 1.28,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle heading = TextStyle(
    fontSize: 17,
    height: 1.41,
    fontWeight: FontWeight.w600,
  );
  /// Pane titles are the only level above the section rhythm on the editor
  /// screen; they use size and crisp medium-semibold weight to structure panes.
  static const TextStyle paneTitle = TextStyle(
    fontSize: 14,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle section = TextStyle(
    fontSize: 13,
    height: 1.38,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle body = TextStyle(fontSize: 13, height: 1.54);
  static const TextStyle bodyStrong = TextStyle(
    fontSize: 13,
    height: 1.54,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle label = TextStyle(
    fontSize: 12,
    height: 1.33,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle caption = TextStyle(fontSize: 12, height: 1.45);
  static const TextStyle captionSmall = TextStyle(fontSize: 11, height: 1.35);
  static const TextStyle micro = TextStyle(
    fontSize: 11,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle button = TextStyle(
    fontSize: 13,
    height: 1.38,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle numeric = TextStyle(
    fontSize: 12,
    height: 1.33,
    fontWeight: FontWeight.w500,
    fontFeatures: <FontFeature>[tabular],
  );
  static const TextStyle numericSmall = TextStyle(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w500,
    fontFeatures: <FontFeature>[tabular],
  );
  static const TextStyle numericLarge = TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontFeatures: <FontFeature>[tabular],
  );
  static const TextStyle wordmark = TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
}

/// Unified icon size scale across desktop pointer and Android touch surfaces.
abstract final class GlIconSize {
  static const double sm = 14;
  static const double md = 16;
  static const double lg = 18;
  static const double touch = 20;
}

/// 4px spacing scale. Values are logical pixels.
abstract final class GlSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

abstract final class GlRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double pill = 999;
}

abstract final class GlDuration {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 180);
}

abstract final class GlCurve {
  static const Curve standard = Cubic(0.22, 1, 0.36, 1);
}

abstract final class GlSize {
  static const double topBar = 52;
  static const double paneHeader = 40;
  static const double action = 32;
  static const double miniAction = 24;
  static const double dragHandle = 28;
  static const double iconToggle = 40;
  static const double fieldRow = 40;
  static const double fieldRowTouch = 52;
  static const double dockHeight = 56;
  static const double topBarModeMax = 384;
  static const double topBarModeCompactMax = 288;
  static const double library = 264;
  static const double libraryLarge = 280;
  static const double inspector = 348;
  static const double inspectorLarge = 364;
  static const double inspectorMedium = 316;
  static const double cameraCard = 108;
  static const double cameraStrip = 112;
  static const double libraryRow = 56;
}

/// Window width breakpoints governing compact, medium, and wide studio layouts.
abstract final class GlBreakpoint {
  static const double eyedropperStackTelemetry = 360;
  static const double mobileExportIconOnly = 380;
  static const double narrowModal = 420;
  static const double mobileExportCompact = 460;
  static const double contactGrid4 = 520;
  static const double eyedropperSingleRow = 600;
  static const double contactGrid5 = 680;
  static const double compact = 720;
  static const double compactHeight = 480;
  static const double desktopTopBarCompact = 820;
  static const double medium = 1100;
  static const double wide = 1440;
}

abstract final class GlBackdrops {
  static const List<Color> all = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFF3EEE4),
    Color(0xFFEDE4D8),
    Color(0xFFE2E8EE),
    Color(0xFFE3E8DF),
    Color(0xFFF1E6E3),
    Color(0xFFD8D2C8),
    Color(0xFF393B3D),
  ];

  static const List<Color> collage = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFFAF7F2),
    Color(0xFFEAE4D9),
    Color(0xFF232528),
    Color(0xFF0E0F11),
  ];

  static const List<Color> watermarkText = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFF3EEE4),
    Color(0xFFD4D0C8),
    Color(0xFFC9A96E),
    Color(0xFFD95B2B),
    Color(0xFF4A453E),
    Color(0xFF171411),
  ];

  /// Metallic finish swatch colors used by `GlCameraFinishBadge`.
  static const Color finishSilverLight = Color(0xFFECE9E2);
  static const Color finishSilverDark = Color(0xFF9A978E);
  static const Color finishBlack = Color(0xFF232528);
  static const Color finishGreen = Color(0xFF1F9D76);
  static const Color finishWhite = Color(0xFFF6F5F1);
  static const Color finishOrange = Color(0xFFD95B2B);
  static const Color finishRed = Color(0xFFC72B2B);
}
