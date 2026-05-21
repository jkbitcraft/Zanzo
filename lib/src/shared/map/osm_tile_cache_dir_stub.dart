import 'dart:io';

/// Stub — web uses [NetworkTileProvider] and never calls this.
Future<Directory> resolveOsmTileCacheDir() {
  throw UnsupportedError('OSM tile file cache is not used on web.');
}
