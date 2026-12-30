import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../data/models/ride_room.dart';
import '../../data/models/rider.dart';
import '../../data/models/route_models.dart';
import '../../data/models/saved_ride.dart';
import '../../data/services/location_service.dart';
import '../../data/services/place_search_service.dart';
import '../../data/services/routing_service.dart';
import '../../data/services/socket_service.dart';
import '../../data/services/voice_guidance_service.dart';

final socketServiceProvider = Provider((ref) => SocketService());
final locationServiceProvider = Provider((ref) => LocationService());
final routingServiceProvider = Provider((ref) => RoutingService());
final placeSearchServiceProvider = Provider((ref) => PlaceSearchService());
final voiceGuidanceServiceProvider = Provider((ref) => VoiceGuidanceService());

class RideState {
  final bool isConnected;
  final String currentScreen; // 'HOME' | 'LOBBY' | 'NAVIGATING'
  final String riderName;
  final String avatar;
  final RideRoom? currentRoom;
  final String? lastError;

  // Live GPS state
  final double myLat;
  final double myLng;
  final int mySpeed;
  final int myHeading;
  final double myAccuracy;
  final bool hasRealGpsFix;
  final LocationPermissionStatus locationStatus;

  // Pre-navigation Route Preview state (Google Maps style)
  final bool isLoadingRoute;
  final PlaceSearchResult? previewDestination;
  final TravelMode previewTravelMode;
  final List<RouteOption> previewRoutes;
  final int selectedRouteIndex;

  // Live turn-by-turn navigation state
  final int activeStepIndex;
  final double distanceToNextStepMeters;
  final double remainingDistanceMeters;
  final double remainingDurationSeconds;
  final bool isOffRoute;
  final bool isRerouting;
  final bool hasArrived;
  final bool isVoiceMuted;
  final Map<String, dynamic>? latestGroupPing;

  // Real trip telemetry
  final DateTime? tripStartedAt;
  final double tripDistanceMeters;
  final int tripTopSpeedKmh;

  const RideState({
    this.isConnected = false,
    this.currentScreen = 'HOME',
    this.riderName = 'Rider',
    this.avatar = '🏍️',
    this.currentRoom,
    this.lastError,
    this.myLat = 28.6139,
    this.myLng = 77.2090,
    this.mySpeed = 0,
    this.myHeading = 0,
    this.myAccuracy = 0.0,
    this.hasRealGpsFix = false,
    this.locationStatus = LocationPermissionStatus.unknown,
    this.isLoadingRoute = false,
    this.previewDestination,
    this.previewTravelMode = TravelMode.driving,
    this.previewRoutes = const [],
    this.selectedRouteIndex = 0,
    this.activeStepIndex = 0,
    this.distanceToNextStepMeters = 0.0,
    this.remainingDistanceMeters = 0.0,
    this.remainingDurationSeconds = 0.0,
    this.isOffRoute = false,
    this.isRerouting = false,
    this.hasArrived = false,
    this.isVoiceMuted = false,
    this.latestGroupPing,
    this.tripStartedAt,
    this.tripDistanceMeters = 0.0,
    this.tripTopSpeedKmh = 0,
  });

  RouteOption? get selectedPreviewRoute {
    if (previewRoutes.isEmpty) return null;
    final idx = selectedRouteIndex.clamp(0, previewRoutes.length - 1);
    return previewRoutes[idx];
  }

  RouteStep? get currentStep {
    final steps = currentRoom?.steps ?? [];
    if (steps.isEmpty) return null;
    return steps[activeStepIndex.clamp(0, steps.length - 1)];
  }

  RouteStep? get nextStep {
    final steps = currentRoom?.steps ?? [];
    final idx = activeStepIndex + 1;
    if (idx >= steps.length) return null;
    return steps[idx];
  }

