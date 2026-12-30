import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' as latlong;
import '../../core/constants/app_colors.dart';
import '../../data/services/location_service.dart';
import '../../data/services/place_search_service.dart';
import '../providers/auth_provider.dart';
import '../providers/ride_provider.dart';
import '../widgets/destination_search_sheet.dart';
import '../widgets/map_tile_layer.dart';
import '../widgets/route_preview_sheet.dart';
import 'profile_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final fmap.MapController _mapController = fmap.MapController();
  final _rideNameController = TextEditingController();
  final _codeController = TextEditingController();

  bool _mapReady = false;
  bool _hasAutoCenteredOnGps = false;
  MapLayerStyle _layerStyle = MapLayerStyle.street;

  // Map exploration state (Google Maps style)
  String? _activeNearbyCategory;
  bool _isSearchingNearby = false;
  List<PlaceSearchResult> _nearbyPlaces = [];

  PlaceSearchResult? _selectedPin;
  bool _isReverseGeocoding = false;
  Map<String, PlaceSearchResult> _favorites = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await ref.read(placeSearchServiceProvider).loadFavoritePlaces();
    if (mounted) {
      setState(() => _favorites = favs);
    }
  }

  Future<void> _saveFavorite(String slot, PlaceSearchResult place) async {
    await ref.read(placeSearchServiceProvider).saveFavoritePlace(slot, place);
    if (!mounted) return;
    setState(() => _favorites = {..._favorites, slot: place});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved "${place.title}" as ${slot == 'home' ? 'Home' : 'Work'}',
        ),
        backgroundColor: AppColors.googleNavGreen,
      ),
    );
  }

  void _handleFavoriteTap(String slot) {
    final saved = _favorites[slot];
    if (saved != null) {
      _openDirectionsPreview(saved);
      return;
    }
    final state = ref.read(rideProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DestinationSearchSheet(
        userLat: state.myLat,
        userLng: state.myLng,
        onSelectDestination: (place) => _saveFavorite(slot, place),
      ),
    );
  }

  static const List<Map<String, dynamic>> _exploreChips = [
    {'key': 'fuel', 'label': 'Fuel', 'icon': Icons.local_gas_station},
    {'key': 'restaurant', 'label': 'Restaurants', 'icon': Icons.restaurant},
    {'key': 'cafe', 'label': 'Cafes', 'icon': Icons.local_cafe},
    {'key': 'hospital', 'label': 'Hospitals', 'icon': Icons.local_hospital},
    {'key': 'parking', 'label': 'Parking', 'icon': Icons.local_parking},
    {'key': 'atm', 'label': 'ATMs', 'icon': Icons.atm},
  ];

  @override
  void dispose() {
    _rideNameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _safeMove(latlong.LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {}
  }

  void _fitPoints(List<latlong.LatLng> points, {double bottomPadding = 260}) {
    if (!_mapReady || points.isEmpty) return;
    try {
      if (points.length == 1) {
        _mapController.move(points.first, 15.0);
        return;
      }
      final bounds = fmap.LatLngBounds.fromPoints(points);
      _mapController.fitCamera(
        fmap.CameraFit.bounds(
          bounds: bounds,
          padding: EdgeInsets.fromLTRB(48, 120, 48, bottomPadding),
          maxZoom: 16.5,
        ),
      );
    } catch (_) {}
  }

  Future<void> _onRecenterGps() async {
    final pos = await ref.read(rideProvider.notifier).refreshLocation();
    if (!mounted) return;
    final state = ref.read(rideProvider);
    if (pos != null) {
      _safeMove(latlong.LatLng(pos.latitude, pos.longitude), 15.5);
    } else if (state.locationStatus == LocationPermissionStatus.deniedForever ||
        state.locationStatus == LocationPermissionStatus.serviceDisabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.locationStatus == LocationPermissionStatus.serviceDisabled
                ? 'Enable GPS location services on your device'
                : 'Allow location permission in app settings',
          ),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: () {
              final loc = ref.read(locationServiceProvider);
              if (state.locationStatus ==
                  LocationPermissionStatus.serviceDisabled) {
                loc.openLocationSettings();
              } else {
                loc.openAppSettings();
              }
            },
          ),
        ),
      );
    } else {
      _safeMove(latlong.LatLng(state.myLat, state.myLng), 14.5);
    }
  }

  Future<void> _onMapTap(latlong.LatLng point) async {
    // Clear route preview only if user taps dismiss; here drop a pin & reverse geocode
    final preview = ref.read(rideProvider).previewDestination;
    if (preview != null) return;

    setState(() {
      _selectedPin = PlaceSearchResult(
        title: 'Loading address...',
        subtitle:
            '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
        lat: point.latitude,
        lng: point.longitude,
      );
      _isReverseGeocoding = true;
    });

    final searchService = ref.read(placeSearchServiceProvider);
    final resolved =
        await searchService.reverseGeocode(point.latitude, point.longitude);
    if (!mounted) return;

    final state = ref.read(rideProvider);
    final dist = PlaceSearchService.calculateDistanceKm(
      state.myLat,
      state.myLng,
      resolved.lat,
      resolved.lng,
    );

    setState(() {
      _selectedPin = resolved.copyWithDistance(dist);
      _isReverseGeocoding = false;
    });
  }

  Future<void> _toggleNearbyCategory(String category) async {
    if (_activeNearbyCategory == category) {
      setState(() {
        _activeNearbyCategory = null;
        _nearbyPlaces = [];
        _isSearchingNearby = false;
      });
      return;
    }

    setState(() {
      _activeNearbyCategory = category;
      _isSearchingNearby = true;
      _selectedPin = null;
    });

    final state = ref.read(rideProvider);
    final center = _mapReady
        ? _mapController.camera.center
        : latlong.LatLng(state.myLat, state.myLng);

    final searchService = ref.read(placeSearchServiceProvider);
    final results = await searchService.searchNearby(
      category: category,
      lat: center.latitude,
      lng: center.longitude,
    );

    if (!mounted || _activeNearbyCategory != category) return;
    setState(() {
      _nearbyPlaces = results;
      _isSearchingNearby = false;
    });

    if (results.isNotEmpty) {
      final pts = results
          .map((p) => latlong.LatLng(p.lat, p.lng))
          .toList()
        ..add(latlong.LatLng(state.myLat, state.myLng));
      _fitPoints(pts, bottomPadding: 200);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No nearby $category found in this area')),
      );
    }
  }

  Future<void> _openDirectionsPreview(PlaceSearchResult place) async {
    setState(() {
      _selectedPin = null;
      _nearbyPlaces = [];
      _activeNearbyCategory = null;
    });
    await ref.read(rideProvider.notifier).previewRouteTo(place);
    if (!mounted) return;
    final route = ref.read(rideProvider).selectedPreviewRoute;
    if (route != null && route.polyline.isNotEmpty) {
      _fitPoints(route.polyline, bottomPadding: 340);
    }
  }

  void _openDestinationSearch() {
    final state = ref.read(rideProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DestinationSearchSheet(
        userLat: state.myLat,
        userLng: state.myLng,
        onPreviewDirections: (place) {
          _openDirectionsPreview(place);
        },
        onStartNavigationNow: (place) {
          ref.read(rideProvider.notifier).startDirectNavigation(
                place.title,
                place.lat,
                place.lng,
              );
        },
        onSelectDestination: (place) {
          ref.read(rideProvider.notifier).createRide(
            'Ride to ${place.title}',
            'custom',
            customDestination: {
              'name': place.title,
              'lat': place.lat,
              'lng': place.lng,
              'originLat': state.myLat,
              'originLng': state.myLng,
            },
          );
        },
      ),
    );
  }

  void _showCreateRideDialog() {
    final state = ref.read(rideProvider);
    _rideNameController.text =
        _selectedPin != null ? 'Ride to ${_selectedPin!.title}' : '';
    PlaceSearchResult? chosenDest = _selectedPin;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create Group Ride',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
              const SizedBox(height: 6),
              const Text(
                'Share a 6-digit code so riders share the same live road route.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _rideNameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Ride Title',
                  hintText: 'Weekend Highway Ride',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => DestinationSearchSheet(
                      userLat: state.myLat,
                      userLng: state.myLng,
                      onSelectDestination: (place) {
                        setModalState(() {
                          chosenDest = place;
                          if (_rideNameController.text.trim().isEmpty) {
                            _rideNameController.text = 'Ride to ${place.title}';
                          }
                        });
                      },
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: chosenDest != null
                          ? AppColors.googleBlue
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.place,
                          color: AppColors.googleBlue, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chosenDest?.title ?? 'Choose Destination...',
                              style: TextStyle(
                                color: chosenDest != null
                                    ? Colors.white
                                    : AppColors.textMuted,
                                fontWeight: chosenDest != null
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (chosenDest != null &&
                                chosenDest!.subtitle.isNotEmpty)
                              Text(
                                chosenDest!.subtitle,
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.search,
                          color: AppColors.textMuted, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.googleBlue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.group_add, color: Colors.white),
                  label: const Text(
                    'Create Room & Get 6-Digit Code',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    if (chosenDest == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please pick a destination first'),
                        ),
                      );
                      return;
                    }
                    final dest = chosenDest!;
                    final title = _rideNameController.text.trim().isNotEmpty
                        ? _rideNameController.text.trim()
                        : 'Ride to ${dest.title}';
                    Navigator.pop(context);
                    ref.read(rideProvider.notifier).createRide(
                      title,
                      'custom',
                      customDestination: {
                        'name': dest.title,
                        'lat': dest.lat,
                        'lng': dest.lng,
                        'originLat': state.myLat,
                        'originLng': state.myLng,
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showJoinRideDialog() {
    _codeController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter 6-Digit Ride Code',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
            const SizedBox(height: 6),
            const Text(
              'Join your group leader to sync live locations and route.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _codeController,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                letterSpacing: 8,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: '000000',
                filled: true,
                fillColor: AppColors.background,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  final code = _codeController.text.trim();
                  if (code.length < 4) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Please enter a valid ride code')),
                    );
                    return;
                  }
                  Navigator.pop(context);
                  ref.read(rideProvider.notifier).joinRide(code);
                },
                child: const Text(
                  'Join Group Room',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rideProvider);
    final user = ref.watch(authProvider).user;
    final previewDest = state.previewDestination;
    final previewRoutes = state.previewRoutes;
    final selectedRoute = state.selectedPreviewRoute;

    // Auto-center map once real GPS lock arrives
    ref.listen<RideState>(rideProvider, (prev, next) {
      if (!_hasAutoCenteredOnGps &&
          next.hasRealGpsFix &&
          _mapReady &&
          next.previewDestination == null) {
        _hasAutoCenteredOnGps = true;
        _safeMove(latlong.LatLng(next.myLat, next.myLng), 15.0);
      }
      // Fit route when preview routes arrive
      if (next.previewRoutes.isNotEmpty &&
          (prev?.previewRoutes != next.previewRoutes)) {
        final active = next.selectedPreviewRoute;
        if (active != null && active.polyline.isNotEmpty) {
          _fitPoints(active.polyline, bottomPadding: 340);
        }
      }
    });

    final myPoint = latlong.LatLng(state.myLat, state.myLng);

    return Scaffold(
      body: Stack(
        children: [
          // 🗺️ FULL-BLEED INTERACTIVE MAP (Google Maps UX)
          fmap.FlutterMap(
            mapController: _mapController,
            options: fmap.MapOptions(
              initialCenter: myPoint,
              initialZoom: state.hasRealGpsFix ? 15.0 : 12.5,
              onMapReady: () {
                _mapReady = true;
                if (state.hasRealGpsFix && !_hasAutoCenteredOnGps) {
                  _hasAutoCenteredOnGps = true;
                  _safeMove(myPoint, 15.0);
                }
              },
              onTap: (_, point) => _onMapTap(point),
              onLongPress: (_, point) => _onMapTap(point),
            ),
            children: [
              _layerStyle.toTileLayer(),

              // Accuracy halo around live GPS dot
              if (state.hasRealGpsFix && state.myAccuracy > 0)
                fmap.CircleLayer(
                  circles: [
                    fmap.CircleMarker(
                      point: myPoint,
                      radius: state.myAccuracy.clamp(12, 120),
                      useRadiusInMeter: true,
                      color: AppColors.googleBlue.withValues(alpha: 0.14),
                      borderColor: AppColors.googleBlue.withValues(alpha: 0.4),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),

              // Alternative + Selected Real Road Routes
              if (previewRoutes.isNotEmpty)
                fmap.PolylineLayer(
                  polylines: [
                    for (int i = 0; i < previewRoutes.length; i++)
                      if (i != state.selectedRouteIndex)
                        fmap.Polyline(
                          points: previewRoutes[i].polyline,
                          strokeWidth: 5.0,
                          color: Colors.blueGrey.withValues(alpha: 0.7),
                        ),
                    if (selectedRoute != null) ...[
                      fmap.Polyline(
                        points: selectedRoute.polyline,
                        strokeWidth: 9.0,
                        color: AppColors.googleRouteBlue.withValues(alpha: 0.35),
                      ),
                      fmap.Polyline(
                        points: selectedRoute.polyline,
                        strokeWidth: 5.5,
                        color: selectedRoute.isRealRoute
                            ? AppColors.googleRouteBlue
                            : AppColors.amber,
                        isDotted: !selectedRoute.isRealRoute,
                      ),
                    ],
                  ],
                ),

              fmap.MarkerLayer(
                markers: [
                  // Nearby POI Pins
                  ..._nearbyPlaces.map(
                    (place) => fmap.Marker(
                      point: latlong.LatLng(place.lat, place.lng),
                      width: 38,
                      height: 38,
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedPin = place),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.rose,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [
                              BoxShadow(color: Colors.black38, blurRadius: 6)
                            ],
                          ),
                          child: const Icon(Icons.place,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),

                  // Dropped Pin / Preview Destination Marker
                  if (_selectedPin != null)
                    fmap.Marker(
                      point: latlong.LatLng(
                          _selectedPin!.lat, _selectedPin!.lng),
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.trafficRed,
                        size: 42,
                        shadows: [
                          Shadow(color: Colors.black45, blurRadius: 8),
                        ],
                      ),
                    ),

                  if (previewDest != null)
                    fmap.Marker(
                      point:
                          latlong.LatLng(previewDest.lat, previewDest.lng),
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.trafficRed,
                        size: 42,
                        shadows: [
                          Shadow(color: Colors.black45, blurRadius: 8),
                        ],
                      ),
                    ),

                  // Live User Blue Dot
                  fmap.Marker(
                    point: myPoint,
                    width: 28,
                    height: 28,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.googleBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.5),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 8)
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 🔍 TOP FLOATING SEARCH BAR & EXPLORE CHIPS
          if (previewDest == null)
            SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: AppColors.cardBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on,
                              color: AppColors.googleNavGreen, size: 24),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: _openDestinationSearch,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Search here',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Server Connection Dot
                          Tooltip(
                            message: state.isConnected
                                ? 'Live group server connected'
                                : 'Connecting to group server...',
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: state.isConnected
                                    ? AppColors.emerald
                                    : AppColors.amber,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProfileScreen()),
                            ),
                            child: CircleAvatar(
                              radius: 17,
                              backgroundColor:
                                  AppColors.googleBlue.withValues(alpha: 0.25),
                              child: Text(
                                user?.avatar ?? '🏍️',
                                style: const TextStyle(fontSize: 17),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Google Maps Saved Places (Home/Work) + Explore Nearby Chips
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: [
                        ...['home', 'work'].map((slot) {
                          final saved = _favorites[slot];
                          final isHome = slot == 'home';
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Material(
                              color: saved != null
                                  ? AppColors.googleNavDarkGreen
                                  : AppColors.surface,
                              elevation: 3,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => _handleFavoriteTap(slot),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isHome ? Icons.home : Icons.work,
                                        size: 16,
                                        color: saved != null
                                            ? AppColors.emerald
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isHome
                                            ? (saved != null ? 'Home' : 'Set Home')
                                            : (saved != null ? 'Work' : 'Set Work'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        ..._exploreChips.map((chip) {
                          final key = chip['key'] as String;
                          final active = _activeNearbyCategory == key;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Material(
                              color: active
                                  ? AppColors.googleBlue
                                  : AppColors.surface,
                              elevation: 3,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => _toggleNearbyCategory(key),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (active && _isSearchingNearby)
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      else
                                        Icon(
                                          chip['icon'] as IconData,
                                          size: 16,
                                          color: active
                                              ? Colors.white
                                              : AppColors.cyan,
                                        ),
                                      const SizedBox(width: 6),
                                      Text(
                                        chip['label'] as String,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: active
                                              ? Colors.white
                                              : Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // GPS permission warning chip if denied/disabled
          if (previewDest == null &&
              (state.locationStatus == LocationPermissionStatus.denied ||
                  state.locationStatus ==
                      LocationPermissionStatus.deniedForever ||
                  state.locationStatus ==
                      LocationPermissionStatus.serviceDisabled))
            Positioned(
              top: MediaQuery.of(context).padding.top + 124,
              left: 14,
              right: 72,
              child: GestureDetector(
                onTap: _onRecenterGps,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.6)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_off,
                          color: AppColors.amber, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tap to enable live GPS location',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 🎛️ FLOATING RIGHT-SIDE CONTROLS (Layers + My Location)
          Positioned(
            right: 14,
            top: previewDest != null
                ? MediaQuery.of(context).padding.top + 14
                : MediaQuery.of(context).padding.top + 124,
            child: Column(
              children: [
                _buildMapButton(
                  icon: Icons.layers_outlined,
                  color: Colors.white,
                  tooltip: 'Map type',
                  onTap: () => showMapLayerPickerSheet(
                    context: context,
                    currentStyle: _layerStyle,
                    onStyleChanged: (style) =>
                        setState(() => _layerStyle = style),
                  ),
                ),
                const SizedBox(height: 10),
                _buildMapButton(
                  icon: state.hasRealGpsFix
                      ? Icons.my_location
                      : Icons.location_searching,
                  color: state.hasRealGpsFix
                      ? AppColors.googleBlue
                      : Colors.white70,
                  tooltip: 'My location',
                  onTap: _onRecenterGps,
                ),
              ],
            ),
          ),

          // 📍 BOTTOM SHEET: Route Preview OR Dropped Pin Card OR Group Ride Quick Bar
          if (previewDest != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RoutePreviewSheet(
                destination: previewDest,
                routes: previewRoutes,
                selectedRouteIndex: state.selectedRouteIndex,
                travelMode: state.previewTravelMode,
                isLoading: state.isLoadingRoute,
                onClose: () =>
                    ref.read(rideProvider.notifier).clearRoutePreview(),
                onTravelModeChanged: (mode) {
                  ref
                      .read(rideProvider.notifier)
                      .changePreviewTravelMode(mode);
                },
                onSelectRoute: (idx) {
                  ref.read(rideProvider.notifier).selectPreviewRoute(idx);
                },
                onStartNavigation: () {
                  ref.read(rideProvider.notifier).startDirectNavigation(
                        previewDest.title,
                        previewDest.lat,
                        previewDest.lng,
                        precomputedRoute: selectedRoute,
                        travelMode: state.previewTravelMode,
                      );
                },
                onCreateGroupRide: () {
                  ref.read(rideProvider.notifier).createRide(
                    'Ride to ${previewDest.title}',
                    'custom',
                    customDestination: {
                      'name': previewDest.title,
                      'lat': previewDest.lat,
                      'lng': previewDest.lng,
                      'originLat': state.myLat,
                      'originLng': state.myLng,
                    },
                    precomputedRoute: selectedRoute,
                    travelMode: state.previewTravelMode,
                  );
                },
              ),
            )
          else if (_selectedPin != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildSelectedPinSheet(_selectedPin!, state),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomGroupBar(state),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedPinSheet(PlaceSearchResult pin, RideState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, -4))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on,
                    color: AppColors.trafficRed, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pin.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_isReverseGeocoding)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.googleBlue,
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => setState(() => _selectedPin = null),
                ),
              ],
            ),
            Text(
              pin.subtitle,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (pin.distanceKm != null) ...[
              const SizedBox(height: 4),
              Text(
                pin.distanceKm! < 1
                    ? '${(pin.distanceKm! * 1000).round()} m away'
                    : '${pin.distanceKm!.toStringAsFixed(1)} km away',
                style: const TextStyle(
                  color: AppColors.cyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.googleBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    icon: const Icon(Icons.directions,
                        color: Colors.white, size: 18),
                    label: const Text('Directions',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                    onPressed: () => _openDirectionsPreview(pin),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.googleNavGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    icon: const Icon(Icons.navigation,
                        color: Colors.white, size: 18),
                    label: const Text('Start',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      setState(() => _selectedPin = null);
                      ref.read(rideProvider.notifier).startDirectNavigation(
                            pin.title,
                            pin.lat,
                            pin.lng,
                          );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Create group ride',
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: AppColors.cyan),
                  ),
                  icon: const Icon(Icons.group_add, color: AppColors.cyan),
                  onPressed: () {
                    setState(() => _selectedPin = null);
                    ref.read(rideProvider.notifier).createRide(
                      'Ride to ${pin.title}',
                      'custom',
                      customDestination: {
                        'name': pin.title,
                        'lat': pin.lat,
                        'lng': pin.lng,
                        'originLat': state.myLat,
                        'originLng': state.myLng,
                      },
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _saveFavorite('home', pin),
                  icon: const Icon(Icons.home_outlined,
                      size: 16, color: AppColors.emerald),
                  label: const Text('Save as Home',
                      style: TextStyle(color: AppColors.emerald, fontSize: 12)),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: () => _saveFavorite('work', pin),
                  icon: const Icon(Icons.work_outline,
                      size: 16, color: AppColors.cyan),
                  label: const Text('Save as Work',
                      style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomGroupBar(RideState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, -3))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.navigation, color: AppColors.cyan, size: 18),
                const SizedBox(width: 6),
                const Text(
                  'RidePulse',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Text(
                  state.hasRealGpsFix
                      ? 'GPS ±${state.myAccuracy.toStringAsFixed(0)} m'
                      : 'Tap map to drop a pin',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.googleBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline,
                          color: Colors.white, size: 19),
                      label: const Text(
                        'Create Ride',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _showCreateRideDialog,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: AppColors.emerald, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.group,
                          color: AppColors.emerald, size: 19),
                      label: const Text(
                        'Join Ride',
                        style: TextStyle(
                            color: AppColors.emerald,
                            fontWeight: FontWeight.bold),
                      ),
                      onPressed: _showJoinRideDialog,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: color, size: 21),
        onPressed: onTap,
      ),
    );
  }
}
