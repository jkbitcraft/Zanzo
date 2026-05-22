// Turn thrown errors into short text for snackbars and dialogs.

import 'package:firebase_auth/firebase_auth.dart';

import '../geo/location_access_exception.dart';

/// One friendly message for any error the UI should show.
String userFacingErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return firebaseAuthErrorMessage(error);
  }
  if (error is LocationAccessException) {
    return error.message;
  }
  if (error is StateError) {
    return error.message;
  }
  if (error is FirebaseException) {
    return _firebaseServiceMessage(error);
  }
  return 'Something went wrong. Please try again.';
}

/// Sign-in and sign-up error codes as plain English.
String firebaseAuthErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-email':
      return 'That email address does not look valid.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
      return 'No account found for that email.';
    case 'wrong-password':
      return 'Incorrect password. Try again.';
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return 'Email or password is incorrect.';
    case 'email-already-in-use':
      return 'An account already exists for that email.';
    case 'weak-password':
      return 'Choose a stronger password (at least 6 characters).';
    case 'operation-not-allowed':
      return 'Email sign-in is not enabled for this project.';
    case 'too-many-requests':
      return 'Too many attempts. Wait a moment and try again.';
    case 'network-request-failed':
      return 'Network error. Check your connection and try again.';
    default:
      return error.message ?? 'Authentication failed. Please try again.';
  }
}

String _firebaseServiceMessage(FirebaseException error) {
  if (error.code == 'permission-denied') {
    return 'You do not have permission to do that.';
  }
  if (error.code == 'unavailable') {
    return 'Service is temporarily unavailable. Try again shortly.';
  }
  return error.message ?? 'Something went wrong. Please try again.';
}
