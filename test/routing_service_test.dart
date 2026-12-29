import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:group_ride_flutter/data/models/route_models.dart';
import 'package:group_ride_flutter/data/services/routing_service.dart';

void main() {
  group('RoutingService Tests', () {
    test('formatOsrmInstruction produces clear Google Maps style instructions',
        () {
      expect(
        RoutingService.formatOsrmInstruction(
          type: 'turn',
          modifier: 'left',
          roadName: 'MG Road',
          destinationName: 'Target',
        ),
        'Turn left onto MG Road',
      );
      expect(
        RoutingService.formatOsrmInstruction(
          type: 'roundabout',
          modifier: '',
          roadName: 'Ring Rd',
          destinationName: 'Target',
          exitNumber: 2,
        ),
        'At the roundabout, take the 2nd exit onto Ring Rd',
      );
      expect(
        RoutingService.formatOsrmInstruction(
          type: 'arrive',
          modifier: 'right',
          roadName: '',
          destinationName: 'India Gate',
        ),
        'Arrive at India Gate on the right',
      );
    });

    test('computeProgress detects arrival and off-route conditions', () {
      const polyline = [
        LatLng(28.6100, 77.2000),
        LatLng(28.6200, 77.2000),
      ];
      const steps = [
        RouteStep(
          instruction: 'Head north',
          maneuverType: 'depart',
          maneuverModifier: 'straight',
          distanceMeters: 1110,
          durationSeconds: 90,
          lat: 28.6100,
          lng: 77.2000,
        ),
        RouteStep(
          instruction: 'Arrive',
          maneuverType: 'arrive',
          distanceMeters: 0,
          durationSeconds: 0,
          lat: 28.6200,
          lng: 77.2000,
        ),
      ];

      // On route near start
      final onRoute = RoutingService.computeProgress(
        lat: 28.6102,
        lng: 77.2000,
        polyline: polyline,
        steps: steps,
        totalDistanceMeters: 1110,
        totalDurationSeconds: 90,
      );
      expect(onRoute.isOffRoute, false);
      expect(onRoute.hasArrived, false);
      expect(onRoute.activeStepIndex, 1);

      // Far off route (> 120m east)
      final offRoute = RoutingService.computeProgress(
        lat: 28.6150,
        lng: 77.2100,
        polyline: polyline,
        steps: steps,
        totalDistanceMeters: 1110,
        totalDurationSeconds: 90,
      );
      expect(offRoute.isOffRoute, true);

      // Arrived at destination
      final arrived = RoutingService.computeProgress(
        lat: 28.6200,
        lng: 77.2000,
        polyline: polyline,
        steps: steps,
        totalDistanceMeters: 1110,
        totalDurationSeconds: 90,
      );
      expect(arrived.hasArrived, true);
      expect(arrived.remainingDistanceMeters, 0);
    });

    test('bearingDegrees returns ~0 for due north and ~90 for due east', () {
      final north = RoutingService.bearingDegrees(28.6, 77.2, 28.7, 77.2);
      final east = RoutingService.bearingDegrees(28.6, 77.2, 28.6, 77.3);
      expect(north, closeTo(0.0, 1.0));
      expect(east, closeTo(90.0, 1.0));
    });
  });
}
