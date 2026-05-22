// Unit tests for which map style (light/dark) matches theme settings.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/shared/settings/app_settings.dart';

AppSettings _settings({
  ThemeMode themeMode = ThemeMode.system,
  MapStylePreference mapStyle = MapStylePreference.followAppTheme,
}) {
  return AppSettings(
    themeMode: themeMode,
    mapStyle: mapStyle,
    pinColorValue: 0xFFE53935,
    pinIconIndex: 0,
  );
}

void main() {
  group('AppSettings.resolveUseDarkMap', () {
    test('returns false when map style is light', () {
      final s = _settings(mapStyle: MapStylePreference.light);

      expect(s.resolveUseDarkMap(Brightness.light), isFalse);
      expect(s.resolveUseDarkMap(Brightness.dark), isFalse);
    });

    test('returns true when map style is dark', () {
      final s = _settings(mapStyle: MapStylePreference.dark);

      expect(s.resolveUseDarkMap(Brightness.light), isTrue);
      expect(s.resolveUseDarkMap(Brightness.dark), isTrue);
    });

    test('followAppTheme uses theme mode when not system', () {
      expect(
        _settings(
          themeMode: ThemeMode.light,
          mapStyle: MapStylePreference.followAppTheme,
        ).resolveUseDarkMap(Brightness.dark),
        isFalse,
      );
      expect(
        _settings(
          themeMode: ThemeMode.dark,
          mapStyle: MapStylePreference.followAppTheme,
        ).resolveUseDarkMap(Brightness.light),
        isTrue,
      );
    });

    test('followAppTheme with system follows platform brightness', () {
      final s = _settings(
        themeMode: ThemeMode.system,
        mapStyle: MapStylePreference.followAppTheme,
      );

      expect(s.resolveUseDarkMap(Brightness.light), isFalse);
      expect(s.resolveUseDarkMap(Brightness.dark), isTrue);
    });
  });
}
