// Widget tests for tab bar on phone and side rail on a wide screen.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zanzo/src/screens/nav/nav_shell.dart';
import 'package:zanzo/src/shared/map/osm_tile_provider.dart';
import 'package:zanzo/src/shared/settings/app_settings.dart';

import 'firebase_test_setup.dart';

void main() {
  group('NavShell', () {
    setUpAll(() async {
      await ensureFirebaseInitialized();
      SharedPreferences.setMockInitialValues({});
      await AppSettingsController.instance.load();
      await OsmTileCache.initForTest();
    });

    Future<void> pumpPhoneNav(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: NavShell()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('switches bottom nav tabs to each screen', (tester) async {
      await pumpPhoneNav(tester);

      expect(find.byType(NavigationBar), findsOneWidget);

      Future<void> switchTab(String label) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await switchTab('My notes');
      expect(
        find.text('Sign in to view notes you have dropped.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppBar, 'My notes'), findsOneWidget);

      await switchTab('Create');
      expect(find.text('Sign in to post'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Create note'), findsOneWidget);

      await switchTab('Settings');
      expect(find.text('Theme'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

      await switchTab('Map');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Settings'), findsNothing);
    });
  });
}
