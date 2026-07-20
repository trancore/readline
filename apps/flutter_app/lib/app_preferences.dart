import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppColorTheme {
  forest('Forest', Color(0xff176b55)),
  ocean('Ocean', Color(0xff1565c0)),
  violet('Violet', Color(0xff6a4c93)),
  sunset('Sunset', Color(0xffc2410c));

  const AppColorTheme(this.label, this.seedColor);

  final String label;
  final Color seedColor;
}

class AppPreferencesState {
  const AppPreferencesState({
    required this.themeMode,
    required this.colorTheme,
    required this.notificationsEnabled,
  });

  final ThemeMode themeMode;
  final AppColorTheme colorTheme;
  final bool notificationsEnabled;
}

class AppPreferences {
  static const _themeKey = 'theme_mode';
  static const _colorThemeKey = 'color_theme';
  static const _notificationsKey = 'notifications_enabled';

  Future<AppPreferencesState> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppPreferencesState(
      themeMode: _enumByName(
        ThemeMode.values,
        preferences.getString(_themeKey),
        ThemeMode.system,
      ),
      colorTheme: _enumByName(
        AppColorTheme.values,
        preferences.getString(_colorThemeKey),
        AppColorTheme.forest,
      ),
      notificationsEnabled: preferences.getBool(_notificationsKey) ?? true,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async =>
      (await SharedPreferences.getInstance()).setString(_themeKey, mode.name);

  Future<void> saveColorTheme(AppColorTheme theme) async =>
      (await SharedPreferences.getInstance()).setString(
        _colorThemeKey,
        theme.name,
      );

  Future<void> saveNotificationsEnabled(bool enabled) async =>
      (await SharedPreferences.getInstance()).setBool(
        _notificationsKey,
        enabled,
      );

  T _enumByName<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.where((value) => value.name == name).firstOrNull ?? fallback;
}
