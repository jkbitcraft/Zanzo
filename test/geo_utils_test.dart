// Unit tests for distance between two GPS points.

import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/shared/geo/geo_utils.dart';

void main() {
  group('GeoUtils.distanceMeters', () {
    test('returns zero for the same point', () {
      const lat = -33.8688;
      const lon = 151.2093;

      final d = GeoUtils.distanceMeters(
        lat1: lat,
        lon1: lon,
        lat2: lat,
        lon2: lon,
      );

      expect(d, closeTo(0, 0.01));
    });

    test('matches known separation between two Sydney-area points', () {
      // Approximate check: two points ~1 km apart should be within a sensible range.
      final d = GeoUtils.distanceMeters(
        lat1: -33.8688,
        lon1: 151.2093,
        lat2: -33.8778,
        lon2: 151.2093,
      );

      expect(d, greaterThan(900));
      expect(d, lessThan(1100));
    });

    test('is symmetric between A→B and B→A', () {
      final ab = GeoUtils.distanceMeters(
        lat1: -33.8688,
        lon1: 151.2093,
        lat2: -33.8778,
        lon2: 151.2200,
      );
      final ba = GeoUtils.distanceMeters(
        lat1: -33.8778,
        lon1: 151.2200,
        lat2: -33.8688,
        lon2: 151.2093,
      );

      expect(ab, closeTo(ba, 0.01));
    });
  });
}
