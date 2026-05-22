// Read and write notes in Firestore: nearby map, my list, create, edit, delete.

import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../../../firebase_options.dart';
import '../domain/pending_post.dart';
import '../domain/post.dart';
import '../../../shared/firebase/local_image_upload.dart';
import '../../../shared/geo/geo_utils.dart';

class PostsRepository {
  PostsRepository(FirebaseFirestore firestore) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  /// How long a note is visible from the time it was dropped.
  static const Duration noteLifetime = Duration(days: 7);

  /// Limit how many recent notes we load from the database per map refresh.
  static const int defaultNearbyFetchCap = 50;

  Query<Map<String, dynamic>> _recentPostsQuery({int? fetchCap}) {
    final since = DateTime.now().subtract(noteLifetime);
    return _firestore
        .collection('posts')
        .where('isDeleted', isEqualTo: false)
        .where('createdAt', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('createdAt', descending: true)
        .limit(fetchCap ?? defaultNearbyFetchCap);
  }

  /// Keep notes inside the radius and not expired; pick up to [maxRandom] at random.
  static List<Post> filterNearbyPosts({
    required Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    required double centerLat,
    required double centerLon,
    double radiusMeters = 100,
    int maxRandom = 20,
  }) {
    final candidates = <Post>[];
    for (final doc in docs) {
      final post = Post.fromDoc(doc);
      if (post.isDeleted || post.isExpired()) continue;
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

    final rng = Random();
    candidates.shuffle(rng);
    return candidates.take(maxRandom).toList(growable: false);
  }

  /// One-shot nearby fetch (tests and manual refresh fallback).
  Future<List<Post>> getNearbyRandomPosts({
    required double centerLat,
    required double centerLon,
    double radiusMeters = 100,
    int maxRandom = 20,
    int? fetchCap,
  }) async {
    final snap = await _recentPostsQuery(fetchCap: fetchCap).get();
    return filterNearbyPosts(
      docs: snap.docs,
      centerLat: centerLat,
      centerLon: centerLon,
      radiusMeters: radiusMeters,
      maxRandom: maxRandom,
    );
  }

  /// Real-time nearby posts for the map (Firestore [snapshots] + client-side radius).
  Stream<List<Post>> watchNearbyPosts({
    required double centerLat,
    required double centerLon,
    double radiusMeters = 100,
    int maxRandom = 20,
    int? fetchCap,
  }) {
    return _recentPostsQuery(fetchCap: fetchCap).snapshots().map(
          (snap) => filterNearbyPosts(
            docs: snap.docs,
            centerLat: centerLat,
            centerLon: centerLon,
            radiusMeters: radiusMeters,
            maxRandom: maxRandom,
          ),
        );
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

  /// Update the editable fields on a post (enforced in Firestore rules).
  Future<void> updatePost({
    required String postId,
    required String content,
    String? locationLabel,
  }) async {
    await _firestore.collection('posts').doc(postId).update({
      'content': content,
      'locationLabel':
          (locationLabel == null || locationLabel.isEmpty) ? null : locationLabel.trim(),
      'editedAt': Timestamp.now(),
    });
  }

  /// Soft-delete a post.
  Future<void> softDeletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).update({
      'isDeleted': true,
      'deletedAt': Timestamp.now(),
    });
  }

  /// Creates a post document (used for online create and offline sync).
  Future<void> createPost({
    required String postId,
    required String userId,
    required String content,
    required GeoPoint coordinates,
    required DateTime createdAt,
    required DateTime expiresAt,
    String? locationLabel,
    String? mediaUrl,
  }) async {
    await _firestore.collection('posts').doc(postId).set({
      'postId': postId,
      'userId': userId,
      'content': content,
      'locationLabel':
          (locationLabel == null || locationLabel.isEmpty) ? null : locationLabel.trim(),
      'coordinates': coordinates,
      'mediaUrl': mediaUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'editedAt': null,
      'isDeleted': false,
    });
  }

  /// Uploads a queued post (and optional local photo) to Firestore + Storage.
  Future<void> uploadPendingPost(PendingPost pending) async {
    String? mediaUrl;
    final localPath = pending.localImagePath;
    if (localPath != null && localPath.isNotEmpty && !kIsWeb) {
      mediaUrl = await _uploadLocalImage(
        userId: pending.userId,
        postId: pending.postId,
        localPath: localPath,
      );
    }

    await createPost(
      postId: pending.postId,
      userId: pending.userId,
      content: pending.content,
      coordinates: GeoPoint(pending.latitude, pending.longitude),
      createdAt: pending.createdAt,
      expiresAt: pending.expiresAt,
      locationLabel: pending.locationLabel,
      mediaUrl: mediaUrl,
    );
  }

  Future<String?> _uploadLocalImage({
    required String userId,
    required String postId,
    required String localPath,
  }) async {
    final bucket = DefaultFirebaseOptions.currentPlatform.storageBucket;
    if (bucket == null || bucket.isEmpty) return null;

    final storage = FirebaseStorage.instanceFor(bucket: 'gs://$bucket');
    final ref = storage.ref('post_media/$userId/$postId.jpg');
    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {'postId': postId, 'ownerUid': userId},
    );
    return uploadLocalJpegToStorage(
      ref: ref,
      localPath: localPath,
      metadata: metadata,
    );
  }
}

