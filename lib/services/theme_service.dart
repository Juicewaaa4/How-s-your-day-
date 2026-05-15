import 'package:flutter/material.dart';

/// Simple singleton that manages the app-wide theme mode.
/// Widgets can listen to [themeNotifier] and toggle via [toggle()].
class ThemeService {
  ThemeService._();
  static final ThemeService instance = ThemeService._();

  final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier(ThemeMode.dark);

  ThemeMode get current => themeNotifier.value;
  bool get isDark => themeNotifier.value == ThemeMode.dark;

  void toggle() {
    themeNotifier.value =
        isDark ? ThemeMode.light : ThemeMode.dark;
  }

  void setDark() => themeNotifier.value = ThemeMode.dark;
  void setLight() => themeNotifier.value = ThemeMode.light;
}
