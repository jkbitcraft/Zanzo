import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../features/posts/data/posts_repository.dart';
import '../../shared/geo/location_service.dart';
import '../auth/sign_in_sheet.dart';

/// Hard cap for note text length, surfaced in the UI as a `0/100` counter.
const int kNoteMaxLength = 100;

class CreateNoteScreen extends StatelessWidget {
  const CreateNoteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create note')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                final user = snapshot.data;
                return user == null
                    ? const _CreateRequiresAuth()
                    : _CreateComposer(user: user);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateRequiresAuth extends StatelessWidget {
  const _CreateRequiresAuth();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'You can browse notes without an account.\n\nTo post a note, please sign in.',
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
            child: const Text('Sign in to post'),
          ),
        ],
      ),
    );
  }
}

class _CreateComposer extends StatefulWidget {
  const _CreateComposer({required this.user});

  final User user;

  @override
  State<_CreateComposer> createState() => _CreateComposerState();
}

class _CreateComposerState extends State<_CreateComposer> {
  final _content = TextEditingController();
  final _label = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _content.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please write something.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final pos = await LocationService.getCurrentOrThrow(
        purpose: 'drop a note',
      );
      final now = DateTime.now();
      final postId = const Uuid().v4();
      final expiresAt = now.add(PostsRepository.noteLifetime);

      await FirebaseFirestore.instance.collection('posts').doc(postId).set({
        'postId': postId,
        'userId': widget.user.uid,
        'content': text,
        'locationLabel':
            _label.text.trim().isEmpty ? null : _label.text.trim(),
        'coordinates': GeoPoint(pos.latitude, pos.longitude),
        'mediaUrl': null,
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'editedAt': null,
        'isDeleted': false,
      });

      if (!mounted) return;
      _content.clear();
      _label.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note dropped.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.bolt_outlined,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Drop a note pinned to your location.\nIt expires in 7 days.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _content,
            maxLines: 5,
            minLines: 3,
            enabled: !_busy,
            maxLength: kNoteMaxLength,
            decoration: const InputDecoration(
              labelText: 'Your note',
              hintText: 'Write an anonymous confession or compliment…',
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
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: len >= kNoteMaxLength
                          ? theme.colorScheme.error
                          : theme.colorScheme.outline,
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _label,
            enabled: !_busy,
            decoration: const InputDecoration(
              labelText: 'Description (optional)',
              hintText: 'e.g., Under the big tree',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _showSnack('Photos coming soon.'),
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add photo'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(_busy ? 'Dropping…' : 'Drop note'),
          ),
          const SizedBox(height: 12),
          Text(
            'Signed in as ${widget.user.email ?? widget.user.uid}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
