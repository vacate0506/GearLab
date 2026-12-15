import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Platform density is separate from colour theme. Windows runs a compact
/// pointer-first layout; Android gets comfortable 40/44dp controls.
@immutable
class GlDensity extends ThemeExtension<GlDensity> {
  const GlDensity({required this.touch});

  final bool touch;

  double get controlHeight => touch ? 44 : GlSize.action;
  double get iconButtonSize => touch ? 48 : 36;
  double get tapTarget => touch ? 48 : 36;
  double get panePadding => touch ? GlSpace.md : GlSpace.lg;

  static GlDensity of(BuildContext context) =>
      Theme.of(context).extension<GlDensity>() ?? const GlDensity(touch: false);

  @override
  GlDensity copyWith({bool? touch}) => GlDensity(touch: touch ?? this.touch);

  @override
  GlDensity lerp(covariant GlDensity? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

extension GlThemeContext on BuildContext {
  GlPalette get gl => Theme.of(this).extension<GlPalette>()!;
  GlDensity get density => GlDensity.of(this);

  /// Respects OS Reduce Motion / disableAnimations accessibility settings.
  Duration glDuration(Duration duration) =>
      MediaQuery.disableAnimationsOf(this) ? Duration.zero : duration;

  bool get isCompactLayout {
    final Size size = MediaQuery.sizeOf(this);
    return size.width < GlBreakpoint.compact ||
        size.height < GlBreakpoint.compactHeight;
  }

  /// True whenever modal pickers (cameras, fonts, film stocks) should present
  /// as touch-friendly bottom sheets instead of desktop popovers/dialogs
  /// (covers compact viewports and wide touch tablets >=720dp).
  bool get useTouchSheet => isCompactLayout || density.touch;

  /// True when system accessibility text scaling exceeds 1.25x and tight
  /// inline rows should relax or stack vertically.
  bool get isLargeTextScale => MediaQuery.textScalerOf(this).scale(1.0) > 1.25;
}

abstract final class GlTheme {
  static ThemeData build({
    required Brightness brightness,
    required bool touch,
    TargetPlatform? platform,
  }) {
    final GlPalette p = brightness == Brightness.dark
        ? GlPalette.dark
        : GlPalette.light;
    final GlDensity density = GlDensity(touch: touch);
    final TargetPlatform effectivePlatform =
        platform ?? (touch ? TargetPlatform.android : TargetPlatform.windows);
    final String? platformFont = GlType.platformFontFamily(effectivePlatform);
    final List<String>? platformFallback = GlType.platformFontFallback(
      effectivePlatform,
    );
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.accentSoft,
      onPrimaryContainer: p.accentText,
      secondary: p.ink,
      onSecondary: p.surface,
      secondaryContainer: p.sunken,
      onSecondaryContainer: p.ink,
      tertiary: p.accentText,
      onTertiary: p.surface,
      error: p.danger,
      onError: p.dangerInk,
      surface: p.surface,
      onSurface: p.ink,
      surfaceContainerHighest: p.raised,
      surfaceContainerHigh: p.raised,
      surfaceContainer: p.surface,
      surfaceContainerLow: p.canvas,
      surfaceContainerLowest: p.sunken,
      onSurfaceVariant: p.ink2,
      outline: p.lineStrong,
      outlineVariant: p.line,
      shadow: p.shadow,
      scrim: p.scrim,
      inverseSurface: p.ink,
      onInverseSurface: p.surface,
      inversePrimary: p.onInverseAccent,
    );

    TextStyle withFallback(TextStyle base, Color color) => base.copyWith(
      color: color,
      fontFamily: base.fontFamily ?? platformFont,
      fontFamilyFallback: base.fontFamilyFallback ?? platformFallback,
    );
    final TextTheme textTheme = TextTheme(
      displayLarge: withFallback(GlType.display, p.ink),
      displayMedium: withFallback(GlType.title, p.ink),
      displaySmall: withFallback(GlType.heading, p.ink),
      headlineLarge: withFallback(GlType.title, p.ink),
      headlineMedium: withFallback(GlType.heading, p.ink),
      headlineSmall: withFallback(GlType.section, p.ink),
      titleLarge: withFallback(GlType.heading, p.ink),
      titleMedium: withFallback(GlType.section, p.ink),
      titleSmall: withFallback(GlType.bodyStrong, p.ink),
      bodyLarge: withFallback(GlType.body, p.ink),
      bodyMedium: withFallback(GlType.body, p.ink2),
      bodySmall: withFallback(GlType.caption, p.ink3),
      labelLarge: withFallback(GlType.button, p.ink),
      labelMedium: withFallback(GlType.label, p.ink2),
      labelSmall: withFallback(GlType.micro, p.ink3),
    );

    final WidgetStateProperty<MouseCursor?> clickableCursor =
        WidgetStateProperty.resolveWith<MouseCursor?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return SystemMouseCursors.basic;
          }
          return SystemMouseCursors.click;
        });

    final ButtonStyle filledButton = ButtonStyle(
      mouseCursor: clickableCursor,
      elevation: const WidgetStatePropertyAll<double>(0),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return p.sunken;
        if (states.contains(WidgetState.pressed)) return p.accentPressed;
        if (states.contains(WidgetState.hovered)) return p.accentHover;
        return p.accent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return p.ink3;
        return p.onAccent;
      }),
      overlayColor: WidgetStatePropertyAll<Color>(
        p.onAccent.withValues(alpha: 0.08),
      ),
      side: WidgetStateProperty.resolveWith<BorderSide?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: p.ink, width: 2);
        }
        return BorderSide.none;
      }),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(0, density.controlHeight),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: GlSpace.lg),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle>(GlType.button),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlRadius.sm)),
      ),
      tapTargetSize: density.touch
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
    );

    final ButtonStyle outlinedButton = ButtonStyle(
      mouseCursor: clickableCursor,
      elevation: const WidgetStatePropertyAll<double>(0),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.pressed)) return p.sunken;
        if (states.contains(WidgetState.hovered)) return p.raised;
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return p.ink3;
        return p.ink;
      }),
      side: WidgetStateProperty.resolveWith<BorderSide?>((
        Set<WidgetState> states,
      ) {
        final bool focused = states.contains(WidgetState.focused);
        final Color color = states.contains(WidgetState.disabled)
            ? p.lineSoft
            : (focused
                  ? p.focus
                  : (states.contains(WidgetState.hovered)
                        ? p.lineStrong
                        : p.line));
        return BorderSide(color: color, width: focused ? 1.5 : 1);
      }),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(0, density.controlHeight),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: GlSpace.lg),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle>(GlType.button),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlRadius.sm)),
      ),
      tapTargetSize: density.touch
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
    );

    final ButtonStyle textButton = ButtonStyle(
      mouseCursor: clickableCursor,
      elevation: const WidgetStatePropertyAll<double>(0),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return p.ink3;
        return p.ink2;
      }),
      overlayColor: WidgetStatePropertyAll<Color>(
        p.ink.withValues(alpha: 0.06),
      ),
      side: WidgetStateProperty.resolveWith<BorderSide?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: p.focus, width: 1.5);
        }
        return BorderSide.none;
      }),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(0, density.controlHeight),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: GlSpace.md),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle>(GlType.button),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlRadius.sm)),
      ),
      tapTargetSize: density.touch
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
    );

    final ButtonStyle iconButton = ButtonStyle(
      mouseCursor: clickableCursor,
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return p.ink3;
        if (states.contains(WidgetState.selected)) return p.accent;
        return p.ink2;
      }),
      overlayColor: WidgetStatePropertyAll<Color>(
        p.ink.withValues(alpha: 0.06),
      ),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.pressed)) return p.sunken;
        return Colors.transparent;
      }),
      side: WidgetStateProperty.resolveWith<BorderSide?>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: p.focus, width: 1.5);
        }
        return BorderSide.none;
      }),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(density.iconButtonSize, density.iconButtonSize),
      ),
      maximumSize: WidgetStatePropertyAll<Size>(
        Size(density.tapTarget, density.tapTarget),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlRadius.md)),
      ),
      tapTargetSize: density.touch
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
    );

    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(GlRadius.sm),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: platformFont,
      fontFamilyFallback: platformFallback,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.surface,
      cardColor: p.surface,
      dividerColor: p.line,
      splashColor: p.ink.withValues(alpha: 0.05),
      highlightColor: p.ink.withValues(alpha: 0.04),
      hoverColor: p.ink.withValues(alpha: 0.04),
      focusColor: p.focus.withValues(alpha: 0.18),
      disabledColor: p.ink3,
      visualDensity: density.touch ? VisualDensity.standard : VisualDensity.compact,
      materialTapTargetSize: density.touch
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      iconTheme: IconThemeData(size: GlIconSize.md, color: p.ink2),
      extensions: <ThemeExtension<dynamic>>[p, density],
      filledButtonTheme: FilledButtonThemeData(style: filledButton),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedButton),
      textButtonTheme: TextButtonThemeData(style: textButton),
      iconButtonTheme: IconButtonThemeData(style: iconButton),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: GlSpace.md,
          vertical: GlSpace.sm,
        ),
        hintStyle: withFallback(GlType.body, p.ink3),
        helperStyle: withFallback(GlType.caption, p.ink3),
        errorStyle: withFallback(GlType.caption, p.danger),
        border: border(p.line),
        enabledBorder: border(p.line),
        focusedBorder: border(p.accent, width: 1.25),
        disabledBorder: border(p.lineSoft),
        errorBorder: border(p.danger),
        focusedErrorBorder: border(p.danger, width: 1.25),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 2,
        activeTrackColor: p.accent,
        inactiveTrackColor: p.line,
        disabledActiveTrackColor: p.line,
        disabledInactiveTrackColor: p.lineSoft,
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
        thumbColor: p.accent,
        overlayColor: p.accent.withValues(alpha: 0.12),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        valueIndicatorColor: p.accent,
        valueIndicatorTextStyle: GlType.numeric.copyWith(color: p.onAccent),
        showValueIndicator: ShowValueIndicator.onlyForDiscrete,
      ),
      switchTheme: SwitchThemeData(
        mouseCursor: clickableCursor,
        thumbColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) return p.ink3;
          return states.contains(WidgetState.selected) ? p.onAccent : p.raised;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) return p.sunken;
          return states.contains(WidgetState.selected) ? p.accent : p.line;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return p.lineStrong.withValues(alpha: 0.45);
        }),
        overlayColor: WidgetStatePropertyAll<Color>(
          p.accent.withValues(alpha: 0.12),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(p.raised),
          surfaceTintColor: const WidgetStatePropertyAll<Color>(
            Colors.transparent,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlRadius.lg),
              side: BorderSide(color: p.line),
            ),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        mouseCursor: clickableCursor,
        color: p.raised,
        surfaceTintColor: Colors.transparent,
        textStyle: withFallback(GlType.body, p.ink),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.md),
          side: BorderSide(color: p.line),
        ),
        elevation: p.isLight ? 6 : 3,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.raised,
        surfaceTintColor: Colors.transparent,
        elevation: p.isLight ? 16 : 4,
        shadowColor: p.shadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.lg),
          side: BorderSide(color: p.line),
        ),
        titleTextStyle: withFallback(GlType.heading, p.ink),
        contentTextStyle: withFallback(GlType.body, p.ink2),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.raised,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.raised,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(GlRadius.xl)),
        ),
        dragHandleColor: p.lineStrong,
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: withFallback(GlType.body, p.surface),
        actionTextColor: p.onInverseAccent,
        behavior: SnackBarBehavior.floating,
        elevation: p.isLight ? 6 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.lg),
        ),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: GlSpace.lg,
          vertical: GlSpace.md,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: withFallback(GlType.caption, p.surface),
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(GlRadius.sm),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: GlSpace.sm,
          vertical: GlSpace.xs,
        ),
        waitDuration: const Duration(milliseconds: 450),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(p.lineStrong),
        trackColor: WidgetStatePropertyAll<Color>(
          p.ink.withValues(alpha: 0.04),
        ),
        thickness: const WidgetStatePropertyAll<double>(6),
        radius: const Radius.circular(GlRadius.pill),
        crossAxisMargin: 2,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.line,
        circularTrackColor: p.line,
        linearMinHeight: 4,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      platform: effectivePlatform,
    );
  }
}