  RideState copyWith({
    bool? isConnected,
    String? currentScreen,
    String? riderName,
    String? avatar,
    RideRoom? currentRoom,
    bool clearRoom = false,
    String? lastError,
    bool clearError = false,
    double? myLat,
    double? myLng,
    int? mySpeed,
    int? myHeading,
    double? myAccuracy,
    bool? hasRealGpsFix,
    LocationPermissionStatus? locationStatus,
    bool? isLoadingRoute,
    PlaceSearchResult? previewDestination,
    bool clearPreview = false,
    TravelMode? previewTravelMode,
    List<RouteOption>? previewRoutes,
    int? selectedRouteIndex,
    int? activeStepIndex,
    double? distanceToNextStepMeters,
    double? remainingDistanceMeters,
    double? remainingDurationSeconds,
    bool? isOffRoute,
    bool? isRerouting,
    bool? hasArrived,
    bool? isVoiceMuted,
    Map<String, dynamic>? latestGroupPing,
    bool clearPing = false,
    DateTime? tripStartedAt,
    bool clearTrip = false,
    double? tripDistanceMeters,
    int? tripTopSpeedKmh,
  }) {
    return RideState(
      isConnected: isConnected ?? this.isConnected,
      currentScreen: currentScreen ?? this.currentScreen,
      riderName: riderName ?? this.riderName,
      avatar: avatar ?? this.avatar,
      currentRoom: clearRoom ? null : (currentRoom ?? this.currentRoom),
      lastError: clearError ? null : (lastError ?? this.lastError),
      myLat: myLat ?? this.myLat,
      myLng: myLng ?? this.myLng,
      mySpeed: mySpeed ?? this.mySpeed,
      myHeading: myHeading ?? this.myHeading,
      myAccuracy: myAccuracy ?? this.myAccuracy,
      hasRealGpsFix: hasRealGpsFix ?? this.hasRealGpsFix,
      locationStatus: locationStatus ?? this.locationStatus,
      isLoadingRoute: isLoadingRoute ?? this.isLoadingRoute,
      previewDestination: clearPreview
          ? null
          : (previewDestination ?? this.previewDestination),
      previewTravelMode: previewTravelMode ?? this.previewTravelMode,
      previewRoutes: clearPreview ? const [] : (previewRoutes ?? this.previewRoutes),
      selectedRouteIndex:
          clearPreview ? 0 : (selectedRouteIndex ?? this.selectedRouteIndex),
      activeStepIndex: activeStepIndex ?? this.activeStepIndex,
      distanceToNextStepMeters:
          distanceToNextStepMeters ?? this.distanceToNextStepMeters,
      remainingDistanceMeters:
          remainingDistanceMeters ?? this.remainingDistanceMeters,
      remainingDurationSeconds:
          remainingDurationSeconds ?? this.remainingDurationSeconds,
      isOffRoute: isOffRoute ?? this.isOffRoute,
      isRerouting: isRerouting ?? this.isRerouting,
      hasArrived: hasArrived ?? this.hasArrived,
      isVoiceMuted: isVoiceMuted ?? this.isVoiceMuted,
      latestGroupPing:
          clearPing ? null : (latestGroupPing ?? this.latestGroupPing),
      tripStartedAt: clearTrip ? null : (tripStartedAt ?? this.tripStartedAt),
      tripDistanceMeters:
          clearTrip ? 0.0 : (tripDistanceMeters ?? this.tripDistanceMeters),
      tripTopSpeedKmh:
          clearTrip ? 0 : (tripTopSpeedKmh ?? this.tripTopSpeedKmh),
    );
  }
}

final rideProvider = StateNotifierProvider<RideNotifier, RideState>((ref) {
  final socketService = ref.watch(socketServiceProvider);
  final locationService = ref.watch(locationServiceProvider);
  final routingService = ref.watch(routingServiceProvider);
  final voiceService = ref.watch(voiceGuidanceServiceProvider);
  return RideNotifier(
      socketService, locationService, routingService, voiceService);
});

class RideNotifier extends StateNotifier<RideState> {
  final SocketService _socketService;
  final LocationService _locationService;
  final RoutingService _routingService;
  final VoiceGuidanceService _voiceService;

  DateTime? _lastRerouteAt;
  double? _lastTrackLat;
  double? _lastTrackLng;

  RideNotifier(
    this._socketService,
    this._locationService, [
    RoutingService? routingService,
    VoiceGuidanceService? voiceService,
  ])  : _routingService = routingService ?? RoutingService(),
        _voiceService = voiceService ?? VoiceGuidanceService(),
        super(const RideState()) {
    _init();
  }

