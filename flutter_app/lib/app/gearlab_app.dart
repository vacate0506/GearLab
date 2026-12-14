import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_preferences.dart';
import '../design/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/app_platform.dart';
import '../presentation/editor/editor_controller.dart';
import '../presentation/editor/editor_page.dart';

class GearLabApp extends StatefulWidget {
  const GearLabApp({super.key, required this.controller});

  final GearLabController controller;

  @override
  State<GearLabApp> createState() => _GearLabAppState();
}

class _GearLabAppState extends State<GearLabApp> with WidgetsBindingObserver {
  AppPreferences _preferences = const AppPreferences();
  bool _lastDark = false;
  bool _chromeApplied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preferences = widget.controller.preferences.value;
    widget.controller.preferences.addListener(_syncPreferences);
  }

  @override
  void dispose() {
    widget.controller.preferences.removeListener(_syncPreferences);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncPreferences() {
    if (!mounted) return;
    setState(() => _preferences = widget.controller.preferences.value);
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.scheduleDailyUpdateCheck();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(widget.controller.persistNow());
    } else if (state == AppLifecycleState.detached) {
      widget.controller.flushStateSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final WidgetsBinding binding = WidgetsBinding.instance;
    final PlatformDispatcher dispatcher = binding.platformDispatcher;
    final Brightness systemBrightness = dispatcher.platformBrightness;
    final Locale systemLocale = dispatcher.locale;
    final TargetPlatform target = defaultTargetPlatform;
    final bool touch =
        target == TargetPlatform.android || target == TargetPlatform.iOS;
    final Brightness brightness = _preferences.resolveBrightness(systemBrightness);
    final Locale locale = _preferences.resolveLocale(systemLocale);
    final ThemeData theme = GlTheme.build(
      brightness: brightness,
      touch: touch,
      platform: target,
    );

    _applyChrome(brightness: brightness, touch: touch);

    // Work around a Flutter 3.50 Windows engine crash in
    // AccessibilityBridge::CommitUpdates (flutter_windows.dll+0x3cf16) where
    // reparented/recycled child semantics nodes (during multi-photo import,
    // collage switching, or dialog transitions) dereference a null parent.
    // Excluding semantics on Windows keeps the root node childless so the
    // crashing engine loop is never entered, without affecting rendering,
    // keyboard/IME input, mouse interaction, or tooltips.
    final bool dark = brightness == Brightness.dark;
    final SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );

    return ExcludeSemantics(
      excluding: widget.controller.platform.isWindows,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'GearLab',
          theme: theme,
          darkTheme: theme,
          themeMode: ThemeMode.system,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          home: EditorPage(controller: widget.controller),
        ),
      ),
    );
  }

  void _applyChrome({required Brightness brightness, required bool touch}) {
    final bool dark = brightness == Brightness.dark;
    if (_chromeApplied && _lastDark == dark) {
      return;
    }
    _chromeApplied = true;
    _lastDark = dark;
    final AppPlatform platform = widget.controller.platform;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      platform.applyWindowAppearance(dark: dark);
      platform.applySystemBars(brightness: brightness, edgeToEdge: touch);
      if (touch) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    });
  }
}
