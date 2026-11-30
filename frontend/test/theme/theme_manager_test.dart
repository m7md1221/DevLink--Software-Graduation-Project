import 'package:devlink/theme/theme_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('starts light when nothing is saved, even if the system is dark', () async {
    SharedPreferences.setMockInitialValues({});
    final m = ThemeManager();
    await m.loadTheme();
    expect(m.themeMode, ThemeMode.light);
    expect(m.isDark, isFalse);
  });

  test('a saved system choice from older versions also starts light', () async {
    SharedPreferences.setMockInitialValues({'themeMode': 'system'});
    final m = ThemeManager();
    await m.loadTheme();
    expect(m.themeMode, ThemeMode.light);
  });

  test('dark is used only after the person chooses it, and is remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final m = ThemeManager();
    await m.loadTheme();
    await m.toggleTheme();
    expect(m.themeMode, ThemeMode.dark);

    final again = ThemeManager();
    await again.loadTheme();
    expect(again.themeMode, ThemeMode.dark);
  });
}