  void _init() {
    _socketService.init(
      onRoomStateUpdate: (room) {
        final shouldPreserveLocalRoute = room.route.length < 4 &&
            state.currentRoom != null &&
            state.currentRoom!.code == room.code &&
            state.currentRoom!.route.length > room.route.length;

        final mergedRoom = shouldPreserveLocalRoute
            ? room.copyWith(
                route: state.currentRoom!.route,
                steps: state.currentRoom!.steps,
                totalDistanceMeters: state.currentRoom!.totalDistanceMeters,
                totalDurationSeconds: state.currentRoom!.totalDurationSeconds,
                travelMode: state.currentRoom!.travelMode,
                routeSummary: state.currentRoom!.routeSummary,
                isRealRoute: state.currentRoom!.isRealRoute,
              )
            : room;

        state = state.copyWith(
          currentRoom: mergedRoom,
          clearError: true,
        );
        if (mergedRoom.status == 'ACTIVE' && state.currentScreen == 'LOBBY') {
          state = state.copyWith(
            currentScreen: 'NAVIGATING',
            tripStartedAt: state.tripStartedAt ?? DateTime.now(),
          );
        }
        _recomputeNavProgress();
      },
      onRideStartedCallback: (code) {
        state = state.copyWith(
          currentScreen: 'NAVIGATING',
          tripStartedAt: state.tripStartedAt ?? DateTime.now(),
        );
      },
      onConnectionChanged: (connected) {
        state = state.copyWith(isConnected: connected);
      },
      onError: (msg) {
        state = state.copyWith(lastError: msg);
      },
      onPing: (ping) {
        state = state.copyWith(latestGroupPing: ping);
        final sender = ping['riderName']?.toString() ?? 'Rider';
        final msg = ping['message']?.toString() ?? '';
        if (sender != state.riderName && msg.isNotEmpty) {
          _voiceService.speak('$sender says: $msg');
        }
      },
    );

    _initVoice();
    _startGpsTracking();
  }

  Future<void> _initVoice() async {
    await _voiceService.init();
    if (mounted) {
      state = state.copyWith(isVoiceMuted: _voiceService.isMuted);
    }
  }

  Future<void> toggleVoiceMute() async {
    final muted = await _voiceService.toggleMute();
    if (mounted) {
      state = state.copyWith(isVoiceMuted: muted);
    }
  }

  void clearLatestPing() {
    state = state.copyWith(clearPing: true);
  }

  void sendQuickPing(String type, String message) {
    final ping = {
      'rideCode': state.currentRoom?.code ?? '',
      'riderName': state.riderName,
      'avatar': state.avatar,
      'type': type,
      'message': message,
      'lat': state.myLat,
      'lng': state.myLng,
      'timestamp': DateTime.now().toIso8601String(),
    };
    state = state.copyWith(latestGroupPing: ping);
    _socketService.sendQuickPing(
      type: type,
      message: message,
      lat: state.myLat,
      lng: state.myLng,
    );
  }

  Future<void> _startGpsTracking() async {
    await _locationService.startTracking(
      _onGpsPosition,
      onStatusChanged: (status) {
        if (mounted) {
          state = state.copyWith(locationStatus: status);
        }
      },
    );
  }

  /// Retry GPS permission / refresh current location fix.
  Future<Position?> refreshLocation() async {
    final pos = await _locationService.getCurrentPosition();
    if (pos != null && mounted) {
      _onGpsPosition(pos);
      state = state.copyWith(locationStatus: LocationPermissionStatus.granted);
    } else if (mounted) {
      final status = await _locationService.checkAndRequestPermission();
      state = state.copyWith(locationStatus: status);
    }
    return pos;
  }

  void _onGpsPosition(Position position) {
    final speedKmh = (position.speed.isFinite && position.speed >= 0)
        ? (position.speed * 3.6).round().clamp(0, 260)
        : 0;
    final headingDeg = _locationService.resolveHeading(position).round().clamp(0, 360);

    double newTripDist = state.tripDistanceMeters;
    int newTopSpeed = state.tripTopSpeedKmh;

    if (state.currentScreen == 'NAVIGATING') {
      if (_lastTrackLat != null && _lastTrackLng != null) {
        final step = RoutingService.distanceMeters(
          _lastTrackLat!,
          _lastTrackLng!,
          position.latitude,
          position.longitude,
        );
        // Ignore GPS jitter < 3m and wild jumps > 2000m
        if (step >= 3.0 && step < 2000.0) {
          newTripDist += step;
        }
      }
      if (speedKmh > newTopSpeed) newTopSpeed = speedKmh;
    }

    _lastTrackLat = position.latitude;
    _lastTrackLng = position.longitude;

    state = state.copyWith(
      myLat: position.latitude,
      myLng: position.longitude,
      mySpeed: speedKmh,
      myHeading: headingDeg,
      myAccuracy: position.accuracy.isFinite ? position.accuracy : 0.0,
      hasRealGpsFix: true,
      tripDistanceMeters: newTripDist,
      tripTopSpeedKmh: newTopSpeed,
    );

    if (state.currentScreen == 'NAVIGATING') {
      _recomputeNavProgress(allowAutoReroute: true);
    }

    if (state.currentRoom != null && state.currentScreen != 'HOME') {
      _socketService.updateLocation(
        rideCode: state.currentRoom!.code,
        lat: position.latitude,
        lng: position.longitude,
        speed: speedKmh,
        heading: headingDeg,
        accuracy: state.myAccuracy,
        battery: 95,
      );
    }
  }

