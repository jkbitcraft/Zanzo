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

/// How the map basemap relates to [AppSettings.themeMode].
enum MapStylePreference {
  /// Light map when app theme is light; dark map when app theme is dark.
  followAppTheme,

  /// Always CARTO Voyager (light basemap).
  light,

  /// Always CARTO dark_all.
  dark,
}

class AppSettings {
  AppSettings({
    required this.themeMode,
    required this.mapStyle,
    required this.pinColorValue,
    required this.pinIconIndex,
  });

  final ThemeMode themeMode;
  final MapStylePreference mapStyle;
  final int pinColorValue;
  final int pinIconIndex;

  Color get pinColor => Color(pinColorValue);

  IconData get pinIcon {
    final i = pinIconIndex.clamp(0, kPinIconChoices.length - 1);
    return kPinIconChoices[i];
  }

  /// Whether the map should use the dark CARTO basemap.
  bool resolveUseDarkMap(Brightness platformBrightness) {
    return switch (mapStyle) {
      MapStylePreference.light => false,
      MapStylePreference.dark => true,
      MapStylePreference.followAppTheme => switch (themeMode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system => platformBrightness == Brightness.dark,
        },
    };
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    MapStylePreference? mapStyle,
    int? pinColorValue,
    int? pinIconIndex,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      mapStyle: mapStyle ?? this.mapStyle,
      pinColorValue: pinColorValue ?? this.pinColorValue,
      pinIconIndex: pinIconIndex ?? this.pinIconIndex,
    );
  }
}

class AppSettingsController {
  static final AppSettingsController instance = AppSettingsController._();
  AppSettingsController._();

  static const _kThemeMode = 'themeMode';
  static const _kMapStyle = 'mapStyle';
  static const _kPinColor = 'pinColor';
  static const _kPinIcon = 'pinIconIndex';

  final ValueNotifier<AppSettings> settings = ValueNotifier(
    AppSettings(
      themeMode: ThemeMode.system,
      mapStyle: MapStylePreference.followAppTheme,
      // Default red pins.
      pinColorValue: 0xFFE53935,
      // 0 = heart (Icons.favorite).
      pinIconIndex: 0,
    ),
  );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeRaw = prefs.getString(_kThemeMode);
    final mapStyleRaw = prefs.getString(_kMapStyle);
    final pinColor = prefs.getInt(_kPinColor);
    final pinIcon = prefs.getInt(_kPinIcon);

    settings.value = AppSettings(
      themeMode: _themeModeFromString(themeRaw) ?? ThemeMode.system,
      mapStyle: _mapStyleFromString(mapStyleRaw) ??
          MapStylePreference.followAppTheme,
      pinColorValue: pinColor ?? settings.value.pinColorValue,
      pinIconIndex: (pinIcon ?? 0).clamp(0, kPinIconChoices.length - 1),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    settings.value = settings.value.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, mode.name);
  }

  Future<void> setMapStyle(MapStylePreference style) async {
    settings.value = settings.value.copyWith(mapStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMapStyle, style.name);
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

  MapStylePreference? _mapStyleFromString(String? raw) {
    return switch (raw) {
      'followAppTheme' => MapStylePreference.followAppTheme,
      'light' => MapStylePreference.light,
      'dark' => MapStylePreference.dark,
      _ => null,
    };
  }
}
