import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:path_provider/path_provider.dart';

import '../settings/app_settings.dart';

/// Shared map-tile provider with policy-friendly defaults.
///
/// Originally written for OSM's own `tile.openstreetmap.org` (see the OSMF
/// Tile Usage Policy: https://operations.osmfoundation.org/policies/tiles/),
/// but we now use **CARTO** raster tiles (Voyager in light mode, `dark_all`
/// in dark mode) instead — CARTO serves OSM-derived tiles for free with no
/// API key, and the same hygiene (identifiable User-Agent + persistent cache)
/// is good practice everywhere.
///
/// Centralises:
///   * a distinct, contactable `User-Agent`,
///   * a long-lived on-disk tile cache that respects HTTP cache headers
///     (so we don't re-download tiles users have already seen),
///   * a single tile-provider instance reused across rebuilds.
/// CARTO basemap URL for [flutter_map]'s [TileLayer].
String cartoBasemapUrlTemplate({
  required AppSettings settings,
  required Brightness platformBrightness,
}) {
  final useDark = settings.resolveUseDarkMap(platformBrightness);
  final style = useDark ? 'dark_all' : 'voyager';
  return 'https://{s}.basemaps.cartocdn.com/rastertiles/$style/{z}/{x}/{y}.png';
}

class OsmTileCache {
  OsmTileCache._();

  /// Identifies this app to OSM. Bump the version string on every release so
  /// admins can correlate traffic with a specific build, and keep the contact
  /// stable so they can reach us if there's ever a problem.
  ///
  /// Format follows the policy's recommended pattern:
  ///   `<app>/<version> (+<contact>)`.
  static const String userAgent =
      'Zanzo/1.0.0 (+mailto:junhoekok1996@gmail.com)';

  /// How long a tile may remain in the cache before we revalidate it. The
  /// policy requires *at least* 7 days when caching headers cannot be read;
  /// 30 days is well within the policy and dramatically cuts traffic.
  static const Duration _maxStale = Duration(days: 30);

  static TileProvider? _provider;

  /// Build (or rebuild) the cached tile provider. Must be awaited from
  /// `main()` before `runApp()` so the home screen can grab it synchronously.
  static Future<void> init() async {
    final cacheDir = await _resolveCacheDir();

    final dio = Dio(
      BaseOptions(
        // OSM doesn't enforce a timeout, but we don't want a hung tile request
        // to wedge the map for the whole user session.
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {
          // The policy explicitly forbids relying on a library-default UA;
          // we must identify ourselves so admins can contact us.
          'User-Agent': userAgent,
        },
      ),
    );

    _provider = CachedTileProvider(
      maxStale: _maxStale,
      store: FileCacheStore(cacheDir.path),
      // Dio carries our compliant User-Agent; flutter_map_cache reuses it for
      // every tile request and respects HTTP caching headers from the OSM
      // server (Cache-Control / Expires / ETag) on top of [maxStale].
      dio: dio,
    );
  }

  /// The shared tile provider. Throws if [init] hasn't been awaited yet —
  /// prefer that loud failure over silently falling back to an unidentified
  /// network provider that might get the project blocked.
  static TileProvider get provider {
    final p = _provider;
    if (p == null) {
      throw StateError(
        'OsmTileCache.init() must be awaited from main() before any '
        'FlutterMap is built.',
      );
    }
    return p;
  }

  static Future<Directory> _resolveCacheDir() async {
    // `getApplicationCacheDirectory` is the OS-blessed location for files the
    // OS may purge under storage pressure — exactly the right semantics for a
    // tile cache. Falls back to the support directory on platforms where the
    // cache directory is unavailable.
    Directory base;
    try {
      base = await getApplicationCacheDirectory();
    } catch (_) {
      base = await getApplicationSupportDirectory();
    }
    final dir = Directory('${base.path}${Platform.pathSeparator}osm_tiles');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    if (kDebugMode) {
      debugPrint('[OsmTileCache] cache dir: ${dir.path}');
    }
    return dir;
  }
}
