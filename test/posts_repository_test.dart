import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/posts/data/posts_repository.dart';
import 'package:zanzo/src/features/posts/domain/post.dart';

void main() {
  group('PostsRepository.isWithinEditWindow', () {
    test('returns true inside the 30-minute window', () {
      final created = DateTime(2026, 5, 20, 12, 0);
      final post = _post(createdAt: created);

      expect(
        PostsRepository.isWithinEditWindow(
          post,
          now: created.add(const Duration(minutes: 15)),
        ),
        isTrue,
      );
    });

    test('returns true exactly at 30 minutes', () {
      final created = DateTime(2026, 5, 20, 12, 0);
      final post = _post(createdAt: created);

      expect(
        PostsRepository.isWithinEditWindow(
          post,
          now: created.add(const Duration(minutes: 30)),
        ),
        isTrue,
      );
    });

    test('returns false after the edit window', () {
      final created = DateTime(2026, 5, 20, 12, 0);
      final post = _post(createdAt: created);

      expect(
        PostsRepository.isWithinEditWindow(
          post,
          now: created.add(const Duration(minutes: 31)),
        ),
        isFalse,
      );
    });
  });

  group('PostsRepository.getNearbyRandomPosts', () {
    test('returns posts within radius and excludes deleted/expired', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = PostsRepository(firestore);
      final now = DateTime(2026, 5, 20, 12, 0);

      // Centre: Macquarie-ish coordinates.
      const centerLat = -33.8688;
      const centerLon = 151.2093;

      await _seedPost(
        firestore,
        id: 'near',
        lat: centerLat + 0.0001,
        lon: centerLon,
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: now.add(const Duration(days: 7)),
      );
      await _seedPost(
        firestore,
        id: 'far',
        lat: centerLat + 0.05,
        lon: centerLon,
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: now.add(const Duration(days: 7)),
      );
      await _seedPost(
        firestore,
        id: 'deleted',
        lat: centerLat,
        lon: centerLon,
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: now.add(const Duration(days: 7)),
        isDeleted: true,
      );
      await _seedPost(
        firestore,
        id: 'expired',
        lat: centerLat,
        lon: centerLon,
        createdAt: now.subtract(const Duration(days: 8)),
        expiresAt: now.subtract(const Duration(days: 1)),
      );

      final results = await repo.getNearbyRandomPosts(
        centerLat: centerLat,
        centerLon: centerLon,
        radiusMeters: 100,
        maxRandom: 20,
      );

      expect(results.map((p) => p.postId), ['near']);
    });
  });

  group('PostsRepository.watchNearbyPosts', () {
    test('emits filtered nearby posts from snapshots', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = PostsRepository(firestore);
      final now = DateTime(2026, 5, 20, 12, 0);
      const centerLat = -33.8688;
      const centerLon = 151.2093;

      await _seedPost(
        firestore,
        id: 'near',
        lat: centerLat + 0.0001,
        lon: centerLon,
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: now.add(const Duration(days: 7)),
      );

      final stream = repo.watchNearbyPosts(
        centerLat: centerLat,
        centerLon: centerLon,
        radiusMeters: 100,
      );

      final first = await stream.first;
      expect(first.map((p) => p.postId), ['near']);
    });
  });
}

Post _post({required DateTime createdAt}) {
  return Post(
    postId: 'p1',
    userId: 'u1',
    content: 'hi',
    coordinates: const GeoPoint(0, 0),
    createdAt: createdAt,
    expiresAt: createdAt.add(const Duration(days: 7)),
    isDeleted: false,
  );
}

Future<void> _seedPost(
  FakeFirebaseFirestore firestore, {
  required String id,
  required double lat,
  required double lon,
  required DateTime createdAt,
  required DateTime expiresAt,
  bool isDeleted = false,
}) {
  return firestore.collection('posts').doc(id).set({
    'postId': id,
    'userId': 'user',
    'content': 'note $id',
    'coordinates': GeoPoint(lat, lon),
    'createdAt': Timestamp.fromDate(createdAt),
    'expiresAt': Timestamp.fromDate(expiresAt),
    'isDeleted': isDeleted,
  });
}
