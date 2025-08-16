// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// This provider now manages both theme and font size.
final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});

// A simple class to hold all our settings
class AppSettings {
  final ThemeMode themeMode;
  final double fontSize;

  AppSettings({this.themeMode = ThemeMode.light, this.fontSize = 16.0});

  AppSettings copyWith({ThemeMode? themeMode, double? fontSize}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      fontSize: fontSize ?? this.fontSize,
    );
  }
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(AppSettings()) {
    _loadSettings();
  }

  // Load all saved settings from device storage
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final isDarkMode = prefs.getBool('isDarkMode') ?? false;
    final fontSize = prefs.getDouble('fontSize') ?? 16.0;
    state = AppSettings(
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      fontSize: fontSize,
    );
  }

  // Toggle the theme and save the preference
  Future<void> toggleTheme() async {
    final newThemeMode = state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = state.copyWith(themeMode: newThemeMode);
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isDarkMode', newThemeMode == ThemeMode.dark);
  }

  // Update the font size and save the preference
  Future<void> setFontSize(double newSize) async {
    state = state.copyWith(fontSize: newSize);
    final prefs = await SharedPreferences.getInstance();
    prefs.setDouble('fontSize', newSize);
  }
}
