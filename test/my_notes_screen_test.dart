// Widget tests for my notes: sign-in prompt, list, edit, and delete.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/screens/mynotes/my_notes_screen.dart';

void main() {
  group('MyNotesScreen', () {
    Future<void> seedPost(
      FakeFirebaseFirestore firestore, {
      required String postId,
      required String userId,
      required String content,
    }) async {
      final now = DateTime(2026, 5, 21, 12, 0);
      await firestore.collection('posts').doc(postId).set({
        'postId': postId,
        'userId': userId,
        'content': content,
        'coordinates': const GeoPoint(-33.87, 151.21),
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(now.add(const Duration(days: 7))),
        'isDeleted': false,
      });
    }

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

    testWidgets('lists a user post from Firestore', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid-1', email: 'tester@mq.edu.au'),
      );
      final firestore = FakeFirebaseFirestore();
      await seedPost(
        firestore,
        postId: 'p1',
        userId: 'uid-1',
        content: 'Hello from tests',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MyNotesScreen(auth: auth, firestore: firestore),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hello from tests'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('delete shows confirmation and cancel keeps the note',
        (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid-1', email: 'tester@mq.edu.au'),
      );
      final firestore = FakeFirebaseFirestore();
      await seedPost(
        firestore,
        postId: 'p1',
        userId: 'uid-1',
        content: 'Delete me later',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MyNotesScreen(auth: auth, firestore: firestore),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete this note?'), findsOneWidget);
      expect(
        find.textContaining('hidden from the map immediately'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete me later'), findsOneWidget);
      expect(find.text('Delete this note?'), findsNothing);
    });

    testWidgets('confirming delete removes the card optimistically',
        (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid-1', email: 'tester@mq.edu.au'),
      );
      final firestore = FakeFirebaseFirestore();
      await seedPost(
        firestore,
        postId: 'p1',
        userId: 'uid-1',
        content: 'Gone after delete',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MyNotesScreen(auth: auth, firestore: firestore),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      final dialogDelete = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      );
      await tester.tap(dialogDelete);
      await tester.pumpAndSettle();

      expect(find.text('Gone after delete'), findsNothing);
      expect(find.text('Delete this note?'), findsNothing);
    });
  });
}
