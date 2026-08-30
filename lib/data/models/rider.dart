class Rider {
  final String id;
  final String name;
  final String role; // 'CREATOR' | 'MEMBER'
  final String avatar;
  final String color;
  final double lat;
  final double lng;
  final int speed; // km/h
  final int heading; // degrees
  final double accuracy; // meters
  final int battery;
  final String status; // 'ONLINE' | 'STALE' | 'OFFLINE'
  final bool sos;
  final Map<String, int> distances; // otherRiderId -> meters
  final DateTime lastUpdated;

  Rider({
    required this.id,
    required this.name,
    this.role = 'MEMBER',
    this.avatar = '🚴',
    this.color = '#00F2FE',
    required this.lat,
    required this.lng,
    this.speed = 0,
    this.heading = 0,
    this.accuracy = 5.0,
    this.battery = 95,
    this.status = 'ONLINE',
    this.sos = false,
    this.distances = const {},
    required this.lastUpdated,
  });

  factory Rider.fromJson(Map<String, dynamic> json) {
    final distMap = <String, int>{};
    if (json['distances'] != null && json['distances'] is Map) {
      (json['distances'] as Map).forEach((k, v) {
        distMap[k.toString()] = (v as num).toInt();
      });
    }

    return Rider(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Rider',
      role: json['role'] as String? ?? 'MEMBER',
      avatar: json['avatar'] as String? ?? '🚴',
      color: json['color'] as String? ?? '#00F2FE',
      lat: (json['lat'] as num?)?.toDouble() ?? 32.2396,
      lng: (json['lng'] as num?)?.toDouble() ?? 77.1887,
      speed: (json['speed'] as num?)?.toInt() ?? 0,
      heading: (json['heading'] as num?)?.toInt() ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 5.0,
      battery: (json['battery'] as num?)?.toInt() ?? 95,
      status: json['status'] as String? ?? 'ONLINE',
      sos: json['sos'] as bool? ?? false,
      distances: distMap,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'avatar': avatar,
        'color': color,
        'lat': lat,
        'lng': lng,
        'speed': speed,
        'heading': heading,
        'accuracy': accuracy,
        'battery': battery,
        'status': status,
        'sos': sos,
        'distances': distances,
        'lastUpdated': lastUpdated.toIso8601String(),
      };
}
