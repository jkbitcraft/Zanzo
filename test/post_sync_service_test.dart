// Unit tests for uploading queued notes when back online.

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanzo/src/features/posts/data/offline_post_queue.dart';
import 'package:zanzo/src/features/posts/data/post_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zanzo/src/features/posts/domain/pending_post.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('flushPendingQueue uploads and clears queue when online', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid-1', email: 'a@b.com'),
    );
    final now = DateTime(2026, 5, 21, 12);

    await OfflinePostQueue.enqueue(
      post: PendingPost(
        postId: 'pending-1',
        userId: 'uid-1',
        content: 'queued hello',
        latitude: -33.87,
        longitude: 151.21,
        createdAt: now,
        expiresAt: now.add(const Duration(days: 7)),
      ),
    );

    final service = PostSyncService(
      firestore: firestore,
      auth: auth,
      isOnline: () async => true,
    );
    final result = await service.flushPendingQueue();

    expect(result.uploaded, 1);
    expect(result.failed, 0);
    expect(await OfflinePostQueue.pendingCountForUser('uid-1'), 0);

    final doc = await firestore.collection('posts').doc('pending-1').get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['content'], 'queued hello');
  });
}
