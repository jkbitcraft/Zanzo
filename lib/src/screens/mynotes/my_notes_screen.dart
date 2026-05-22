// List of notes you created: edit, delete, expiry countdown, and offline queue.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/posts/data/offline_post_queue.dart';
import '../../features/posts/data/posts_repository.dart';
import '../../features/posts/domain/pending_post.dart';
import '../../features/posts/domain/post.dart';
import '../../shared/errors/user_facing_error.dart';
import '../../shared/widgets/image_popup.dart';
import '../auth/sign_in_sheet.dart';
import '../create/create_note_screen.dart' show kNoteMaxLength;

class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({
    super.key,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth,
        _firestore = firestore;

  /// For tests only; normally uses real sign-in.
  final FirebaseAuth? _auth;

  /// For tests only; normally uses the real database.
  final FirebaseFirestore? _firestore;

  @override
  Widget build(BuildContext context) {
    final auth = _auth ?? FirebaseAuth.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('My notes')),
      body: StreamBuilder<User?>(
        stream: auth.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user == null) {
            return const _MyNotesRequiresAuth();
          }
          final firestore = _firestore ?? FirebaseFirestore.instance;
          return _MyNotesList(user: user, firestore: firestore);
        },
      ),
    );
  }
}

class _MyNotesRequiresAuth extends StatelessWidget {
  const _MyNotesRequiresAuth();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Sign in to view notes you have dropped.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => const SignInSheet(),
                );
              },
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyNotesList extends StatefulWidget {
  const _MyNotesList({required this.user, required this.firestore});

  final User user;
  final FirebaseFirestore firestore;

  @override
  State<_MyNotesList> createState() => _MyNotesListState();
}

class _MyNotesListState extends State<_MyNotesList> {
  late final PostsRepository _repo = PostsRepository(widget.firestore);

  /// Hide a card right after delete; show again if the server says it failed.
  final Set<String> _optimisticallyDeleted = {};

  /// Show edited text right away until the live list matches the server.
  final Map<String, Post> _optimisticEdits = {};

  /// Tick every second so expiry countdown text updates on screen.
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _syncOptimisticStateWithStream(List<Post> streamPosts) {
    final ids = streamPosts.map((p) => p.postId).toSet();
    var dirty = false;

    final goneDeletes =
        _optimisticallyDeleted.where((id) => !ids.contains(id)).toList();
    if (goneDeletes.isNotEmpty) {
      _optimisticallyDeleted.removeAll(goneDeletes);
      dirty = true;
    }

    final syncedEdits = <String>[];
    for (final entry in _optimisticEdits.entries) {
      if (!ids.contains(entry.key)) {
        syncedEdits.add(entry.key);
        continue;
      }
      final remote = streamPosts.firstWhere((p) => p.postId == entry.key);
      if (remote.content == entry.value.content &&
          (remote.locationLabel ?? '') == (entry.value.locationLabel ?? '')) {
        syncedEdits.add(entry.key);
      }
    }
    if (syncedEdits.isNotEmpty) {
      for (final id in syncedEdits) {
        _optimisticEdits.remove(id);
      }
      dirty = true;
    }

    if (dirty) setState(() {});
  }

  List<Post> _visiblePosts(List<Post> streamPosts) {
    return streamPosts
        .where((p) => !_optimisticallyDeleted.contains(p.postId))
        .map((p) => _optimisticEdits[p.postId] ?? p)
        .toList();
  }

  // Show new text on the card first; undo if the server update fails.
  Future<void> _handleEdit(Post post) async {
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditNoteSheet(post: post),
    );
    if (result == null) return;

    final optimistic = Post(
      postId: post.postId,
      userId: post.userId,
      content: result.content,
      locationLabel: result.locationLabel,
      coordinates: post.coordinates,
      createdAt: post.createdAt,
      expiresAt: post.expiresAt,
      isDeleted: post.isDeleted,
      mediaUrl: post.mediaUrl,
      editedAt: DateTime.now(),
    );
    setState(() => _optimisticEdits[post.postId] = optimistic);

    try {
      await _repo.updatePost(
        postId: post.postId,
        content: result.content,
        locationLabel: result.locationLabel,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _optimisticEdits.remove(post.postId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: ${userFacingErrorMessage(e)}')),
      );
    }
  }

