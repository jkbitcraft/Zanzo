// One note on the map: text, GPS, expiry, optional photo, and soft-delete flag.

import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  Post({
    required this.postId,
    required this.userId,
    required this.content,
    required this.coordinates,
    required this.createdAt,
    required this.expiresAt,
    required this.isDeleted,
    this.locationLabel,
    this.mediaUrl,
    this.editedAt,
  });

  final String postId;
  final String userId;
  final String content;
  final String? locationLabel;
  final GeoPoint coordinates;
  final String? mediaUrl;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? editedAt;
  final bool isDeleted;

  /// Whether this post has passed [expiresAt]. Pass [now] in tests for a fixed clock.
  bool isExpired({DateTime? now}) {
    final n = now ?? DateTime.now();
    return n.isAfter(expiresAt);
  }

  static Post fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('Missing post data for doc ${doc.id}');
    }

    final createdAtTs = data['createdAt'] as Timestamp?;
    final expiresAtTs = data['expiresAt'] as Timestamp?;
    final editedAtTs = data['editedAt'] as Timestamp?;

    return Post(
      postId: (data['postId'] as String?) ?? doc.id,
      userId: (data['userId'] as String?) ?? '',
      content: (data['content'] as String?) ?? '',
      locationLabel: data['locationLabel'] as String?,
      coordinates: (data['coordinates'] as GeoPoint?) ?? const GeoPoint(0, 0),
      mediaUrl: data['mediaUrl'] as String?,
      createdAt: (createdAtTs?.toDate()) ?? DateTime.fromMillisecondsSinceEpoch(0),
      expiresAt: (expiresAtTs?.toDate()) ?? DateTime.fromMillisecondsSinceEpoch(0),
      editedAt: editedAtTs?.toDate(),
      isDeleted: (data['isDeleted'] as bool?) ?? false,
    );
  }
}

