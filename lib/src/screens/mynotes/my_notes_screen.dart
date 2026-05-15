import 'package:flutter/material.dart';

class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({super.key});

  static const List<_NoteSample> _samples = <_NoteSample>[
    _NoteSample(
      content:
          'Saw a guy ride past on a unicycle holding a coffee. Tip of the hat to you, sir.',
      locationLabel: 'Near the library lawn',
      remaining: '6d 23h left',
      editable: true,
      edited: false,
      expired: false,
    ),
    _NoteSample(
      content:
          'If you find a single AirPod under bench 4 — it\'s mine. No reward, just karma.',
      locationLabel: 'Eastern Avenue',
      remaining: '4d 2h left',
      editable: false,
      edited: true,
      expired: false,
    ),
    _NoteSample(
      content: 'Free lemon scones at the gardens stand, gone in an hour.',
      locationLabel: null,
      remaining: 'Expired',
      editable: false,
      edited: false,
      expired: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My notes')),
      body: _samples.isEmpty
          ? const _MyNotesEmpty()
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _samples.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _MyNoteCard(sample: _samples[i]),
            ),
    );
  }
}

class _MyNotesEmpty extends StatelessWidget {
  const _MyNotesEmpty();

  @override
  Widget build(BuildContext context) {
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
}

class _NoteSample {
  const _NoteSample({
    required this.content,
    required this.locationLabel,
    required this.remaining,
    required this.editable,
    required this.edited,
    required this.expired,
  });

  final String content;
  final String? locationLabel;
  final String remaining;
  final bool editable;
  final bool edited;
  final bool expired;
}

class _MyNoteCard extends StatelessWidget {
  const _MyNoteCard({required this.sample});

  final _NoteSample sample;

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                    color: sample.expired
                        ? theme.colorScheme.errorContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sample.expired
                            ? Icons.lock_clock
                            : Icons.timer_outlined,
                        size: 14,
                        color: sample.expired
                            ? theme.colorScheme.onErrorContainer
                            : theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        sample.remaining,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: sample.expired
                              ? theme.colorScheme.onErrorContainer
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (sample.edited)
                  Text(
                    'edited',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(sample.content, style: theme.textTheme.bodyMedium),
            if (sample.locationLabel != null &&
                sample.locationLabel!.isNotEmpty) ...[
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
                      sample.locationLabel!,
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
                if (sample.editable)
                  Text(
                    'Editable for 8m 12s',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  )
                else if (!sample.expired)
                  Text(
                    'Edit window closed',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                const Spacer(),
                TextButton.icon(
                  onPressed: sample.editable
                      ? () => _showSnack(context, 'Editing coming soon.')
                      : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _showSnack(context, 'Deleting coming soon.'),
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