  void _recomputeNavProgress({bool allowAutoReroute = false}) {
    final room = state.currentRoom;
    if (room == null || room.route.length < 2) return;

    final progress = RoutingService.computeProgress(
      lat: state.myLat,
      lng: state.myLng,
      polyline: room.polyline,
      steps: room.steps,
      totalDistanceMeters: room.totalDistanceMeters,
      totalDurationSeconds: room.totalDurationSeconds,
      currentStepIndex: state.activeStepIndex,
    );

    state = state.copyWith(
      activeStepIndex: progress.activeStepIndex,
      distanceToNextStepMeters: progress.distanceToNextStepMeters,
      remainingDistanceMeters: progress.remainingDistanceMeters,
      remainingDurationSeconds: progress.remainingDurationSeconds,
      isOffRoute: progress.isOffRoute,
      hasArrived: progress.hasArrived,
    );

    if (state.currentScreen == 'NAVIGATING') {
      final step = room.steps.isNotEmpty
          ? room.steps[progress.activeStepIndex.clamp(0, room.steps.length - 1)]
          : null;
      _voiceService.updateForProgress(
        currentStep: step,
        stepIndex: progress.activeStepIndex,
        distanceToStepMeters: progress.distanceToNextStepMeters,
        hasArrived: progress.hasArrived,
        destinationName: room.destinationName,
      );
    }

    if (allowAutoReroute &&
        progress.isOffRoute &&
        !state.isRerouting &&
        room.destinationLat != null &&
        room.destinationLng != null) {
      final now = DateTime.now();
      if (_lastRerouteAt == null ||
          now.difference(_lastRerouteAt!).inSeconds >= 15) {
        _lastRerouteAt = now;
        _voiceService.speak('Rerouting');
        rerouteToDestination(
          destName: room.destinationName,
          destLat: room.destinationLat!,
          destLng: room.destinationLng!,
          travelMode: room.travelMode,
        );
      }
    }
  }

