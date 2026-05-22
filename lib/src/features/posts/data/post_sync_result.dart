// Counts how many offline notes uploaded successfully or failed.

/// Outcome of uploading locally queued notes to Firestore.
class PostSyncResult {
  const PostSyncResult({required this.uploaded, required this.failed});

  final int uploaded;
  final int failed;

  bool get hadWork => uploaded > 0 || failed > 0;
}
