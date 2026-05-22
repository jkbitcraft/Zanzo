import 'package:geolocator/geolocator.dart';

import 'location_access_exception.dart';

/// Ask for location permission once, then read GPS for map and create screens.
class LocationService {
  LocationService._();

  /// Current position, or throws if GPS is off or permission was denied.
  /// [purpose] is a short phrase for error text (e.g. "view nearby notes").
  static Future<Position> getCurrentOrThrow({required String purpose}) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw LocationAccessException();
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw LocationAccessException();
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }
}
