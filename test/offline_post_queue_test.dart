// Unit tests for saving and listing notes while offline.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zanzo/src/features/posts/data/offline_post_queue.dart';
import 'package:zanzo/src/features/posts/domain/pending_post.dart';

void main() {
  group('OfflinePostQueue.listForUser', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
    });

    test('returns only the requested user posts, newest first', () async {
      final older = DateTime(2026, 5, 21, 10);
      final newer = DateTime(2026, 5, 21, 14);

      await OfflinePostQueue.enqueue(
        post: PendingPost(
          postId: 'a-old',
          userId: 'user-a',
          content: 'older note',
          latitude: -33.87,
          longitude: 151.21,
          createdAt: older,
          expiresAt: older.add(const Duration(days: 7)),
        ),
      );
      await OfflinePostQueue.enqueue(
        post: PendingPost(
          postId: 'b-only',
          userId: 'user-b',
          content: 'other user',
          latitude: -33.87,
          longitude: 151.21,
          createdAt: newer,
          expiresAt: newer.add(const Duration(days: 7)),
        ),
      );
      await OfflinePostQueue.enqueue(
        post: PendingPost(
          postId: 'a-new',
          userId: 'user-a',
          content: 'newer note',
          latitude: -33.87,
          longitude: 151.21,
          createdAt: newer,
          expiresAt: newer.add(const Duration(days: 7)),
        ),
      );

      final list = await OfflinePostQueue.listForUser('user-a');

      expect(list.map((p) => p.postId), ['a-new', 'a-old']);
      expect(list.every((p) => p.userId == 'user-a'), isTrue);
      expect(await OfflinePostQueue.pendingCountForUser('user-b'), 1);
    });

    test('replaces a pending post with the same postId on re-enqueue', () async {
      final first = DateTime(2026, 5, 21, 9);
      final second = DateTime(2026, 5, 21, 11);

      await OfflinePostQueue.enqueue(
        post: PendingPost(
          postId: 'same-id',
          userId: 'user-a',
          content: 'draft v1',
          latitude: -33.87,
          longitude: 151.21,
          createdAt: first,
          expiresAt: first.add(const Duration(days: 7)),
        ),
      );
      await OfflinePostQueue.enqueue(
        post: PendingPost(
          postId: 'same-id',
          userId: 'user-a',
          content: 'draft v2',
          latitude: -33.87,
          longitude: 151.21,
          createdAt: second,
          expiresAt: second.add(const Duration(days: 7)),
        ),
      );

      final list = await OfflinePostQueue.listForUser('user-a');

      expect(list.length, 1);
      expect(list.single.content, 'draft v2');
      expect(list.single.createdAt, second);
    });
  });
}