  void setProfile(String name, String avatar) {
    state = state.copyWith(riderName: name, avatar: avatar);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Fetch real road route preview (with alternatives) before starting navigation.
  Future<void> previewRouteTo(
    PlaceSearchResult destination, {
    TravelMode? travelMode,
  }) async {
    final mode = travelMode ?? state.previewTravelMode;
    state = state.copyWith(
      isLoadingRoute: true,
      previewDestination: destination,
      previewTravelMode: mode,
      clearError: true,
    );

    final routes = await _routingService.getRoutes(
      originLat: state.myLat,
      originLng: state.myLng,
      destLat: destination.lat,
      destLng: destination.lng,
      destinationName: destination.title,
      travelMode: mode,
      alternatives: true,
    );

    if (!mounted) return;
    state = state.copyWith(
      isLoadingRoute: false,
      previewRoutes: routes,
      selectedRouteIndex: 0,
    );
  }

  void selectPreviewRoute(int index) {
    if (index < 0 || index >= state.previewRoutes.length) return;
    state = state.copyWith(selectedRouteIndex: index);
  }

  Future<void> changePreviewTravelMode(TravelMode mode) async {
    final dest = state.previewDestination;
    if (dest == null) {
      state = state.copyWith(previewTravelMode: mode);
      return;
    }
    await previewRouteTo(dest, travelMode: mode);
  }

  void clearRoutePreview() {
    state = state.copyWith(clearPreview: true, isLoadingRoute: false);
  }

  String _generateRideCode() => '${100000 + Random().nextInt(899999)}';

  RideRoom _buildRoomFromRoute({
    required String code,
    required String rideName,
    required String status,
    required String destName,
    required double destLat,
    required double destLng,
    required RouteOption routeOption,
  }) {
    final waypoints = routeOption.polyline
        .map((p) => Waypoint(lat: p.latitude, lng: p.longitude, name: ''))
        .toList();

    return RideRoom(
      code: code,
      name: rideName,
      status: status,
      destinationName: destName,
      destinationLat: destLat,
      destinationLng: destLng,
      route: waypoints,
      steps: routeOption.steps,
      totalDistanceMeters: routeOption.totalDistanceMeters,
      totalDurationSeconds: routeOption.totalDurationSeconds,
      travelMode: routeOption.travelMode,
      routeSummary: routeOption.summary,
      isRealRoute: routeOption.isRealRoute,
      simulationActive: false,
      riders: [
        Rider(
          id: 'me',
          name: state.riderName,
          role: 'CREATOR',
          avatar: state.avatar,
          lat: state.myLat,
          lng: state.myLng,
          speed: state.mySpeed,
          accuracy: state.myAccuracy,
          battery: 95,
          heading: state.myHeading,
          status: 'ONLINE',
          lastUpdated: DateTime.now(),
        ),
      ],
    );
  }

  /// Create a real Group Ride Lobby synced with the server and real road route.
  Future<void> createRide(
    String rideName,
    String routeKey, {
    Map<String, dynamic>? customDestination,
    RouteOption? precomputedRoute,
    TravelMode travelMode = TravelMode.driving,
  }) async {
    final double originLat =
        (customDestination?['originLat'] as num?)?.toDouble() ?? state.myLat;
    final double originLng =
        (customDestination?['originLng'] as num?)?.toDouble() ?? state.myLng;
    final double destLat =
        (customDestination?['lat'] as num?)?.toDouble() ?? (originLat + 0.05);
    final double destLng =
        (customDestination?['lng'] as num?)?.toDouble() ?? (originLng + 0.05);
    final String destName =
        customDestination?['name']?.toString() ?? rideName;

    final code = _generateRideCode();

    RouteOption routeOption = precomputedRoute ??
        RoutingService.buildOfflineFallbackRoute(
          originLat: originLat,
          originLng: originLng,
          destLat: destLat,
          destLng: destLng,
          destinationName: destName,
          travelMode: travelMode,
        );

    final initialRoom = _buildRoomFromRoute(
      code: code,
      rideName: rideName,
      status: 'LOBBY',
      destName: destName,
      destLat: destLat,
      destLng: destLng,
      routeOption: routeOption,
    );

    state = state.copyWith(
      currentRoom: initialRoom,
      currentScreen: 'LOBBY',
      clearPreview: true,
      clearError: true,
      activeStepIndex: 0,
      remainingDistanceMeters: routeOption.totalDistanceMeters,
      remainingDurationSeconds: routeOption.totalDurationSeconds,
      distanceToNextStepMeters:
          routeOption.steps.isNotEmpty ? routeOption.steps.first.distanceMeters : 0,
      hasArrived: false,
      isOffRoute: false,
    );

    // Fetch real road route if caller didn't pass one from preview
    if (precomputedRoute == null) {
      final routes = await _routingService.getRoutes(
        originLat: originLat,
        originLng: originLng,
        destLat: destLat,
        destLng: destLng,
        destinationName: destName,
        travelMode: travelMode,
        alternatives: false,
      );
      if (routes.isNotEmpty && mounted && state.currentRoom?.code == code) {
        routeOption = routes.first;
        final updatedRoom = _buildRoomFromRoute(
          code: code,
          rideName: rideName,
          status: state.currentRoom?.status ?? 'LOBBY',
          destName: destName,
          destLat: destLat,
          destLng: destLng,
          routeOption: routeOption,
        );
        state = state.copyWith(
          currentRoom: updatedRoom,
          remainingDistanceMeters: routeOption.totalDistanceMeters,
          remainingDurationSeconds: routeOption.totalDurationSeconds,
          distanceToNextStepMeters: routeOption.steps.isNotEmpty
              ? routeOption.steps.first.distanceMeters
              : 0,
        );
      }
    }

    _socketService.createRide(
      rideCode: code,
      rideName: rideName,
      routeKey: routeKey,
      riderName: state.riderName,
      avatar: state.avatar,
      customDestination: {
        'name': destName,
        'lat': destLat,
        'lng': destLng,
        'originLat': originLat,
        'originLng': originLng,
      },
      routeOption: routeOption,
      autoStart: false,
    );
  }

  /// Start real turn-by-turn navigation immediately (solo or with a synced room).
  Future<void> startDirectNavigation(
    String destName,
    double destLat,
    double destLng, {
    RouteOption? precomputedRoute,
    TravelMode travelMode = TravelMode.driving,
  }) async {
    final code = _generateRideCode();

    RouteOption routeOption = precomputedRoute ??
        RoutingService.buildOfflineFallbackRoute(
          originLat: state.myLat,
          originLng: state.myLng,
          destLat: destLat,
          destLng: destLng,
          destinationName: destName,
          travelMode: travelMode,
        );

    final activeRoom = _buildRoomFromRoute(
      code: code,
      rideName: destName,
      status: 'ACTIVE',
      destName: destName,
      destLat: destLat,
      destLng: destLng,
      routeOption: routeOption,
    );

    _lastTrackLat = state.myLat;
    _lastTrackLng = state.myLng;
    _voiceService.resetForNewRoute();

    state = state.copyWith(
      currentRoom: activeRoom,
      currentScreen: 'NAVIGATING',
      clearPreview: true,
      clearError: true,
      activeStepIndex: 0,
      remainingDistanceMeters: routeOption.totalDistanceMeters,
      remainingDurationSeconds: routeOption.totalDurationSeconds,
      distanceToNextStepMeters:
          routeOption.steps.isNotEmpty ? routeOption.steps.first.distanceMeters : 0,
      isOffRoute: false,
      hasArrived: false,
      isRerouting: precomputedRoute == null,
      tripStartedAt: DateTime.now(),
      tripDistanceMeters: 0.0,
      tripTopSpeedKmh: state.mySpeed,
    );

    if (precomputedRoute == null) {
      final routes = await _routingService.getRoutes(
        originLat: state.myLat,
        originLng: state.myLng,
        destLat: destLat,
        destLng: destLng,
        destinationName: destName,
        travelMode: travelMode,
        alternatives: false,
      );
      if (routes.isNotEmpty && mounted && state.currentRoom?.code == code) {
        routeOption = routes.first;
        final updated = _buildRoomFromRoute(
          code: code,
          rideName: destName,
          status: 'ACTIVE',
          destName: destName,
          destLat: destLat,
          destLng: destLng,
          routeOption: routeOption,
        );
        state = state.copyWith(
          currentRoom: updated,
          isRerouting: false,
          activeStepIndex: 0,
          remainingDistanceMeters: routeOption.totalDistanceMeters,
          remainingDurationSeconds: routeOption.totalDurationSeconds,
          distanceToNextStepMeters: routeOption.steps.isNotEmpty
              ? routeOption.steps.first.distanceMeters
              : 0,
        );
        _recomputeNavProgress();
      } else if (mounted) {
        state = state.copyWith(isRerouting: false);
      }
    }

    _socketService.createRide(
      rideCode: code,
      rideName: destName,
      routeKey: 'custom',
      riderName: state.riderName,
      avatar: state.avatar,
      customDestination: {
        'name': destName,
        'lat': destLat,
        'lng': destLng,
        'originLat': state.myLat,
        'originLng': state.myLng,
      },
      routeOption: routeOption,
      autoStart: true,
    );
  }

  /// Dynamically recalculate a real road route from current GPS position to destination.
  Future<void> rerouteToDestination({
    required String destName,
    required double destLat,
    required double destLng,
    TravelMode? travelMode,
  }) async {
    final room = state.currentRoom;
    if (room == null) return;
    final mode = travelMode ?? room.travelMode;

    state = state.copyWith(isRerouting: true);

    final routes = await _routingService.getRoutes(
      originLat: state.myLat,
      originLng: state.myLng,
      destLat: destLat,
      destLng: destLng,
      destinationName: destName,
      travelMode: mode,
      alternatives: false,
    );

    if (!mounted || state.currentRoom?.code != room.code) return;

    if (routes.isNotEmpty) {
      final newRoute = routes.first;
      final waypoints = newRoute.polyline
          .map((p) => Waypoint(lat: p.latitude, lng: p.longitude, name: ''))
          .toList();

      final updatedRoom = state.currentRoom!.copyWith(
        destinationName: destName,
        destinationLat: destLat,
        destinationLng: destLng,
        route: waypoints,
        steps: newRoute.steps,
        totalDistanceMeters: newRoute.totalDistanceMeters,
        totalDurationSeconds: newRoute.totalDurationSeconds,
        travelMode: mode,
        routeSummary: newRoute.summary,
        isRealRoute: newRoute.isRealRoute,
      );

      state = state.copyWith(
        currentRoom: updatedRoom,
        isRerouting: false,
        isOffRoute: false,
        hasArrived: false,
        activeStepIndex: 0,
        remainingDistanceMeters: newRoute.totalDistanceMeters,
        remainingDurationSeconds: newRoute.totalDurationSeconds,
        distanceToNextStepMeters:
            newRoute.steps.isNotEmpty ? newRoute.steps.first.distanceMeters : 0,
      );

      _socketService.updateDestination(
        rideCode: room.code,
        name: destName,
        lat: destLat,
        lng: destLng,
        routeOption: newRoute,
      );
    } else {
      state = state.copyWith(isRerouting: false);
    }
  }

  Future<void> navigateToRider(Rider rider) async {
    await rerouteToDestination(
      destName: rider.name,
      destLat: rider.lat,
      destLng: rider.lng,
    );
  }

  void joinRide(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      clearError: true,
      currentScreen: 'LOBBY',
    );
    _socketService.joinRide(
      rideCode: trimmed,
      riderName: state.riderName,
      avatar: state.avatar,
      lat: state.myLat,
      lng: state.myLng,
    );
  }

