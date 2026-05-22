// Map tab: show nearby notes as pins, unlock within 100 m, cluster close pins.

import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;

import '../../features/posts/data/posts_repository.dart';
import '../../features/posts/domain/post.dart';
import '../../shared/connectivity/app_connectivity.dart';
import '../../shared/connectivity/map_refresh_notifier.dart';
import '../../shared/geo/geo_utils.dart';
import '../../shared/geo/location_access_exception.dart';
import '../../shared/geo/location_service.dart';
import '../../shared/map/osm_tile_provider.dart';
import '../../shared/settings/app_settings.dart';
import '../../shared/errors/user_facing_error.dart';
import '../../shared/widgets/image_popup.dart';
import '../../shared/widgets/map_requirement_blocker.dart';

/// Fake GPS for tests so we do not call the real location plugin.
typedef HomeScreenPositionOverride = Future<Position> Function();

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    PostsRepository? postsRepository,
    HomeScreenPositionOverride? fetchPosition,
    Future<bool> Function()? checkOnline,
    Stream<bool>? watchOnline,
  })  : _postsRepository = postsRepository,
        _fetchPosition = fetchPosition,
        _checkOnline = checkOnline,
        _watchOnline = watchOnline;

  /// For tests only; normally uses the real database.
  final PostsRepository? _postsRepository;

  /// For tests only; normally uses [LocationService].
  final HomeScreenPositionOverride? _fetchPosition;

  /// For tests only; normally checks if the device is online.
  final Future<bool> Function()? _checkOnline;

  /// For tests only; normally listens for online/offline changes.
  final Stream<bool>? _watchOnline;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// --- Map screen state: location, online status, pins, and bottom sheets ---

class _HomeScreenState extends State<HomeScreen> {
  late final PostsRepository _repo =
      widget._postsRepository ?? PostsRepository(FirebaseFirestore.instance);

  static const double _kInitialZoom = 17.5;

  /// You must be this close (metres) to open a note.
  static const double _kUnlockMeters = 100;

  /// Pins closer than this (metres) open in one list together.
  static const double _kClusterMeters = 5;

  final _mapController = MapController();

  Position? _position;
  bool _loading = true;
  String? _error;
  bool _isOnline = true;
  bool _locationBlocked = false;

  StreamSubscription<bool>? _onlineSub;
  StreamSubscription<List<Post>>? _postsSub;
  Timer? _postsDebounce;
  VoidCallback? _mapRefreshListener;
  late final Future<bool> Function() _resolveCheckOnline;
  late final Stream<bool> _resolveWatchOnline;

  List<Post> _nearbyPosts = const [];
  bool _showingDemos = false;

  static const String _offlineTitle = 'You are offline';
  static const String _offlineMessage =
      'We require an internet connection for this app to work.';
  static const String _locationTitle =
      'You have not allowed location services';
  static const String _locationMessage =
      'We require location services for this app to work.';

  @override
  void initState() {
    super.initState();
    _resolveCheckOnline = widget._checkOnline ?? AppConnectivity.isOnline;
    _resolveWatchOnline = widget._watchOnline ?? AppConnectivity.watchOnline();
    _onlineSub = _resolveWatchOnline.listen(
      (online) {
        if (!mounted) return;
        final wasOffline = !_isOnline;
        setState(() => _isOnline = online);
        if (wasOffline && online) {
          unawaited(_refreshSnapshotAndPosts());
        }
      },
      onError: (_, _) {
        if (!mounted) return;
        setState(() => _isOnline = true);
      },
    );
    _mapRefreshListener = () {
      if (!mounted || !_isOnline || _locationBlocked) return;
      unawaited(_refreshSnapshotAndPosts());
    };
    MapRefreshNotifier.instance.generation.addListener(_mapRefreshListener!);
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _onlineSub?.cancel();
    _postsSub?.cancel();
    _postsDebounce?.cancel();
    if (_mapRefreshListener != null) {
      MapRefreshNotifier.instance.generation.removeListener(_mapRefreshListener!);
    }
    super.dispose();
  }

