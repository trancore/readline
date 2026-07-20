import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readline/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final preferences = AppPreferences();

  test('loads defaults when no preferences exist', () async {
    SharedPreferences.setMockInitialValues({});

    final state = await preferences.load();

    expect(state.themeMode, ThemeMode.system);
    expect(state.colorTheme, AppColorTheme.forest);
    expect(state.notificationsEnabled, isTrue);
  });

  test('round-trips application preferences', () async {
    SharedPreferences.setMockInitialValues({});

    await preferences.saveThemeMode(ThemeMode.dark);
    await preferences.saveColorTheme(AppColorTheme.ocean);
    await preferences.saveNotificationsEnabled(false);
    final state = await preferences.load();

    expect(state.themeMode, ThemeMode.dark);
    expect(state.colorTheme, AppColorTheme.ocean);
    expect(state.notificationsEnabled, isFalse);
  });

  test('falls back safely for obsolete enum values', () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'obsolete',
      'color_theme': 'obsolete',
    });

    final state = await preferences.load();

    expect(state.themeMode, ThemeMode.system);
    expect(state.colorTheme, AppColorTheme.forest);
  });
}
