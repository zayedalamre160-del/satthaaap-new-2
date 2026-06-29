import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App Settings State
class AppSettingsState {
  final ThemeMode themeMode;
  final String language; // 'ar' or 'en'

  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.language = 'ar',
  });

  bool get isDarkMode => themeMode == ThemeMode.dark;
  bool get isArabic => language == 'ar';

  AppSettingsState copyWith({ThemeMode? themeMode, String? language}) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}

/// Provider for app-wide settings (theme, language)
class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() {
    _loadSettings();
    return const AppSettingsState();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('isDarkMode') ?? true;
      final lang = prefs.getString('language') ?? 'ar';
      state = AppSettingsState(
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        language: lang,
      );
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }

  Future<void> toggleTheme() async {
    final newMode = state.isDarkMode ? ThemeMode.light : ThemeMode.dark;
    state = state.copyWith(themeMode: newMode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', newMode == ThemeMode.dark);
    } catch (e) {
      debugPrint('Error saving theme: $e');
    }
  }

  Future<void> setLanguage(String lang) async {
    state = state.copyWith(language: lang);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', lang);
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      () => AppSettingsNotifier(),
    );