  // First load: check network, then GPS and nearby notes.
  Future<void> _bootstrap() async {
    final online = await _resolveCheckOnline();
    if (!mounted) return;
    setState(() => _isOnline = online);
    if (online) {
      await _refreshSnapshotAndPosts();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<Position> _resolvePosition() {
    final override = widget._fetchPosition;
    if (override != null) return override();
    return LocationService.getCurrentOrThrow(purpose: 'view nearby notes');
  }

  Future<void> _refreshSnapshotAndPosts() async {
    setState(() {
      _loading = true;
      _error = null;
      _locationBlocked = false;
    });

    final online = await _resolveCheckOnline();
    if (!mounted) return;
    if (!online) {
      setState(() {
        _isOnline = false;
        _loading = false;
      });
      return;
    }
    setState(() => _isOnline = true);

    try {
      final pos = await _resolvePosition();
      if (!mounted) return;
      final recenter = _position != null;
      setState(() => _position = pos);
      _listenNearbyPosts(pos, recenter: recenter);
    } on LocationAccessException {
      if (!mounted) return;
      setState(() {
        _locationBlocked = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      _postsSub?.cancel();
      setState(() {
        _error = userFacingErrorMessage(e);
        _loading = false;
      });
    }
  }

  // Live list of notes near the user; debounced so the map does not flicker.
  void _listenNearbyPosts(Position pos, {required bool recenter}) {
    _postsSub?.cancel();
    _postsDebounce?.cancel();

    var firstEvent = true;
    _postsSub = _repo
        .watchNearbyPosts(
          centerLat: pos.latitude,
          centerLon: pos.longitude,
          radiusMeters: 100,
          maxRandom: 20,
        )
        .listen(
      (posts) {
        if (!mounted) return;

        void apply() {
          final isEmpty = posts.isEmpty;
          setState(() {
            _nearbyPosts = isEmpty ? _buildDemoPosts(pos) : posts;
            _showingDemos = isEmpty;
            _loading = false;
            _error = null;
          });
        }

        if (firstEvent) {
          firstEvent = false;
          apply();
          return;
        }

        _postsDebounce?.cancel();
        _postsDebounce = Timer(const Duration(milliseconds: 300), apply);
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _error = userFacingErrorMessage(e);
          _loading = false;
        });
      },
    );

    if (recenter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(
          ll.LatLng(pos.latitude, pos.longitude),
          _kInitialZoom,
        );
      });
    }
  }

  static const _demoPhrases = <String>[
    'honey tastes spicy',
    'the pigeons here know my schedule',
    'pretty sure that bench is judging me',
    'the vending machine said thanks',
    'my shadow left without me today',
    'clouds are just sky cotton',
    'a squirrel waved. i waved back',
    'mondays feel illegal here',
    'i forgot how to blink for a sec',
    'the streetlight winked at me',
    'someone buttered my windshield',
    'time moves slower near ducks',
    'i invented walking yesterday',
    'this spot smells like nostalgia',
  ];

  static const _kAnchorDemoPhrase = 'its okay if no one loves you';

  List<Post> _buildDemoPosts(Position pos) {
    final rand = math.Random();
    final shuffled = List<String>.of(_demoPhrases)..shuffle(rand);
    final contents = <String>[
      _kAnchorDemoPhrase,
      shuffled[0],
      shuffled[1],
    ];
    final now = DateTime.now();
    const metresPerDegLat = 111111.0;
    final metresPerDegLon =
        111111.0 * math.cos(pos.latitude * math.pi / 180);

    return List<Post>.generate(3, (i) {
      final r = 25 + 65 * math.sqrt(rand.nextDouble());
      final theta = rand.nextDouble() * 2 * math.pi;
      final dLat = (r * math.sin(theta)) / metresPerDegLat;
      final dLon = (r * math.cos(theta)) / metresPerDegLon;
      return Post(
        postId: 'demo-${now.millisecondsSinceEpoch}-$i',
        userId: 'demo',
        content: contents[i],
        coordinates: GeoPoint(pos.latitude + dLat, pos.longitude + dLon),
        createdAt: now,
        expiresAt: now.add(const Duration(days: 7)),
        isDeleted: false,
      );
    });
  }

