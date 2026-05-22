// Widget tests for the splash logo and navigation to the main app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/screens/splash/splash_screen.dart';

void main() {
  group('SplashScreen', () {
    testWidgets('shows brand then replaces route to app shell', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/': (context) => const SplashScreen(),
            '/app': (context) => const Scaffold(
                  body: Center(child: Text('App shell')),
                ),
          },
          initialRoute: '/',
        ),
      );
      await tester.pump();

      expect(find.text('Zanzo'), findsOneWidget);
      expect(
        find.textContaining('fleeting remnant'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(find.text('App shell'), findsOneWidget);
      expect(find.text('Zanzo'), findsNothing);
    });
  });
}
