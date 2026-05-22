// Unit tests for saving a pending note to JSON and back.

import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/posts/domain/pending_post.dart';

void main() {
  test('PendingPost serialises and deserialises', () {
    final original = PendingPost(
      postId: 'id-1',
      userId: 'user-1',
      content: 'hello',
      locationLabel: 'tree',
      latitude: -33.87,
      longitude: 151.21,
      createdAt: DateTime(2026, 5, 21, 10),
      expiresAt: DateTime(2026, 5, 28, 10),
      localImagePath: '/tmp/x.jpg',
    );

    final restored = PendingPost.fromJson(original.toJson());

    expect(restored.postId, original.postId);
    expect(restored.userId, original.userId);
    expect(restored.content, original.content);
    expect(restored.locationLabel, original.locationLabel);
    expect(restored.latitude, original.latitude);
    expect(restored.longitude, original.longitude);
    expect(restored.createdAt, original.createdAt);
    expect(restored.expiresAt, original.expiresAt);
    expect(restored.localImagePath, original.localImagePath);
  });
}
