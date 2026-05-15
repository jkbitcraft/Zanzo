import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  AppSettings({
    required this.themeMode,
  });

  final ThemeMode themeMode;

  AppSettings copyWith({
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class AppSettingsController {
  static final AppSettingsController instance = AppSettingsController._();
  AppSettingsController._();

  static const _kThemeMode = 'themeMode';

  final ValueNotifier<AppSettings> settings = ValueNotifier(
    AppSettings(themeMode: ThemeMode.system),
  );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeRaw = prefs.getString(_kThemeMode);

    settings.value = AppSettings(
      themeMode: _themeModeFromString(themeRaw) ?? ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    settings.value = settings.value.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, mode.name);
  }

  ThemeMode? _themeModeFromString(String? raw) {
    return switch (raw) {
      'system' => ThemeMode.system,
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => null,
    };
  }
}
