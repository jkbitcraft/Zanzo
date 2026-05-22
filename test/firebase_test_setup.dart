// Shared Firebase fake setup for widget tests that need Auth or Firestore.

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/firebase_options.dart';

bool _mocksReady = false;
bool _firebaseReady = false;

/// Start fake Firebase once before widget tests run.
Future<void> ensureFirebaseInitialized() async {
  if (_firebaseReady) return;

  TestWidgetsFlutterBinding.ensureInitialized();
  if (!_mocksReady) {
    setupFirebaseCoreMocks();
    _mocksReady = true;
  }

  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') rethrow;
    }
  }

  _firebaseReady = true;
}
