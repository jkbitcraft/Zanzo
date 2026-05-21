import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../shared/connectivity/app_connectivity.dart';
import 'offline_post_queue.dart';
import 'posts_repository.dart';

/// Uploads notes that were saved locally while offline.
class PostSyncService {
  PostSyncService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Returns how many queued notes were uploaded successfully.
  Future<int> flushPendingQueue() async {
    if (!await AppConnectivity.isOnline()) return 0;

    final user = _auth.currentUser;
    if (user == null) return 0;

    final pending = await OfflinePostQueue.listForUser(user.uid);
    if (pending.isEmpty) return 0;

    final repo = PostsRepository(_firestore);
    var uploaded = 0;

    for (final item in pending) {
      if (item.userId != user.uid) continue;
      try {
        await repo.uploadPendingPost(item);
        await OfflinePostQueue.remove(item.postId);
        uploaded++;
      } catch (_) {
        // Keep in queue for the next reconnect attempt.
      }
    }

    return uploaded;
  }
}
