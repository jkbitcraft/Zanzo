import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/posts/data/posts_repository.dart';
import '../../features/posts/domain/post.dart';
import '../../shared/widgets/image_popup.dart';
import '../auth/sign_in_sheet.dart';

class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My notes')),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user == null) {
            return const _MyNotesRequiresAuth();
          }
          return _MyNotesList(user: user);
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
  const _MyNotesList({required this.user});

  final User user;

  @override
  State<_MyNotesList> createState() => _MyNotesListState();
}

class _MyNotesListState extends State<_MyNotesList> {
  final _repo = PostsRepository(FirebaseFirestore.instance);

  /// Drives the per-second countdown rebuild without reissuing Firestore reads.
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
                snap.error.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final posts = snap.data!;
        if (posts.isEmpty) {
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
          itemCount: posts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            return _MyNoteCard(post: posts[i]);
          },
        );
      },
    );
  }
}

class _MyNoteCard extends StatelessWidget {
  const _MyNoteCard({required this.post});

  final Post post;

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
    final expired = post.isExpired;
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
                  onPressed: canEdit
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Editing coming soon.'),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Deleting coming soon.'),
                      ),
                    );
                  },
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
