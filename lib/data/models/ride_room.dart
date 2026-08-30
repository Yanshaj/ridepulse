import 'rider.dart';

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
  final List<Waypoint> route;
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
    this.route = const [],
    this.riders = const [],
    this.simulationActive = false,
    this.sosActive = false,
    this.sosRider,
    this.alerts = const [],
  });

  factory RideRoom.fromJson(Map<String, dynamic> json) {
    final routeList = (json['route'] as List? ?? [])
        .map((e) => Waypoint.fromJson(e as Map<String, dynamic>))
        .toList();

    final ridersList = (json['riders'] as List? ?? [])
        .map((e) => Rider.fromJson(e as Map<String, dynamic>))
        .toList();

    final alertsList = (json['alerts'] as List? ?? [])
        .map((e) => e is Map ? (e['message'] as String? ?? '') : e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    return RideRoom(
      code: json['code'] as String? ?? json['id'] as String? ?? '482731',
      name: json['name'] as String? ?? 'Group Ride',
      status: json['status'] as String? ?? 'LOBBY',
      creatorId: json['creatorId'] as String?,
      destinationName: (json['destination'] is Map)
          ? json['destination']['name'] as String? ?? 'Solang Valley'
          : json['destination']?.toString() ?? 'Solang Valley',
      route: routeList,
      riders: ridersList,
      simulationActive: json['simulationActive'] as bool? ?? false,
      sosActive: json['sosActive'] as bool? ?? false,
      sosRider: json['sosRider'] as String?,
      alerts: alertsList,
    );
  }
}
