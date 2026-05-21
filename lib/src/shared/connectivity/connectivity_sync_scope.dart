import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/posts/data/post_sync_service.dart';
import 'app_connectivity.dart';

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
      if (online) unawaited(_flush(showSnackBar: true));
    });
    unawaited(_flush(showSnackBar: false));
  }

  @override
  void dispose() {
    _onlineSub?.cancel();
    super.dispose();
  }

  Future<void> _flush({required bool showSnackBar}) async {
    final count = await _sync.flushPendingQueue();
    if (!mounted || count == 0 || !showSnackBar) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count == 1
              ? '1 offline note uploaded.'
              : '$count offline notes uploaded.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