  void startNavigation() {
    if (state.currentRoom != null) {
      final activeRoom = state.currentRoom!.copyWith(
        status: 'ACTIVE',
        simulationActive: false,
      );
      _lastTrackLat = state.myLat;
      _lastTrackLng = state.myLng;

      _socketService.startRide(state.currentRoom!.code);
      state = state.copyWith(
        currentRoom: activeRoom,
        currentScreen: 'NAVIGATING',
        tripStartedAt: DateTime.now(),
        tripDistanceMeters: 0.0,
        tripTopSpeedKmh: state.mySpeed,
      );
      _recomputeNavProgress();
    }
  }

  void toggleSOS() {
    if (state.currentRoom != null) {
      final newSos = !state.currentRoom!.sosActive;
      final updatedRoom = state.currentRoom!.copyWith(
        sosActive: newSos,
        sosRider: newSos ? state.riderName : null,
        clearSosRider: !newSos,
        alerts: newSos
            ? [
                '🚨 SOS Beacon triggered by ${state.riderName}!',
                ...state.currentRoom!.alerts,
              ]
            : state.currentRoom!.alerts,
      );

      state = state.copyWith(currentRoom: updatedRoom);
      _socketService.toggleSOS(newSos);
    }
  }

  /// Build a SavedRide record when finishing a real trip.
  SavedRide? buildCompletedRideSummary() {
    final room = state.currentRoom;
    final startedAt = state.tripStartedAt;
    if (room == null || startedAt == null) return null;

    final durationMin =
        DateTime.now().difference(startedAt).inMinutes.clamp(1, 10000);
    final distKm = state.tripDistanceMeters / 1000.0;
    if (distKm < 0.05 && durationMin < 1) return null;

    return SavedRide(
      id: 'ride_${DateTime.now().millisecondsSinceEpoch}',
      title: room.name,
      destination: room.destinationName,
      date: DateTime.now(),
      distanceKm: double.parse(distKm.toStringAsFixed(2)),
      durationMinutes: durationMin,
      topSpeedKmh: state.tripTopSpeedKmh,
      participants: room.riders.map((r) => r.name).toList(),
    );
  }

  void leaveRide() {
    _socketService.leaveRide();
    _voiceService.stop();
    _voiceService.resetForNewRoute();
    _lastTrackLat = null;
    _lastTrackLng = null;
    _lastRerouteAt = null;
    state = state.copyWith(
      currentScreen: 'HOME',
      clearRoom: true,
      clearTrip: true,
      clearError: true,
      clearPing: true,
      isOffRoute: false,
      isRerouting: false,
      hasArrived: false,
      activeStepIndex: 0,
      remainingDistanceMeters: 0,
      remainingDurationSeconds: 0,
      distanceToNextStepMeters: 0,
    );
  }
}

/// Extension helper to read route polyline quickly.
extension RideRoomExt on RideRoom {
  List<LatLng> toLatLngList() => route.map((w) => LatLng(w.lat, w.lng)).toList();
}
