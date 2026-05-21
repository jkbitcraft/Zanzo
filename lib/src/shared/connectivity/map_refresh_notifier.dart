import 'package:flutter/foundation.dart';

/// Signals [HomeScreen] to reload nearby posts (e.g. after offline sync).
class MapRefreshNotifier {
  MapRefreshNotifier._();

  static final MapRefreshNotifier instance = MapRefreshNotifier._();

  final ValueNotifier<int> _generation = ValueNotifier(0);

  ValueListenable<int> get generation => _generation;

  void requestRefresh() {
    _generation.value++;
  }
}
