// Unit tests for loading, filtering, and updating notes in the database layer.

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

  group('PostsRepository.watchUserPosts', () {
    test('emits only the user posts sorted newest first', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = PostsRepository(firestore);
      final early = DateTime(2026, 5, 20, 10, 0);
      final late = DateTime(2026, 5, 20, 14, 0);

      await _seedPost(
        firestore,
        id: 'mine-old',
        lat: -33.87,
        lon: 151.21,
        createdAt: early,
        expiresAt: early.add(const Duration(days: 7)),
        userId: 'uid-1',
        content: 'older mine',
      );
      await _seedPost(
        firestore,
        id: 'mine-new',
        lat: -33.87,
        lon: 151.21,
        createdAt: late,
        expiresAt: late.add(const Duration(days: 7)),
        userId: 'uid-1',
        content: 'newer mine',
      );
      await _seedPost(
        firestore,
        id: 'theirs',
        lat: -33.87,
        lon: 151.21,
        createdAt: late,
        expiresAt: late.add(const Duration(days: 7)),
        userId: 'uid-2',
        content: 'not mine',
      );

      final list = await repo.watchUserPosts('uid-1').first;

      expect(list.map((p) => p.postId), ['mine-new', 'mine-old']);
      expect(list.every((p) => p.userId == 'uid-1'), isTrue);
    });

    test('omits posts marked deleted in Firestore', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = PostsRepository(firestore);
      final now = DateTime(2026, 5, 20, 12, 0);

      await _seedPost(
        firestore,
        id: 'active',
        lat: -33.87,
        lon: 151.21,
        createdAt: now,
        expiresAt: now.add(const Duration(days: 7)),
        userId: 'uid-1',
      );
      await _seedPost(
        firestore,
        id: 'removed',
        lat: -33.87,
        lon: 151.21,
        createdAt: now,
        expiresAt: now.add(const Duration(days: 7)),
        userId: 'uid-1',
        isDeleted: true,
      );

      final list = await repo.watchUserPosts('uid-1').first;

      expect(list.map((p) => p.postId), ['active']);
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
  String userId = 'user',
  String? content,
}) {
  return firestore.collection('posts').doc(id).set({
    'postId': id,
    'userId': userId,
    'content': content ?? 'note $id',
    'coordinates': GeoPoint(lat, lon),
    'createdAt': Timestamp.fromDate(createdAt),
    'expiresAt': Timestamp.fromDate(expiresAt),
    'isDeleted': isDeleted,
  });
}
