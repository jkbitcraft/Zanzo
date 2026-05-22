// Widget tests for the map: offline message, GPS blocked, and nearby pins.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zanzo/src/features/posts/data/posts_repository.dart';
import 'package:zanzo/src/screens/home/home_screen.dart';
import 'package:zanzo/src/shared/geo/location_access_exception.dart';
import 'package:zanzo/src/shared/map/osm_tile_provider.dart';
import 'package:zanzo/src/shared/settings/app_settings.dart';

void main() {
  const centerLat = -33.8688;
  const centerLon = 151.2093;

  group('HomeScreen', () {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await AppSettingsController.instance.load();
    await OsmTileCache.initForTest();
  });

  Future<Position> mockPosition() async {
    return Position(
      latitude: centerLat,
      longitude: centerLon,
      timestamp: DateTime.now(),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  Widget wrap(HomeScreen home) {
    return MaterialApp(home: Scaffold(body: home));
  }

  testWidgets('shows location blocker when GPS is not allowed', (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeScreen(
          checkOnline: () async => true,
          watchOnline: Stream<bool>.value(true),
          fetchPosition: () async {
            throw LocationAccessException();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You have not allowed location services'), findsOneWidget);
    expect(
      find.textContaining('We require location services for this app to work'),
      findsOneWidget,
    );
    expect(find.text('Open settings'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsNothing);
  });

  testWidgets('shows offline blocker when there is no connection', (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeScreen(
          checkOnline: () async => false,
          watchOnline: Stream<bool>.value(false),
          fetchPosition: mockPosition,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You are offline'), findsOneWidget);
    expect(
      find.textContaining(
        'We require an internet connection for this app to work',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.refresh), findsNothing);
  });

  testWidgets('shows sample notes UI when Firestore has no nearby posts', (tester) async {
    final firestore = FakeFirebaseFirestore();
    final repo = PostsRepository(firestore);

    await tester.pumpWidget(
      wrap(
        HomeScreen(
          postsRepository: repo,
          fetchPosition: mockPosition,
          checkOnline: () async => true,
          watchOnline: Stream<bool>.value(true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sample notes nearby'), findsOneWidget);

    await tester.tap(find.text('Sample notes nearby'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('no notes near you'),
      findsOneWidget,
    );
  });

  testWidgets('shows nearby count when posts exist in Firestore', (tester) async {
    final firestore = FakeFirebaseFirestore();
    final now = DateTime(2026, 5, 21, 12, 0);
    await firestore.collection('posts').doc('near-1').set({
      'postId': 'near-1',
      'userId': 'user',
      'content': 'hello nearby',
      'coordinates': GeoPoint(centerLat + 0.0001, centerLon),
      'createdAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(now.add(const Duration(days: 7))),
      'isDeleted': false,
    });

    await tester.pumpWidget(
      wrap(
        HomeScreen(
          postsRepository: PostsRepository(firestore),
          fetchPosition: mockPosition,
          checkOnline: () async => true,
          watchOnline: Stream<bool>.value(true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 note nearby'), findsOneWidget);
    expect(find.text('Sample notes nearby'), findsNothing);
  });
  });
}
