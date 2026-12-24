/// MedScan Application Theme & Brightness Management Service.
///
/// Follows device preference (`ThemeMode.system`) initially and persists
/// explicit light/dark selections across sessions.
library theme_service;

import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reactive theme controller singleton managing active [ThemeMode].
class ThemeService extends ChangeNotifier {
  static const String _themeKey = 'theme_mode';
  SharedPreferences? _prefs;

  ThemeMode _themeMode = ThemeMode.system;

  /// The active [ThemeMode] (`system`, `light`, or `dark`).
  ThemeMode get themeMode => _themeMode;

  /// Whether the app currently resolves to dark mode.
  bool get isDarkMode {
    if (_themeMode == ThemeMode.dark) return true;
    if (_themeMode == ThemeMode.light) return false;
    return PlatformDispatcher.instance.platformBrightness == Brightness.dark;
  }

  /// Context-aware dark check for widgets inside [MaterialApp].
  bool isDark(BuildContext context) {
    if (_themeMode == ThemeMode.dark) return true;
    if (_themeMode == ThemeMode.light) return false;
    return Theme.of(context).brightness == Brightness.dark;
  }

  ThemeService._();

  /// Global singleton instance of [ThemeService].
  static final ThemeService instance = ThemeService._();

  /// Loads saved theme preference from disk; defaults to device preference.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final String? savedTheme = _prefs?.getString(_themeKey);

    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  /// Explicitly sets dark or light theme and persists the choice.
  Future<void> setDarkMode(bool dark) async {
    final nextMode = dark ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;
    _themeMode = nextMode;
    await _prefs?.setString(_themeKey, dark ? 'dark' : 'light');
    notifyListeners();
  }

  /// Toggles between light and dark themes, persisting the selection.
  Future<void> toggleTheme() async {
    await setDarkMode(!isDarkMode);
  }
}
