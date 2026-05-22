// Widget tests for settings labels and theme / map style controls.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zanzo/src/screens/settings/settings_screen.dart';
import 'package:zanzo/src/shared/settings/app_settings.dart';

import 'firebase_test_setup.dart';

void main() {
  group('SettingsScreen', () {
    setUpAll(() async {
      await ensureFirebaseInitialized();
      SharedPreferences.setMockInitialValues({});
      await AppSettingsController.instance.load();
    });

    setUp(() async {
      await AppSettingsController.instance.setThemeMode(ThemeMode.system);
    });

    testWidgets('shows appearance and map sections', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Map'), findsOneWidget);
      expect(find.byIcon(Icons.brightness_6_outlined), findsOneWidget);
      expect(find.byIcon(Icons.map_outlined), findsOneWidget);
    });

    testWidgets('changes theme via dropdown', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<ThemeMode>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();

      expect(
        AppSettingsController.instance.settings.value.themeMode,
        ThemeMode.dark,
      );
      expect(find.text('Dark'), findsWidgets);
    });
  });
}
