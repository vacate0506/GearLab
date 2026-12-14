import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/app/app_preferences.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('theme defaults to light and honors explicit dark or system overrides', () {
    const AppPreferences prefs = AppPreferences();
    expect(prefs.theme, GlThemePreference.light);
    expect(prefs.resolveBrightness(Brightness.dark), Brightness.light);
    expect(prefs.resolveBrightness(Brightness.light), Brightness.light);

    const AppPreferences dark = AppPreferences(theme: GlThemePreference.dark);
    expect(dark.resolveBrightness(Brightness.light), Brightness.dark);

    const AppPreferences system = AppPreferences(theme: GlThemePreference.system);
    expect(system.resolveBrightness(Brightness.dark), Brightness.dark);
    expect(system.resolveBrightness(Brightness.light), Brightness.light);
  });

  test('locale defaults to Chinese and honors system or manual overrides', () {
    const AppPreferences prefs = AppPreferences();
    expect(prefs.localeCode, 'zh');
    expect(prefs.resolveLocale(const Locale('en', 'US')), const Locale('zh'));
    expect(prefs.resolveLocale(const Locale('ja')), const Locale('zh'));

    const AppPreferences system = AppPreferences(localeCode: null);
    expect(system.resolveLocale(const Locale('zh', 'CN')), const Locale('zh'));
    expect(system.resolveLocale(const Locale('en', 'US')), const Locale('en'));
    expect(system.resolveLocale(const Locale('ja')), const Locale('en'));

    const AppPreferences manual = AppPreferences(localeCode: 'en');
    expect(manual.resolveLocale(const Locale('zh')), const Locale('en'));
  });

  test('json round-trips and tolerates missing/unknown values', () {
    const AppPreferences prefs = AppPreferences(
      theme: GlThemePreference.dark,
      localeCode: 'en',
    );
    final AppPreferences restored = AppPreferences.fromJson(prefs.toJson());
    expect(restored.theme, prefs.theme);
    expect(restored.localeCode, 'en');

    const AppPreferences system = AppPreferences(localeCode: null);
    expect(system.toJson()['locale'], 'system');
    expect(AppPreferences.fromJson(system.toJson()).localeCode, isNull);

    final AppPreferences legacy = AppPreferences.fromJson(null);
    expect(legacy.theme, GlThemePreference.light);
    expect(legacy.localeCode, 'zh');

    final AppPreferences unknown = AppPreferences.fromJson(<String, dynamic>{
      'theme': 'sepia',
      'contrast': 'maybe',
      'locale': 'fr',
    });
    expect(unknown.theme, GlThemePreference.light);
    expect(unknown.localeCode, isNull);
  });
}
