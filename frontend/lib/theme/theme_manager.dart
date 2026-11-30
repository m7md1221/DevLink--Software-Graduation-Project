import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light by default, whatever the system setting. Dark only after the person chooses it,
/// and that choice is remembered on this device. Storage that fails or is blocked means light.
class ThemeManager extends ChangeNotifier {
  static const String _keyThemeMode = 'themeMode';

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  Future<void> loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _themeMode = prefs.getString(_keyThemeMode) == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyThemeMode, _themeMode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {
      // The choice still applies for this session.
    }
  }

  Future<void> toggleTheme() => setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
}
