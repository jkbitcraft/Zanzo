import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Resolves (and creates) the on-disk OSM tile cache directory.
Future<Directory> resolveOsmTileCacheDir() async {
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
