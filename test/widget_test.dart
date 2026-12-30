import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:group_ride_flutter/main.dart';
import 'package:group_ride_flutter/data/models/ride_room.dart';
import 'package:group_ride_flutter/data/services/location_service.dart';
import 'package:group_ride_flutter/data/services/socket_service.dart';
import 'package:group_ride_flutter/data/services/voice_guidance_service.dart';
import 'package:group_ride_flutter/presentation/providers/ride_provider.dart';

class TestMockSocketService extends SocketService {
  @override
  void init({
    required Function(RideRoom) onRoomStateUpdate,
    required Function(String) onRideStartedCallback,
    required Function(bool) onConnectionChanged,
    Function(String)? onError,
    Function(Map<String, dynamic>)? onPing,
  }) {
    onConnectionChanged(true);
  }

  @override
  void leaveRide() {}
}

class TestMockLocationService extends LocationService {
  @override
  Future<LocationPermissionStatus> startTracking(
    Function(Position) onPositionChanged, {
    Function(LocationPermissionStatus)? onStatusChanged,
  }) async {
    onStatusChanged?.call(LocationPermissionStatus.granted);
    return LocationPermissionStatus.granted;
  }
}

class TestMockVoiceService extends VoiceGuidanceService {
  @override
  Future<void> init() async {}

  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  testWidgets('RidePulseApp renders Google Maps style home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socketServiceProvider.overrideWithValue(TestMockSocketService()),
          locationServiceProvider.overrideWithValue(TestMockLocationService()),
          voiceGuidanceServiceProvider.overrideWithValue(TestMockVoiceService()),
        ],
        child: const RidePulseApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Search here'), findsOneWidget);
    expect(find.text('Create Ride'), findsOneWidget);
    expect(find.text('Join Ride'), findsOneWidget);
    expect(find.text('Set Home'), findsOneWidget);
    expect(find.text('Set Work'), findsOneWidget);
    expect(find.text('Fuel'), findsOneWidget);
    // Ensure fake demo banner is gone
    expect(find.textContaining('Instant Demo'), findsNothing);
  });
}
