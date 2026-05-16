import 'package:geolocator/geolocator.dart';

/// Centralised "ask for permission then read GPS" flow.
///
/// Both the home screen and the create-note screen need the user's current
/// location and have to handle the same three failure modes (services off,
/// permission denied this run, permission denied forever). Keeping that logic
/// in one place avoids the two copies drifting apart over time.
class LocationService {
  LocationService._();

  /// Returns the current device position, or throws a [StateError] whose
  /// message is suitable for showing to the user.
  ///
  /// [purpose] is a short human-readable phrase (e.g. "view nearby notes",
  /// "drop a note") that gets folded into the permission-denied error so the
  /// caller doesn't have to write its own message.
  static Future<Position> getCurrentOrThrow({required String purpose}) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw StateError('Location services are disabled.');
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw StateError('Location permission is required to $purpose.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }
}