  /// Tapped pin first; other pins within [_kClusterMeters] follow, sorted by
  /// distance from the tapped pin.
  List<Post> _clusterAround(Post post) {
    final lat = post.coordinates.latitude;
    final lon = post.coordinates.longitude;
    final cluster = <Post>[post];
    final extras = _nearbyPosts.where((p) => p.postId != post.postId).map((p) {
      final d = GeoUtils.distanceMeters(
        lat1: lat,
        lon1: lon,
        lat2: p.coordinates.latitude,
        lon2: p.coordinates.longitude,
      );
      return (post: p, distance: d);
    }).where((entry) => entry.distance <= _kClusterMeters).toList()
      ..sort((a, b) => a.distance.compareTo(b.distance));
    cluster.addAll(extras.map((e) => e.post));
    return cluster;
  }

  void _onPinTap(Post post) {
    final userPos = _position;
    if (userPos == null) return;

    final cluster = _clusterAround(post);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return _NoteClusterSheet(
          posts: cluster,
          userPosition: userPos,
          unlockMeters: _kUnlockMeters,
        );
      },
    );
  }

  void _showDemoExplanation() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'There are no notes near you so we made some for you!',
        ),
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showMapCredits() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '© OpenStreetMap contributors\n'
          '© CARTO',
        ),
        duration: Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOnline) {
      return Scaffold(
        body: MapRequirementBlocker(
          icon: Icons.wifi_off_outlined,
          title: _offlineTitle,
          message: _offlineMessage,
          onRetry: _refreshSnapshotAndPosts,
        ),
      );
    }

    if (_locationBlocked) {
      return Scaffold(
        body: MapRequirementBlocker(
          icon: Icons.location_off_outlined,
          title: _locationTitle,
          message: _locationMessage,
          onRetry: _refreshSnapshotAndPosts,
          secondaryLabel: 'Open settings',
          onSecondary: () => Geolocator.openAppSettings(),
        ),
      );
    }

    final theme = Theme.of(context);
    final pos = _position;
    final center = pos == null ? null : ll.LatLng(pos.latitude, pos.longitude);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          if (center != null)
            ValueListenableBuilder(
              valueListenable: AppSettingsController.instance.settings,
              builder: (context, settings, _) {
                final pinColor = settings.pinColor;
                final pinIcon = settings.pinIcon;
                final tileUrl = cartoBasemapUrlTemplate(
                  settings: settings,
                  platformBrightness: Theme.of(context).brightness,
                );

                return FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: _kInitialZoom,
                    minZoom: 14,
                    maxZoom: 19.5,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      key: ValueKey(tileUrl),
                      urlTemplate: tileUrl,
                      subdomains: const ['a', 'b', 'c', 'd'],
                      tileProvider: OsmTileCache.provider,
                      userAgentPackageName: 'com.zanzo.zanzo',
                      maxNativeZoom: 19,
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: center,
                          radius: 100,
                          useRadiusInMeter: true,
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.10),
                          borderColor: theme.colorScheme.primary
                              .withValues(alpha: 0.7),
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: center,
                          width: 22,
                          height: 22,
                          child: _CenterDot(
                            color: theme.colorScheme.primary,
                            ringColor: theme.colorScheme.surface,
                          ),
                        ),
                        ..._nearbyPosts.map((p) {
                          return Marker(
                            point: ll.LatLng(
                              p.coordinates.latitude,
                              p.coordinates.longitude,
                            ),
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              onTap: () => _onPinTap(p),
                              behavior: HitTestBehavior.opaque,
                              child: _PinMarker(
                                color: pinColor,
                                icon: pinIcon,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                );
              },
            )
          else
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
                    theme.colorScheme.surface,
                    theme.colorScheme.tertiaryContainer.withValues(alpha: 0.25),
                  ],
                ),
              ),
            ),
          if (_loading)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Material(
                    elevation: 2,
                    borderRadius: BorderRadius.circular(16),
                    color: theme.colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off_outlined,
                            size: 40,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _refreshSnapshotAndPosts,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (center != null && !_loading && _error == null && !_showingDemos)
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Material(
                    elevation: 2,
                    borderRadius: BorderRadius.circular(20),
                    color: theme.colorScheme.surface.withValues(alpha: 0.92),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        '${_nearbyPosts.length} note${_nearbyPosts.length == 1 ? '' : 's'} nearby',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (center != null &&
              !_loading &&
              _error == null &&
              _showingDemos)
            Positioned(
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Material(
                    elevation: 2,
                    borderRadius: BorderRadius.circular(20),
                    color: theme.colorScheme.surface.withValues(alpha: 0.92),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _showDemoExplanation,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Sample notes nearby',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.help_outline,
                              size: 20,
                              color: theme.colorScheme.onSurface,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (center != null && _error == null)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _CircleIconButton(
                    icon: Icons.refresh,
                    onPressed: _loading ? null : _refreshSnapshotAndPosts,
                    tooltip: 'Refresh map and notes',
                  ),
                ),
              ),
            ),
          if (center != null && !_loading && _error == null)
            Positioned(
              left: 0,
              bottom: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _CircleIconButton(
                    icon: Icons.info_outlined,
                    onPressed: _showMapCredits,
                    tooltip: 'Map credits',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _approxDistanceLabel(double meters) {
  final rounded = meters < 10
      ? meters.round()
      : meters < 100
          ? (meters / 10).round() * 10
          : (meters / 50).round() * 50;
  return '~${rounded}m';
}

/// Bottom sheet when several notes share one pin: list with distance and lock rules.
class _NoteClusterSheet extends StatelessWidget {
  const _NoteClusterSheet({
    required this.posts,
    required this.userPosition,
    required this.unlockMeters,
  });

  final List<Post> posts;
  final Position userPosition;
  final double unlockMeters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = posts.length;
    final headerText = count == 1 ? 'Selected note' : 'Selected notes';

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: count == 1 ? 0.42 : 0.55,
      minChildSize: 0.25,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      headerText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (count > 1) ...[
                      const Spacer(),
                      Text(
                        '$count',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: posts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final post = posts[i];
                    final metersFromUser = GeoUtils.distanceMeters(
                      lat1: userPosition.latitude,
                      lon1: userPosition.longitude,
                      lat2: post.coordinates.latitude,
                      lon2: post.coordinates.longitude,
                    );
                    final unlocked = metersFromUser <= unlockMeters;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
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
                                    color: theme
                                        .colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _approxDistanceLabel(metersFromUser),
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ),
                                const Spacer(),
                                if (unlocked &&
                                    post.mediaUrl != null &&
                                    post.mediaUrl!.isNotEmpty) ...[
                                  NoteImageBadge(imageUrl: post.mediaUrl!),
                                  const SizedBox(width: 6),
                                ],
                                if (!unlocked)
                                  Icon(
                                    Icons.lock_outline,
                                    size: 18,
                                    color: theme.colorScheme.outline,
                                  ),
                              ],
                            ),
                            if (post.userId == 'demo') ...[
                              const SizedBox(height: 8),
                              Text(
                                'Sample note — not a real post',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              unlocked
                                  ? post.content
                                  : 'Locked — move within ${unlockMeters.toStringAsFixed(0)}m to read.',
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (unlocked &&
                                post.mediaUrl != null &&
                                post.mediaUrl!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () =>
                                    showImagePopup(context, post.mediaUrl!),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Image.network(
                                      post.mediaUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: theme
                                            .colorScheme.surfaceContainerHighest,
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: theme.colorScheme.outline,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (unlocked &&
                                post.locationLabel != null &&
                                post.locationLabel!.isNotEmpty) ...[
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
                                      post.locationLabel!,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.outline,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CenterDot extends StatelessWidget {
  const _CenterDot({required this.color, required this.ringColor});

  final Color color;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class _PinMarker extends StatelessWidget {
  const _PinMarker({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  static const double _outerSize = 26;
  static const double _innerSize = 24;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: _outerSize,
        height: _outerSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              color: Colors.black.withValues(alpha: 0.30),
              size: _outerSize,
            ),
            Icon(icon, color: color, size: _innerSize),
          ],
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    final button = Material(
      color: scheme.surface.withValues(alpha: enabled ? 0.92 : 0.5),
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            color: scheme.onSurface.withValues(alpha: enabled ? 1 : 0.4),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
