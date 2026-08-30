class SavedRide {
  final String id;
  final String title;
  final String destination;
  final DateTime date;
  final double distanceKm;
  final int durationMinutes;
  final int topSpeedKmh;
  final List<String> participants;

  SavedRide({
    required this.id,
    required this.title,
    required this.destination,
    required this.date,
    required this.distanceKm,
    required this.durationMinutes,
    required this.topSpeedKmh,
    required this.participants,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'destination': destination,
        'date': date.toIso8601String(),
        'distanceKm': distanceKm,
        'durationMinutes': durationMinutes,
        'topSpeedKmh': topSpeedKmh,
        'participants': participants,
      };

  factory SavedRide.fromJson(Map<String, dynamic> json) => SavedRide(
        id: json['id'] as String,
        title: json['title'] as String,
        destination: json['destination'] as String,
        date: DateTime.parse(json['date'] as String),
        distanceKm: (json['distanceKm'] as num).toDouble(),
        durationMinutes: (json['durationMinutes'] as num).toInt(),
        topSpeedKmh: (json['topSpeedKmh'] as num).toInt(),
        participants: List<String>.from(json['participants'] as List? ?? []),
      );
}
