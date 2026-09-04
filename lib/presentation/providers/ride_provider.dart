import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/ride_room.dart';
import '../../data/services/socket_service.dart';
import '../../data/services/location_service.dart';

final socketServiceProvider = Provider((ref) => SocketService());
final locationServiceProvider = Provider((ref) => LocationService());

class RideState {
  final bool isConnected;
  final String currentScreen; // 'HOME' | 'LOBBY' | 'NAVIGATING'
  final String riderName;
  final String avatar;
  final RideRoom? currentRoom;
  final double myLat;
  final double myLng;
  final int mySpeed;
  final int myHeading;

  RideState({
    this.isConnected = false,
    this.currentScreen = 'HOME',
    this.riderName = 'Yanshaj',
    this.avatar = '🏍️',
    this.currentRoom,
    this.myLat = 32.2396,
    this.myLng = 77.1887,
    this.mySpeed = 42,
    this.myHeading = 45,
  });

  RideState copyWith({
    bool? isConnected,
    String? currentScreen,
    String? riderName,
    String? avatar,
    RideRoom? currentRoom,
    double? myLat,
    double? myLng,
    int? mySpeed,
    int? myHeading,
  }) {
    return RideState(
      isConnected: isConnected ?? this.isConnected,
      currentScreen: currentScreen ?? this.currentScreen,
      riderName: riderName ?? this.riderName,
      avatar: avatar ?? this.avatar,
      currentRoom: currentRoom ?? this.currentRoom,
      myLat: myLat ?? this.myLat,
      myLng: myLng ?? this.myLng,
      mySpeed: mySpeed ?? this.mySpeed,
      myHeading: myHeading ?? this.myHeading,
    );
  }
}

final rideProvider = StateNotifierProvider<RideNotifier, RideState>((ref) {
  final socketService = ref.watch(socketServiceProvider);
  final locationService = ref.watch(locationServiceProvider);
  return RideNotifier(socketService, locationService);
});

class RideNotifier extends StateNotifier<RideState> {
  final SocketService _socketService;
  final LocationService _locationService;

  RideNotifier(this._socketService, this._locationService) : super(RideState()) {
    _init();
  }

  void _init() {
    _socketService.init(
      onRoomStateUpdate: (room) {
        state = state.copyWith(currentRoom: room);
        if (room.status == 'ACTIVE' && state.currentScreen == 'LOBBY') {
          state = state.copyWith(currentScreen: 'NAVIGATING');
        }
      },
      onRideStartedCallback: (code) {
        state = state.copyWith(currentScreen: 'NAVIGATING');
      },
      onConnectionChanged: (connected) {
        state = state.copyWith(isConnected: connected);
      },
    );

    _locationService.startTracking((position) {
      state = state.copyWith(
        myLat: position.latitude,
        myLng: position.longitude,
        mySpeed: (position.speed * 3.6).round(), // m/s to km/h
        myHeading: position.heading.round(),
      );

      if (state.currentRoom != null && state.currentScreen != 'HOME') {
        _socketService.updateLocation(
          rideCode: state.currentRoom!.code,
          lat: position.latitude,
          lng: position.longitude,
          speed: state.mySpeed,
          heading: state.myHeading,
          accuracy: position.accuracy,
          battery: 92,
        );
      }
    });
  }

  void setProfile(String name, String avatar) {
    state = state.copyWith(riderName: name, avatar: avatar);
  }

  void createRide(String rideName, String routeKey, {Map<String, dynamic>? customDestination}) {
    final Map<String, dynamic>? destPayload = customDestination != null
        ? {
            'name': customDestination['name'] ?? rideName,
            'lat': customDestination['lat'],
            'lng': customDestination['lng'],
            'originLat': customDestination['originLat'] ?? state.myLat,
            'originLng': customDestination['originLng'] ?? state.myLng,
          }
        : null;

    _socketService.createRide(
      rideName: rideName,
      routeKey: routeKey,
      riderName: state.riderName,
      avatar: state.avatar,
      customDestination: destPayload,
    );
    state = state.copyWith(currentScreen: 'LOBBY');
  }

  void joinRide(String code) {
    _socketService.joinRide(
      rideCode: code,
      riderName: state.riderName,
      avatar: state.avatar,
      lat: state.myLat,
      lng: state.myLng,
    );
    state = state.copyWith(currentScreen: 'LOBBY');
  }

  void startNavigation() {
    if (state.currentRoom != null) {
      _socketService.startRide(state.currentRoom!.code);
      _socketService.toggleSimulation(state.currentRoom!.code, true);
      state = state.copyWith(currentScreen: 'NAVIGATING');
    }
  }

  void toggleSOS() {
    if (state.currentRoom != null) {
      _socketService.toggleSOS(!state.currentRoom!.sosActive);
    }
  }

  void leaveRide() {
    _socketService.leaveRide();
    state = state.copyWith(currentScreen: 'HOME', currentRoom: null);
  }
}
