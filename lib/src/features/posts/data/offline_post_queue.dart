// Save notes on the device when offline; sync later when back online.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/pending_post.dart';
import 'offline_post_queue_io.dart'
    if (dart.library.html) 'offline_post_queue_stub.dart';

/// Persists notes created offline until [PostSyncService] uploads them.
class OfflinePostQueue {
  OfflinePostQueue._();

  static const _prefsKey = 'zanzo_pending_posts_v1';

  static Future<List<PendingPost>> listForUser(String userId) async {
    final all = await _loadAll();
    return all.where((p) => p.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  static Future<int> pendingCountForUser(String userId) async {
    final list = await listForUser(userId);
    return list.length;
  }

  static Future<void> enqueue({
    required PendingPost post,
    XFile? image,
  }) async {
    PendingPost stored = post;
    if (image != null && !kIsWeb) {
      final path = await _persistImage(post.postId, image);
      stored = PendingPost(
        postId: post.postId,
        userId: post.userId,
        content: post.content,
        locationLabel: post.locationLabel,
        latitude: post.latitude,
        longitude: post.longitude,
        createdAt: post.createdAt,
        expiresAt: post.expiresAt,
        localImagePath: path,
      );
    }

    final all = await _loadAll();
    all.removeWhere((p) => p.postId == stored.postId);
    all.add(stored);
    await _saveAll(all);
  }

  static Future<void> remove(String postId) async {
    final all = await _loadAll();
    final removed =
        all.where((p) => p.postId == postId).toList(growable: false);
    all.removeWhere((p) => p.postId == postId);
    await _saveAll(all);
    for (final p in removed) {
      if (p.localImagePath != null) {
        await deletePendingImageFile(p.localImagePath!);
      }
    }
  }

  static Future<String?> _persistImage(String postId, XFile image) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final destPath = '${dir.path}/pending_media/$postId.jpg';
      final source = image.path;
      if (source.isEmpty) return null;
      await copyPendingImageFile(source, destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  static Future<List<PendingPost>> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PendingPost.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveAll(List<PendingPost> posts) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(posts.map((p) => p.toJson()).toList());
    await prefs.setString(_prefsKey, encoded);
  }
}
