import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Icon choices for the map pin. Kept as a `const` list of real
/// `Icons.*` references so Flutter's icon tree-shaker retains them in
/// release builds (synthesising `IconData` from a stored `codePoint`
/// would be stripped out).
///
/// Index 0 is the default (heart).
const List<IconData> kPinIconChoices = <IconData>[
  Icons.favorite,
  Icons.star,
  Icons.place,
  Icons.flag,
  Icons.bookmark,
  Icons.local_florist,
];

class AppSettings {
  AppSettings({
    required this.themeMode,
    required this.pinColorValue,
    required this.pinIconIndex,
  });

  final ThemeMode themeMode;
  final int pinColorValue;
  final int pinIconIndex;

  Color get pinColor => Color(pinColorValue);

  IconData get pinIcon {
    final i = pinIconIndex.clamp(0, kPinIconChoices.length - 1);
    return kPinIconChoices[i];
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? pinColorValue,
    int? pinIconIndex,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      pinColorValue: pinColorValue ?? this.pinColorValue,
      pinIconIndex: pinIconIndex ?? this.pinIconIndex,
    );
  }
}

class AppSettingsController {
  static final AppSettingsController instance = AppSettingsController._();
  AppSettingsController._();

  static const _kThemeMode = 'themeMode';
  static const _kPinColor = 'pinColor';
  static const _kPinIcon = 'pinIconIndex';

  final ValueNotifier<AppSettings> settings = ValueNotifier(
    AppSettings(
      themeMode: ThemeMode.system,
      // Default red pins.
      pinColorValue: 0xFFE53935,
      // 0 = heart (Icons.favorite).
      pinIconIndex: 0,
    ),
  );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeRaw = prefs.getString(_kThemeMode);
    final pinColor = prefs.getInt(_kPinColor);
    final pinIcon = prefs.getInt(_kPinIcon);

    settings.value = AppSettings(
      themeMode: _themeModeFromString(themeRaw) ?? ThemeMode.system,
      pinColorValue: pinColor ?? settings.value.pinColorValue,
      pinIconIndex: (pinIcon ?? 0).clamp(0, kPinIconChoices.length - 1),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    settings.value = settings.value.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, mode.name);
  }

  Future<void> setPinColor(Color color) async {
    final argb = color.toARGB32();
    settings.value = settings.value.copyWith(pinColorValue: argb);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kPinColor, argb);
  }

  Future<void> setPinIcon(int index) async {
    final clamped = index.clamp(0, kPinIconChoices.length - 1);
    settings.value = settings.value.copyWith(pinIconIndex: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kPinIcon, clamped);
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
