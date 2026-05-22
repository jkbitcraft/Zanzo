// Widget tests for the sign-in sheet: login, register, and error text.

import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/auth/data/auth_service.dart';
import 'package:zanzo/src/screens/auth/sign_in_sheet.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(home: Scaffold(body: child));
  }

  group('SignInSheet', () {
    testWidgets('starts in sign-in mode', (tester) async {
      final auth = MockFirebaseAuth();
      await tester.pumpWidget(
        wrap(SignInSheet(authService: AuthService(auth))),
      );

      expect(find.text('Sign in to post'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Need an account? Create one'), findsOneWidget);
    });

    testWidgets('switches to create-account mode', (tester) async {
      final auth = MockFirebaseAuth();
      await tester.pumpWidget(
        wrap(SignInSheet(authService: AuthService(auth))),
      );

      await tester.tap(find.text('Need an account? Create one'));
      await tester.pumpAndSettle();

      expect(find.text('Create account'), findsWidgets);
      expect(find.text('Already have an account? Sign in'), findsOneWidget);
    });

    testWidgets('toggles password visibility', (tester) async {
      final auth = MockFirebaseAuth();
      await tester.pumpWidget(
        wrap(SignInSheet(authService: AuthService(auth))),
      );

      await tester.enterText(find.byType(TextField).last, 'secret');
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('shows forgot password only in sign-in mode', (tester) async {
      final auth = MockFirebaseAuth();
      await tester.pumpWidget(
        wrap(SignInSheet(authService: AuthService(auth))),
      );

      expect(find.text('Forgot password?'), findsOneWidget);

      await tester.tap(find.text('Need an account? Create one'));
      await tester.pumpAndSettle();

      expect(find.text('Forgot password?'), findsNothing);
    });

    testWidgets('shows error when email and password are empty', (tester) async {
      final auth = MockFirebaseAuth();
      await tester.pumpWidget(
        wrap(SignInSheet(authService: AuthService(auth))),
      );

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Email and password required'), findsOneWidget);
    });
  });
}
