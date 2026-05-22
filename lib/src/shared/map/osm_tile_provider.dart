import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import '../settings/app_settings.dart';

// File-backed cache is mobile/desktop only.
import 'osm_tile_cache_dir_io.dart'
    if (dart.library.html) 'osm_tile_cache_dir_stub.dart';

/// Map background tiles (CARTO light/dark), cached on disk with a clear app name.
/// CARTO basemap URL for the map widget.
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
  /// 30 days is well within the policy and on-disk builds only.
  static const Duration _maxStale = Duration(days: 30);

  static TileProvider? _provider;

  static Dio _dio() => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          headers: const {'User-Agent': userAgent},
        ),
      );

  /// In-memory/network tiles only — for widget tests (no `path_provider` plugin).
  @visibleForTesting
  static Future<void> initForTest() async {
    _provider = NetworkTileProvider(
      headers: <String, String>{'User-Agent': userAgent},
    );
  }

  /// Build (or rebuild) the cached tile provider. Must be awaited from
  /// `main()` before `runApp()` so the home screen can grab it synchronously.
  static Future<void> init() async {
    if (kIsWeb) {
      // Web has no `dart:io` / file cache; use in-memory HTTP tile fetches.
      _provider = NetworkTileProvider(
        headers: <String, String>{'User-Agent': userAgent},
      );
      return;
    }

    final cacheDir = await resolveOsmTileCacheDir();
    final dio = _dio();

    _provider = CachedTileProvider(
      maxStale: _maxStale,
      store: FileCacheStore(cacheDir.path),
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
}
