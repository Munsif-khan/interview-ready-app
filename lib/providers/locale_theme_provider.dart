import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Theme mode, language and the "onboarding seen" flag (saved on the device).
class LocaleThemeProvider extends ChangeNotifier {
  LocaleThemeProvider._(this._prefs) {
    final mode = _prefs.getString(_kTheme) ?? 'system';
    themeMode = mode == 'dark'
        ? ThemeMode.dark
        : mode == 'light'
            ? ThemeMode.light
            : ThemeMode.system;
    locale = Locale(_prefs.getString(_kLang) ?? 'en');
    onboardingSeen = _prefs.getBool(_kOnboarding) ?? false;
  }

  static const String _kTheme = 'theme_mode';
  static const String _kLang = 'language';
  static const String _kOnboarding = 'onboarding_seen';

  final SharedPreferences _prefs;

  late ThemeMode themeMode;
  late Locale locale;
  late bool onboardingSeen;

  static Future<LocaleThemeProvider> load() async {
    final prefs = await SharedPreferences.getInstance();
    return LocaleThemeProvider._(prefs);
  }

  bool get isUrdu => locale.languageCode == 'ur';

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _prefs.setString(
      _kTheme,
      mode == ThemeMode.dark ? 'dark' : (mode == ThemeMode.light ? 'light' : 'system'),
    );
    notifyListeners();
  }

  Future<void> setDark(bool dark) =>
      setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);

  /// [code] is 'en' or 'ur'. Urdu switches the whole app to right-to-left.
  Future<void> setLanguage(String code) async {
    locale = Locale(code);
    await _prefs.setString(_kLang, code);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    onboardingSeen = true;
    await _prefs.setBool(_kOnboarding, true);
    notifyListeners();
  }
}