  // Hide the card after confirm; bring it back if delete fails on the server.
  Future<void> _handleDelete(Post post) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete this note?'),
        content: const Text(
          'It will be hidden from the map immediately. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _optimisticallyDeleted.add(post.postId));

    try {
      await _repo.softDeletePost(post.postId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _optimisticallyDeleted.remove(post.postId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: ${userFacingErrorMessage(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Post>>(
      stream: _repo.watchUserPosts(widget.user.uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                userFacingErrorMessage(snap.error!),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final streamPosts = snap.data!;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _syncOptimisticStateWithStream(streamPosts);
        });
        final posts = _visiblePosts(streamPosts);

        return FutureBuilder<List<PendingPost>>(
          future: OfflinePostQueue.listForUser(widget.user.uid),
          builder: (context, pendingSnap) {
            final pending = pendingSnap.data ?? const [];

            if (posts.isEmpty && pending.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'You have not dropped any notes yet.\nNotes you create will appear here.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: pending.length + posts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (i < pending.length) {
                  return _PendingNoteCard(pending: pending[i]);
                }
                final post = posts[i - pending.length];
                return _MyNoteCard(
                  post: post,
                  onEdit: () => _handleEdit(post),
                  onDelete: () => _handleDelete(post),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _PendingNoteCard extends StatelessWidget {
  const _PendingNoteCard({required this.pending});

  final PendingPost pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 18,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  'Waiting to upload',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(pending.content, style: theme.textTheme.bodyLarge),
            if (pending.locationLabel != null &&
                pending.locationLabel!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                pending.locationLabel!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Will upload when you are back online. Edit and delete are '
              'available after upload in My Notes.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyNoteCard extends StatelessWidget {
  const _MyNoteCard({
    required this.post,
    required this.onEdit,
    required this.onDelete,
  });

  final Post post;
  final Future<void> Function() onEdit;
  final Future<void> Function() onDelete;

  String _formatRemaining(Duration d) {
    if (d.isNegative || d == Duration.zero) return 'Expired';
    final days = d.inDays;
    final h = d.inHours.remainder(24);
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (days > 0) return '${days}d ${h}h left';
    if (d.inHours > 0) return '${d.inHours}h ${m}m left';
    if (m > 0) return '${m}m ${s}s left';
    return '${s}s left';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final remaining = post.expiresAt.difference(now);
    final expired = post.isExpired();
    final canEdit =
        !expired && PostsRepository.isWithinEditWindow(post, now: now);
    final editWindowLeft =
        PostsRepository.editWindow - now.difference(post.createdAt);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: expired
                        ? theme.colorScheme.errorContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        expired ? Icons.lock_clock : Icons.timer_outlined,
                        size: 14,
                        color: expired
                            ? theme.colorScheme.onErrorContainer
                            : theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatRemaining(remaining),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: expired
                              ? theme.colorScheme.onErrorContainer
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (post.editedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      'edited',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                if (post.mediaUrl != null && post.mediaUrl!.isNotEmpty)
                  NoteImageBadge(imageUrl: post.mediaUrl!),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              post.content,
              style: theme.textTheme.bodyMedium,
            ),
            if (post.locationLabel != null && post.locationLabel!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 14,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      post.locationLabel!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (canEdit)
                  Text(
                    'Editable for ${editWindowLeft.inMinutes}m ${editWindowLeft.inSeconds.remainder(60)}s',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  )
                else if (!expired)
                  Text(
                    'Edit window closed',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                const Spacer(),
                TextButton.icon(
                  onPressed: canEdit ? onEdit : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditResult {
  const _EditResult({required this.content, required this.locationLabel});

  final String content;
  final String? locationLabel;
}

class _EditNoteSheet extends StatefulWidget {
  const _EditNoteSheet({required this.post});

  final Post post;

  @override
  State<_EditNoteSheet> createState() => _EditNoteSheetState();
}

class _EditNoteSheetState extends State<_EditNoteSheet> {
  late final TextEditingController _content;
  late final TextEditingController _label;
  String? _error;

  @override
  void initState() {
    super.initState();
    _content = TextEditingController(text: widget.post.content);
    _label = TextEditingController(text: widget.post.locationLabel ?? '');
  }

  @override
  void dispose() {
    _content.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit note',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _content,
                maxLines: 5,
                minLines: 3,
                maxLength: kNoteMaxLength,
                decoration: const InputDecoration(
                  labelText: 'Your note',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ListenableBuilder(
                    listenable: _content,
                    builder: (context, _) {
                      final len = _content.text.characters.length;
                      return Text(
                        '$len/$kNoteMaxLength',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: len >= kNoteMaxLength
                                  ? Theme.of(context).colorScheme.error
                                  : Theme.of(context).colorScheme.outline,
                            ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _label,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final text = _content.text.trim();
                        if (text.isEmpty) {
                          setState(() => _error = 'Please write something.');
                          return;
                        }
                        final label = _label.text.trim();
                        Navigator.pop(
                          context,
                          _EditResult(
                            content: text,
                            locationLabel:
                                label.isEmpty ? null : label,
                          ),
                        );
                      },
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
