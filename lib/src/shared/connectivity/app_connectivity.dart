import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';

/// Checks if the phone has Wi‑Fi or mobile data (map and sync need this).
/// If the plugin is missing after hot reload, we assume online — do a full restart.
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
