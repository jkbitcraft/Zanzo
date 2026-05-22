// Unit tests for turning errors into short messages for the user.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/shared/errors/user_facing_error.dart';

void main() {
  group('firebaseAuthErrorMessage', () {
    test('maps invalid-email', () {
      final e = FirebaseAuthException(code: 'invalid-email');
      expect(
        firebaseAuthErrorMessage(e),
        'That email address does not look valid.',
      );
    });

    test('maps email-already-in-use', () {
      final e = FirebaseAuthException(code: 'email-already-in-use');
      expect(
        firebaseAuthErrorMessage(e),
        'An account already exists for that email.',
      );
    });

    test('maps invalid-credential', () {
      final e = FirebaseAuthException(code: 'invalid-credential');
      expect(
        firebaseAuthErrorMessage(e),
        'Email or password is incorrect.',
      );
    });
  });

  group('userFacingErrorMessage', () {
    test('returns StateError message when present', () {
      expect(
        userFacingErrorMessage(StateError('Location permission is required.')),
        'Location permission is required.',
      );
    });
  });
}
