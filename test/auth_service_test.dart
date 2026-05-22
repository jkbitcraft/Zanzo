// Unit tests for sign-in, sign-out, and email verification helpers.

import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/auth/data/auth_service.dart';

void main() {
  group('AuthService', () {
    test('signInWithEmail delegates to FirebaseAuth', () async {
      final auth = MockFirebaseAuth(
        signedIn: false,
        mockUser: MockUser(uid: 'test-uid', email: 'a@b.com'),
      );
      final service = AuthService(auth);

      await service.signInWithEmail(
        email: 'a@b.com',
        password: 'password',
      );

      expect(auth.currentUser?.email, 'a@b.com');
    });

    test('signOut clears the current user', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'test-uid', email: 'a@b.com'),
      );
      final service = AuthService(auth);

      await service.signOut();

      expect(auth.currentUser, isNull);
    });

    test('sendPasswordResetEmail completes without error', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth);

      await expectLater(
        service.sendPasswordResetEmail(email: 'reset@example.com'),
        completes,
      );
    });

    test('sendEmailVerification throws when not signed in', () async {
      final auth = MockFirebaseAuth(signedIn: false);
      final service = AuthService(auth);

      expect(
        () => service.sendEmailVerification(),
        throwsA(isA<StateError>()),
      );
    });

    test('isCurrentUserEmailVerified reflects mock user', () {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'test-uid',
          email: 'a@b.com',
          isEmailVerified: true,
        ),
      );
      final service = AuthService(auth);

      expect(service.isCurrentUserEmailVerified, isTrue);
    });
  });
}
