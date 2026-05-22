// Drop a new note at your GPS: text, optional photo, sign-in, and offline queue.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../firebase_options.dart';
import '../../features/posts/data/offline_post_queue.dart';
import '../../features/posts/data/posts_repository.dart';
import '../../features/posts/domain/pending_post.dart';
import '../../shared/connectivity/app_connectivity.dart';
import '../../shared/firebase/xfile_upload.dart';
import '../../shared/geo/location_service.dart';
import '../../shared/errors/user_facing_error.dart';
import '../../shared/widgets/xfile_preview.dart';
import '../auth/sign_in_sheet.dart';

/// Maximum characters in a note (shown as 0/100 in the form).
const int kNoteMaxLength = 100;

class CreateNoteScreen extends StatelessWidget {
  const CreateNoteScreen({
    super.key,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    Future<bool> Function()? checkOnline,
  })  : _auth = auth,
        _firestore = firestore,
        _checkOnline = checkOnline;

  /// For tests only; normally uses real sign-in.
  final FirebaseAuth? _auth;

  /// For tests only; normally uses the real database when saving.
  final FirebaseFirestore? _firestore;

  final Future<bool> Function()? _checkOnline;

  @override
  Widget build(BuildContext context) {
    final auth = _auth ?? FirebaseAuth.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Create note')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: StreamBuilder<User?>(
              stream: auth.authStateChanges(),
              builder: (context, snapshot) {
                final user = snapshot.data;
                return user == null
                    ? const _CreateRequiresAuth()
                    : _CreateComposer(
                        user: user,
                        firestore: _firestore,
                        checkOnline: _checkOnline,
                      );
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
  const _CreateComposer({
    required this.user,
    this.firestore,
    this.checkOnline,
  });

  final User user;
  final FirebaseFirestore? firestore;
  final Future<bool> Function()? checkOnline;

  @override
  State<_CreateComposer> createState() => _CreateComposerState();
}

class _CreateComposerState extends State<_CreateComposer> {
  final _content = TextEditingController();
  final _label = TextEditingController();

  XFile? _image;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take a photo'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(kIsWeb ? 'Choose a photo' : 'Choose from gallery'),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (source == null) return;

    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (!mounted) return;
    setState(() => _image = file);
  }

  void _removePhoto() {
    setState(() => _image = null);
  }

  Future<String> _uploadImage({
    required String postId,
    required XFile file,
  }) async {
    // Resolve the Storage instance against an explicit `gs://` bucket URL
    // derived from the project's FirebaseOptions. This avoids a class of
    // `[firebase_storage/object-not-found]` failures on projects that use the
    // newer `<project>.firebasestorage.app` bucket naming where the default
    // app instance can otherwise resolve to a non-existent
    // `<project>.appspot.com` bucket on some Android SDK builds.
    final bucket = DefaultFirebaseOptions.currentPlatform.storageBucket;
    if (bucket == null || bucket.isEmpty) {
      throw StateError(
        'Photo upload failed: no Storage bucket is configured in '
        'firebase_options.dart. Re-run `flutterfire configure`.',
      );
    }
    final storage = FirebaseStorage.instanceFor(bucket: 'gs://$bucket');
    final ref = storage.ref('post_media/${widget.user.uid}/$postId.jpg');

    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {
        'postId': postId,
        'ownerUid': widget.user.uid,
      },
    );

    // Use the upload task's snapshot ref for getDownloadURL — more reliable
    // than re-using the original ref against some Storage SDK versions.
    final snapshot = await uploadXFileToRef(ref, file, metadata);
    return await snapshot.ref.getDownloadURL();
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
      final label = _label.text.trim().isEmpty ? null : _label.text.trim();
      final checkOnline = widget.checkOnline ?? AppConnectivity.isOnline;
      final online = await checkOnline();

      if (!online) {
        await OfflinePostQueue.enqueue(
          post: PendingPost(
            postId: postId,
            userId: widget.user.uid,
            content: text,
            locationLabel: label,
            latitude: pos.latitude,
            longitude: pos.longitude,
            createdAt: now,
            expiresAt: expiresAt,
          ),
          image: _image,
        );
        if (!mounted) return;
        _content.clear();
        _label.clear();
        setState(() => _image = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Saved on this device. It will upload when you are back online.',
            ),
          ),
        );
        return;
      }

      final repo = PostsRepository(
        widget.firestore ?? FirebaseFirestore.instance,
      );
      String? mediaUrl;
      final img = _image;
      if (img != null) {
        mediaUrl = await _uploadImage(postId: postId, file: img);
      }

      await repo.createPost(
        postId: postId,
        userId: widget.user.uid,
        content: text,
        coordinates: GeoPoint(pos.latitude, pos.longitude),
        createdAt: now,
        expiresAt: expiresAt,
        locationLabel: label,
        mediaUrl: mediaUrl,
      );

      if (!mounted) return;
      _content.clear();
      _label.clear();
      setState(() => _image = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note dropped.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userFacingErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(_image == null ? 'Add photo' : 'Change photo'),
                ),
              ),
              if (_image != null) ...[
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: _busy ? null : _removePhoto,
                  tooltip: 'Remove photo',
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          if (_image != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: XFilePreview(file: _image!, fit: BoxFit.cover),
              ),
            ),
          ],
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

