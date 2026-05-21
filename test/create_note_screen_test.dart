import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/screens/create/create_note_screen.dart';

void main() {
  testWidgets('shows sign-in prompt when logged out', (tester) async {
    final auth = MockFirebaseAuth(signedIn: false);

    await tester.pumpWidget(
      MaterialApp(home: CreateNoteScreen(auth: auth)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to post'), findsOneWidget);
    expect(find.textContaining('browse notes without an account'), findsOneWidget);
  });

  testWidgets('shows composer when signed in', (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid-1', email: 'tester@mq.edu.au'),
    );

    await tester.pumpWidget(
      MaterialApp(home: CreateNoteScreen(auth: auth)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your note'), findsOneWidget);
    expect(find.text('Drop note'), findsOneWidget);
    expect(find.textContaining('tester@mq.edu.au'), findsOneWidget);
  });
}
