import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service responsible for persisting and loading user theme mode preferences.
class ThemeService {
  static const String _themeModeKey = 'app_theme_mode';
  final SharedPreferences _prefs;

  ThemeService({required SharedPreferences prefs}) : _prefs = prefs;

  /// Retrieves the saved [ThemeMode]. Defaults to [ThemeMode.system] if not set.
  ThemeMode getThemeMode() {
    try {
      final modeStr = _prefs.getString(_themeModeKey);
      if (modeStr == 'light') return ThemeMode.light;
      if (modeStr == 'dark') return ThemeMode.dark;
      if (modeStr == 'system') return ThemeMode.system;
    } catch (_) {}
    return ThemeMode.system;
  }

  /// Saves the [ThemeMode] to [SharedPreferences].
  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      String modeStr;
      switch (mode) {
        case ThemeMode.light:
          modeStr = 'light';
          break;
        case ThemeMode.dark:
          modeStr = 'dark';
          break;
        case ThemeMode.system:
          modeStr = 'system';
          break;
      }
      await _prefs.setString(_themeModeKey, modeStr);
    } catch (_) {}
  }
}
