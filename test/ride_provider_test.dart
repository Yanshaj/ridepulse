import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:group_ride_flutter/data/models/ride_room.dart';
import 'package:group_ride_flutter/data/models/route_models.dart';
import 'package:group_ride_flutter/data/services/location_service.dart';
import 'package:group_ride_flutter/data/services/place_search_service.dart';
import 'package:group_ride_flutter/data/services/routing_service.dart';
import 'package:group_ride_flutter/data/services/socket_service.dart';
import 'package:group_ride_flutter/presentation/providers/ride_provider.dart';

class MockSocketService extends SocketService {
  @override
  void init({
    required Function(RideRoom) onRoomStateUpdate,
    required Function(String) onRideStartedCallback,
    required Function(bool) onConnectionChanged,
    Function(String)? onError,
  }) {
    onConnectionChanged(true);
  }

  @override
  void createRide({
    required String rideName,
    required String routeKey,
    required String riderName,
    required String avatar,
    String? rideCode,
    Map<String, dynamic>? customDestination,
    RouteOption? routeOption,
    bool autoStart = false,
  }) {}

  @override
  void startRide(String rideCode) {}

  @override
  void toggleSimulation(String rideCode, bool active) {}

  @override
  void toggleSOS(bool status) {}

  @override
  void leaveRide() {}
}

class MockLocationService extends LocationService {
  @override
  Future<LocationPermissionStatus> startTracking(
    Function(Position) onPositionChanged, {
    Function(LocationPermissionStatus)? onStatusChanged,
  }) async {
    onStatusChanged?.call(LocationPermissionStatus.granted);
    return LocationPermissionStatus.granted;
  }
}

class MockRoutingService extends RoutingService {
  @override
  Future<List<RouteOption>> getRoutes({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    String destinationName = 'Destination',
    TravelMode travelMode = TravelMode.driving,
    bool alternatives = true,
  }) async {
    final route = RouteOption(
      id: 'mock_route_0',
      summary: 'NH-44 Express',
      polyline: [
        LatLng(originLat, originLng),
        LatLng((originLat + destLat) / 2, (originLng + destLng) / 2),
        LatLng(destLat, destLng),
      ],
      steps: [
        RouteStep(
          instruction: 'Head north on NH-44',
          maneuverType: 'depart',
          maneuverModifier: 'straight',
          distanceMeters: 2500,
          durationSeconds: 180,
          lat: originLat,
          lng: originLng,
        ),
        RouteStep(
          instruction: 'Turn right onto Ring Rd',
          maneuverType: 'turn',
          maneuverModifier: 'right',
          distanceMeters: 1500,
          durationSeconds: 120,
          lat: (originLat + destLat) / 2,
          lng: (originLng + destLng) / 2,
        ),
        RouteStep(
          instruction: 'Arrive at $destinationName',
          maneuverType: 'arrive',
          distanceMeters: 0,
          durationSeconds: 0,
          lat: destLat,
          lng: destLng,
        ),
      ],
      totalDistanceMeters: 4000,
      totalDurationSeconds: 300,
      travelMode: travelMode,
      isRealRoute: true,
    );
    return [route];
  }
}

void main() {
  group('RideNotifier State Machine Tests', () {
    late RideNotifier notifier;

    setUp(() {
      notifier = RideNotifier(
        MockSocketService(),
        MockLocationService(),
        MockRoutingService(),
      );
    });

    test('initial state has HOME screen and no fake riders or room', () {
      expect(notifier.state.currentScreen, 'HOME');
      expect(notifier.state.currentRoom, isNull);
    });

    test('previewRouteTo fetches real route options without entering lobby',
        () async {
      final dest = PlaceSearchResult(
        title: 'India Gate',
        subtitle: 'New Delhi',
        lat: 28.6129,
        lng: 77.2295,
      );
      await notifier.previewRouteTo(dest);

      expect(notifier.state.currentScreen, 'HOME');
      expect(notifier.state.previewDestination?.title, 'India Gate');
      expect(notifier.state.previewRoutes.length, 1);
      expect(notifier.state.selectedPreviewRoute?.isRealRoute, true);
      expect(notifier.state.selectedPreviewRoute?.steps.length, 3);
    });

    test(
        'createRide builds room with real road route, NO fake riders, NO simulation',
        () async {
      await notifier.createRide('Goa Cruise', 'goa', customDestination: {
        'name': 'Vagator Beach',
        'lat': 15.6030,
        'lng': 73.7336,
      });

      expect(notifier.state.currentScreen, 'LOBBY');
      expect(notifier.state.currentRoom, isNotNull);
      expect(notifier.state.currentRoom!.destinationName, 'Vagator Beach');
      expect(notifier.state.currentRoom!.riders.length, 1);
      expect(notifier.state.currentRoom!.riders.first.id, 'me');
      expect(notifier.state.currentRoom!.simulationActive, false);
      expect(notifier.state.currentRoom!.isRealRoute, true);
      expect(notifier.state.currentRoom!.steps.length, 3);
    });

    test('startDirectNavigation activates room immediately with real route',
        () async {
      await notifier.startDirectNavigation(
        'Rishikesh Laxman Jhula',
        30.1364,
        78.3308,
      );

      expect(notifier.state.currentScreen, 'NAVIGATING');
      expect(notifier.state.currentRoom, isNotNull);
      expect(notifier.state.currentRoom!.status, 'ACTIVE');
      expect(notifier.state.currentRoom!.destinationName,
          'Rishikesh Laxman Jhula');
      expect(notifier.state.currentRoom!.steps.last.instruction,
          'Arrive at Rishikesh Laxman Jhula');
      expect(notifier.state.tripStartedAt, isNotNull);
    });

    test('toggleSOS turns on distress beacon and logs alert', () async {
      await notifier.startDirectNavigation('Shimla Ridge', 31.1048, 77.1734);
      expect(notifier.state.currentRoom!.sosActive, false);

      notifier.toggleSOS();
      expect(notifier.state.currentRoom!.sosActive, true);
      expect(notifier.state.currentRoom!.alerts.any((a) => a.contains('SOS')),
          true);

      notifier.toggleSOS();
      expect(notifier.state.currentRoom!.sosActive, false);
    });

    test('leaveRide resets currentRoom and returns to HOME', () async {
      await notifier.startDirectNavigation('Manali', 32.2396, 77.1887);
      expect(notifier.state.currentScreen, 'NAVIGATING');

      notifier.leaveRide();
      expect(notifier.state.currentScreen, 'HOME');
      expect(notifier.state.currentRoom, isNull);
    });
  });
}
