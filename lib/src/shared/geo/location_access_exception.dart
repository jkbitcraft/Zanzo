// Error type when GPS is off or the user denied location permission.

/// Thrown when GPS cannot be used (disabled or permission denied).
class LocationAccessException implements Exception {
  LocationAccessException([String? message])
      : message = message ??
            'You have not allowed location services — we require location '
            'services for this app to work.';

  final String message;

  @override
  String toString() => message;
}
