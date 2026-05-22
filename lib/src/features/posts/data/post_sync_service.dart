// When online again, upload queued notes from local storage to Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../shared/connectivity/app_connectivity.dart';
import 'offline_post_queue.dart';
import 'post_sync_result.dart';
import 'posts_repository.dart';

/// Uploads notes that were saved locally while offline.
class PostSyncService {
  PostSyncService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    Future<bool> Function()? isOnline,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _isOnline = isOnline;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Future<bool> Function()? _isOnline;

  /// Uploads queued notes for the signed-in user.
  Future<PostSyncResult> flushPendingQueue() async {
    final online = _isOnline ?? AppConnectivity.isOnline;
    if (!await online()) {
      return const PostSyncResult(uploaded: 0, failed: 0);
    }

    final user = _auth.currentUser;
    if (user == null) {
      return const PostSyncResult(uploaded: 0, failed: 0);
    }

    final pending = await OfflinePostQueue.listForUser(user.uid);
    if (pending.isEmpty) {
      return const PostSyncResult(uploaded: 0, failed: 0);
    }

    final repo = PostsRepository(_firestore);
    var uploaded = 0;
    var failed = 0;

    for (final item in pending) {
      if (item.userId != user.uid) continue;
      try {
        await repo.uploadPendingPost(item);
        await OfflinePostQueue.remove(item.postId);
        uploaded++;
      } catch (_) {
        failed++;
      }
    }

    return PostSyncResult(uploaded: uploaded, failed: failed);
  }
}
