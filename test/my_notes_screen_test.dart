import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/screens/mynotes/my_notes_screen.dart';

void main() {
  testWidgets('shows sign-in prompt when logged out', (tester) async {
    final auth = MockFirebaseAuth(signedIn: false);

    await tester.pumpWidget(
      MaterialApp(home: MyNotesScreen(auth: auth)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Sign in to view notes you have dropped.'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows empty state when signed in with no posts', (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid-1', email: 'tester@mq.edu.au'),
    );
    final firestore = FakeFirebaseFirestore();

    await tester.pumpWidget(
      MaterialApp(
        home: MyNotesScreen(auth: auth, firestore: firestore),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('You have not dropped any notes yet'),
      findsOneWidget,
    );
  });
}
