// Tells the map screen to reload pins after offline notes finish uploading.

import 'package:flutter/foundation.dart';

/// Bump this when the map should fetch nearby notes again.
class MapRefreshNotifier {
  MapRefreshNotifier._();

  static final MapRefreshNotifier instance = MapRefreshNotifier._();

  final ValueNotifier<int> _generation = ValueNotifier(0);

  ValueListenable<int> get generation => _generation;

  void requestRefresh() {
    _generation.value++;
  }
}
