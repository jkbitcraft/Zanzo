import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Observes device network presence for gating Firestore and the map.
class AppConnectivity {
  AppConnectivity._();

  static final Connectivity _connectivity = Connectivity();

  static bool _isOnlineResult(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  static Future<bool> isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _isOnlineResult(results);
  }

  /// `true` when the device reports Wi‑Fi or mobile data; `false` when offline.
  static Stream<bool> watchOnline() {
    return _connectivity.onConnectivityChanged.map(_isOnlineResult);
  }
}
