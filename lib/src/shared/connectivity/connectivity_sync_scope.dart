// Wraps the app: when network returns, upload offline notes and refresh the map.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/posts/data/post_sync_service.dart';
import 'app_connectivity.dart';
import 'map_refresh_notifier.dart';

/// Listens for connectivity and uploads offline note queues when back online.
class ConnectivitySyncScope extends StatefulWidget {
  const ConnectivitySyncScope({super.key, required this.child});

  final Widget child;

  @override
  State<ConnectivitySyncScope> createState() => _ConnectivitySyncScopeState();
}

class _ConnectivitySyncScopeState extends State<ConnectivitySyncScope> {
  final _sync = PostSyncService();
  StreamSubscription<bool>? _onlineSub;

  @override
  void initState() {
    super.initState();
    _onlineSub = AppConnectivity.watchOnline().listen((online) {
      if (online) unawaited(_flush(showFeedback: true));
    });
    unawaited(_flush(showFeedback: false));
  }

  @override
  void dispose() {
    _onlineSub?.cancel();
    super.dispose();
  }

  Future<void> _flush({required bool showFeedback}) async {
    final result = await _sync.flushPendingQueue();
    if (!mounted || !result.hadWork) return;

    if (result.uploaded > 0) {
      MapRefreshNotifier.instance.requestRefresh();
    }

    if (!showFeedback) return;

    final messenger = ScaffoldMessenger.of(context);
    if (result.uploaded > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.uploaded == 1
                ? '1 offline note uploaded. Map refreshed.'
                : '${result.uploaded} offline notes uploaded. Map refreshed.',
          ),
        ),
      );
    }
    if (result.failed > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.failed == 1
                ? '1 note could not upload yet. Will retry when online.'
                : '${result.failed} notes could not upload yet. Will retry when online.',
          ),
          backgroundColor: Theme.of(context).colorScheme.errorContainer,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
