// Unit tests for reading a note from a database document.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/posts/domain/post.dart';

void main() {
  group('Post.isExpired', () {
    test('returns false before expiresAt', () {
      final post = _samplePost(
        expiresAt: DateTime(2026, 6, 1, 12, 0),
      );

      expect(
        post.isExpired(now: DateTime(2026, 5, 30)),
        isFalse,
      );
    });

    test('returns true after expiresAt', () {
      final post = _samplePost(
        expiresAt: DateTime(2026, 5, 1, 12, 0),
      );

      expect(
        post.isExpired(now: DateTime(2026, 5, 2)),
        isTrue,
      );
    });
  });

  group('Post.fromDoc', () {
    test('deserialises Firestore fields', () async {
      final firestore = FakeFirebaseFirestore();
      final created = DateTime(2026, 5, 1, 10, 0);
      final expires = created.add(const Duration(days: 7));

      await firestore.collection('posts').doc('note-1').set({
        'postId': 'note-1',
        'userId': 'user-a',
        'content': 'hello world',
        'locationLabel': 'near the tree',
        'coordinates': const GeoPoint(-33.87, 151.21),
        'mediaUrl': 'https://example.com/photo.jpg',
        'createdAt': Timestamp.fromDate(created),
        'expiresAt': Timestamp.fromDate(expires),
        'editedAt': null,
        'isDeleted': false,
      });

      final doc = await firestore.collection('posts').doc('note-1').get();
      final post = Post.fromDoc(doc);

      expect(post.postId, 'note-1');
      expect(post.userId, 'user-a');
      expect(post.content, 'hello world');
      expect(post.locationLabel, 'near the tree');
      expect(post.coordinates.latitude, closeTo(-33.87, 0.001));
      expect(post.mediaUrl, 'https://example.com/photo.jpg');
      expect(post.createdAt, created);
      expect(post.expiresAt, expires);
      expect(post.isDeleted, isFalse);
    });

    test('throws when document has no data', () async {
      final firestore = FakeFirebaseFirestore();
      final doc = await firestore.collection('posts').doc('missing').get();
      expect(doc.exists, isFalse);
      expect(
        () => Post.fromDoc(doc),
        throwsA(isA<StateError>()),
      );
    });
  });
}

Post _samplePost({required DateTime expiresAt}) {
  return Post(
    postId: 'id',
    userId: 'user',
    content: 'text',
    coordinates: const GeoPoint(0, 0),
    createdAt: DateTime(2026, 1, 1),
    expiresAt: expiresAt,
    isDeleted: false,
  );
}
