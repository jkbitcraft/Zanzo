import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';

/// Observes device network presence for gating Firestore and the map.
///
/// If the native plugin is not registered (e.g. hot reload after adding the
/// package), checks assume online so the map still loads; do a full restart:
/// `flutter run`.
class AppConnectivity {
  AppConnectivity._();

  static final Connectivity _connectivity = Connectivity();

  static bool _isOnlineResult(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Returns `false` only when connectivity can be read and reports offline.
  static Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _isOnlineResult(results);
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  /// `true` when the device reports Wi‑Fi or mobile data; `false` when offline.
  static Stream<bool> watchOnline() {
    return _watchOnlineSafe();
  }

  static Stream<bool> _watchOnlineSafe() async* {
    try {
      yield await isOnline();
      await for (final results in _connectivity.onConnectivityChanged) {
        yield _isOnlineResult(results);
      }
    } on MissingPluginException {
      yield true;
    } on PlatformException {
      yield true;
    }
  }
}
