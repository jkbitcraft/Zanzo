import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/post.dart';
import '../../../shared/geo/geo_utils.dart';

class PostsRepository {
  PostsRepository(FirebaseFirestore firestore) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  /// How long a note is visible from the time it was dropped.
  static const Duration noteLifetime = Duration(days: 7);

  /// Fetch recent (last [noteLifetime]), non-deleted posts, then filter
  /// client-side by distance to avoid complex geo-indexing at this stage.
  ///
  /// Returns up to [maxRandom] random posts within [radiusMeters] of (lat, lon).
  Future<List<Post>> getNearbyRandomPosts({
    required double centerLat,
    required double centerLon,
    double radiusMeters = 100,
    int maxRandom = 20,
    int fetchCap = 200,
  }) async {
    final since = DateTime.now().subtract(noteLifetime);

    // isDeleted filter is required so the query matches Firestore security rules.
    final snap = await _firestore
        .collection('posts')
        .where('isDeleted', isEqualTo: false)
        .where('createdAt', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('createdAt', descending: true)
        .limit(fetchCap)
        .get();

    final candidates = <Post>[];
    for (final doc in snap.docs) {
      final post = Post.fromDoc(doc);
      if (post.isDeleted || post.isExpired) continue;
      final d = GeoUtils.distanceMeters(
        lat1: centerLat,
        lon1: centerLon,
        lat2: post.coordinates.latitude,
        lon2: post.coordinates.longitude,
      );
      if (d <= radiusMeters) {
        candidates.add(post);
      }
    }

    if (candidates.length <= maxRandom) return candidates;

    // Randomly select maxRandom without bias.
    final rng = Random();
    candidates.shuffle(rng);
    return candidates.take(maxRandom).toList(growable: false);
  }

  /// Live stream of all posts authored by [userId], newest first.
  ///
  /// Filters `isDeleted` client-side so we only need a single-field index on
  /// `userId` (not a composite `userId + isDeleted` index).
  Stream<List<Post>> watchUserPosts(String userId) {
    return _firestore
        .collection('posts')
        .where('userId', isEqualTo: userId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((snap) {
      final list = <Post>[];
      for (final doc in snap.docs) {
        final post = Post.fromDoc(doc);
        if (post.isDeleted) continue;
        list.add(post);
      }
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Edit window for the author after a post is created.
  static const Duration editWindow = Duration(minutes: 30);

  static bool isWithinEditWindow(Post post, {DateTime? now}) {
    final n = now ?? DateTime.now();
    return n.difference(post.createdAt) <= editWindow;
  }

  /// Update the editable fields on a post. Caller is responsible for enforcing
  /// the edit window in the UI; rules should also enforce server-side.
  Future<void> updatePost({
    required String postId,
    required String content,
    String? locationLabel,
  }) async {
    await _firestore.collection('posts').doc(postId).update({
      'content': content,
      'locationLabel':
          (locationLabel == null || locationLabel.isEmpty) ? null : locationLabel,
      'editedAt': Timestamp.now(),
    });
  }

  /// Soft-delete a post (mirrors the admin moderation flow).
  Future<void> softDeletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).update({
      'isDeleted': true,
      'deletedAt': Timestamp.now(),
    });
  }
}

