import 'package:latlong2/latlong.dart';
import 'rider.dart';
import 'route_models.dart';

class Waypoint {
  final double lat;
  final double lng;
  final String name;
  final String instruction;

  Waypoint({
    required this.lat,
    required this.lng,
    required this.name,
    this.instruction = '',
  });

  factory Waypoint.fromJson(Map<String, dynamic> json) => Waypoint(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        name: json['name'] as String? ?? 'Point',
        instruction: json['instruction'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'name': name,
        'instruction': instruction,
      };
}

class RideRoom {
  final String code;
  final String name;
  final String status; // 'LOBBY' | 'ACTIVE' | 'COMPLETED'
  final String? creatorId;
  final String destinationName;
  final double? destinationLat;
  final double? destinationLng;
  final List<Waypoint> route;
  final List<RouteStep> steps;
  final double totalDistanceMeters;
  final double totalDurationSeconds;
  final TravelMode travelMode;
  final String routeSummary;
  final bool isRealRoute;
  final List<Rider> riders;
  final bool simulationActive;
  final bool sosActive;
  final String? sosRider;
  final List<String> alerts;

  RideRoom({
    required this.code,
    required this.name,
    this.status = 'LOBBY',
    this.creatorId,
    this.destinationName = 'Destination',
    this.destinationLat,
    this.destinationLng,
    this.route = const [],
    this.steps = const [],
    this.totalDistanceMeters = 0.0,
    this.totalDurationSeconds = 0.0,
    this.travelMode = TravelMode.driving,
    this.routeSummary = '',
    this.isRealRoute = true,
    this.riders = const [],
    this.simulationActive = false,
    this.sosActive = false,
    this.sosRider,
    this.alerts = const [],
  });

  List<LatLng> get polyline =>
      route.map((w) => LatLng(w.lat, w.lng)).toList();

  RideRoom copyWith({
    String? code,
    String? name,
    String? status,
    String? creatorId,
    String? destinationName,
    double? destinationLat,
    double? destinationLng,
    List<Waypoint>? route,
    List<RouteStep>? steps,
    double? totalDistanceMeters,
    double? totalDurationSeconds,
    TravelMode? travelMode,
    String? routeSummary,
    bool? isRealRoute,
    List<Rider>? riders,
    bool? simulationActive,
    bool? sosActive,
    String? sosRider,
    bool clearSosRider = false,
    List<String>? alerts,
  }) {
    return RideRoom(
      code: code ?? this.code,
      name: name ?? this.name,
      status: status ?? this.status,
      creatorId: creatorId ?? this.creatorId,
      destinationName: destinationName ?? this.destinationName,
      destinationLat: destinationLat ?? this.destinationLat,
      destinationLng: destinationLng ?? this.destinationLng,
      route: route ?? this.route,
      steps: steps ?? this.steps,
      totalDistanceMeters: totalDistanceMeters ?? this.totalDistanceMeters,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      travelMode: travelMode ?? this.travelMode,
      routeSummary: routeSummary ?? this.routeSummary,
      isRealRoute: isRealRoute ?? this.isRealRoute,
      riders: riders ?? this.riders,
      simulationActive: simulationActive ?? this.simulationActive,
      sosActive: sosActive ?? this.sosActive,
      sosRider: clearSosRider ? null : (sosRider ?? this.sosRider),
      alerts: alerts ?? this.alerts,
    );
  }

  factory RideRoom.fromJson(Map<String, dynamic> json) {
    final routeList = (json['route'] as List? ?? [])
        .map((e) => Waypoint.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final stepsList = (json['steps'] as List? ?? [])
        .map((e) => RouteStep.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final ridersList = (json['riders'] as List? ?? [])
        .map((e) => Rider.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final alertsList = (json['alerts'] as List? ?? [])
        .map((e) => e is Map ? (e['message'] as String? ?? '') : e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final destObj = json['destination'];
    final String destName = (destObj is Map)
        ? (destObj['name'] as String? ?? 'Destination')
        : (destObj?.toString() ?? 'Destination');
    final double? destLat = (destObj is Map && destObj['lat'] != null)
        ? (destObj['lat'] as num).toDouble()
        : (routeList.isNotEmpty ? routeList.last.lat : null);
    final double? destLng = (destObj is Map && destObj['lng'] != null)
        ? (destObj['lng'] as num).toDouble()
        : (routeList.isNotEmpty ? routeList.last.lng : null);

    return RideRoom(
      code: json['code'] as String? ?? json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Group Ride',
      status: json['status'] as String? ?? 'LOBBY',
      creatorId: json['creatorId'] as String?,
      destinationName: destName,
      destinationLat: destLat,
      destinationLng: destLng,
      route: routeList,
      steps: stepsList,
      totalDistanceMeters:
          (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0.0,
      totalDurationSeconds:
          (json['totalDurationSeconds'] as num?)?.toDouble() ?? 0.0,
      travelMode: TravelMode.fromKey(json['travelMode'] as String?),
      routeSummary: json['routeSummary'] as String? ?? '',
      isRealRoute: json['isRealRoute'] as bool? ?? true,
      riders: ridersList,
      simulationActive: json['simulationActive'] as bool? ?? false,
      sosActive: json['sosActive'] as bool? ?? false,
      sosRider: json['sosRider'] as String?,
      alerts: alertsList,
    );
  }
}
