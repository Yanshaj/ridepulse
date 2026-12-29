import 'package:latlong2/latlong.dart';

/// Travel modes supported by real routing.
enum TravelMode {
  driving('driving', 'Drive', 'car'),
  motorcycle('driving', 'Ride', 'bike'),
  cycling('cycling', 'Cycle', 'cycling'),
  walking('walking', 'Walk', 'foot');

  final String osrmProfile;
  final String label;
  final String iconKey;

  const TravelMode(this.osrmProfile, this.label, this.iconKey);

  static TravelMode fromKey(String? key) {
    switch (key) {
      case 'motorcycle':
        return TravelMode.motorcycle;
      case 'cycling':
        return TravelMode.cycling;
      case 'walking':
        return TravelMode.walking;
      case 'driving':
      default:
        return TravelMode.driving;
    }
  }
}

/// A single turn-by-turn navigation instruction produced by a routing engine.
class RouteStep {
  final String instruction;
  final String maneuverType; // turn, depart, arrive, roundabout, merge, fork, etc.
  final String maneuverModifier; // left, right, sharp left, slight right, straight, uturn
  final String roadName;
  final double distanceMeters;
  final double durationSeconds;
  final double lat;
  final double lng;
  final int? exitNumber;

  const RouteStep({
    required this.instruction,
    required this.maneuverType,
    this.maneuverModifier = '',
    this.roadName = '',
    required this.distanceMeters,
    required this.durationSeconds,
    required this.lat,
    required this.lng,
    this.exitNumber,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) => RouteStep(
        instruction: json['instruction'] as String? ?? 'Continue',
        maneuverType: json['maneuverType'] as String? ?? 'continue',
        maneuverModifier: json['maneuverModifier'] as String? ?? '',
        roadName: json['roadName'] as String? ?? '',
        distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0.0,
        durationSeconds: (json['durationSeconds'] as num?)?.toDouble() ?? 0.0,
        lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
        lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
        exitNumber: (json['exitNumber'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'instruction': instruction,
        'maneuverType': maneuverType,
        'maneuverModifier': maneuverModifier,
        'roadName': roadName,
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'lat': lat,
        'lng': lng,
        if (exitNumber != null) 'exitNumber': exitNumber,
      };
}

/// A complete road route (possibly one of several alternatives).
class RouteOption {
  final String id;
  final String summary;
  final List<LatLng> polyline;
  final List<RouteStep> steps;
  final double totalDistanceMeters;
  final double totalDurationSeconds;
  final TravelMode travelMode;
  final bool isRealRoute;

  const RouteOption({
    required this.id,
    required this.summary,
    required this.polyline,
    required this.steps,
    required this.totalDistanceMeters,
    required this.totalDurationSeconds,
    this.travelMode = TravelMode.driving,
    this.isRealRoute = true,
  });

  double get totalDistanceKm => totalDistanceMeters / 1000.0;
  int get totalDurationMinutes => (totalDurationSeconds / 60.0).ceil().clamp(1, 99999);

  factory RouteOption.fromJson(Map<String, dynamic> json) {
    final pts = (json['polyline'] as List? ?? [])
        .map((p) => LatLng(
              (p['lat'] as num).toDouble(),
              (p['lng'] as num).toDouble(),
            ))
        .toList();
    final stepList = (json['steps'] as List? ?? [])
        .map((s) => RouteStep.fromJson(Map<String, dynamic>.from(s as Map)))
        .toList();
    return RouteOption(
      id: json['id'] as String? ?? 'route_0',
      summary: json['summary'] as String? ?? 'Route',
      polyline: pts,
      steps: stepList,
      totalDistanceMeters: (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0.0,
      totalDurationSeconds: (json['totalDurationSeconds'] as num?)?.toDouble() ?? 0.0,
      travelMode: TravelMode.fromKey(json['travelMode'] as String?),
      isRealRoute: json['isRealRoute'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'summary': summary,
        'polyline': polyline.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList(),
        'steps': steps.map((s) => s.toJson()).toList(),
        'totalDistanceMeters': totalDistanceMeters,
        'totalDurationSeconds': totalDurationSeconds,
        'travelMode': travelMode.name,
        'isRealRoute': isRealRoute,
      };
}

/// Snapshot of a rider's progress along an active route.
class RouteProgress {
  final int closestPointIndex;
  final double distanceFromRouteMeters;
  final double remainingDistanceMeters;
  final double remainingDurationSeconds;
  final int activeStepIndex;
  final double distanceToNextStepMeters;
  final bool hasArrived;
  final bool isOffRoute;

  const RouteProgress({
    required this.closestPointIndex,
    required this.distanceFromRouteMeters,
    required this.remainingDistanceMeters,
    required this.remainingDurationSeconds,
    required this.activeStepIndex,
    required this.distanceToNextStepMeters,
    required this.hasArrived,
    required this.isOffRoute,
  });
}
