import 'package:flutter/material.dart';

/// Maps OSRM maneuver types & modifiers to Google Maps-style directional icons.
IconData maneuverIconFor(String type, String modifier) {
  final t = type.toLowerCase();
  final m = modifier.toLowerCase();

  if (t == 'arrive') return Icons.flag;
  if (t == 'depart') return Icons.navigation;
  if (t.contains('roundabout') || t.contains('rotary')) {
    return Icons.roundabout_right;
  }
  if (t == 'merge') return Icons.merge;
  if (t == 'fork') {
    if (m.contains('left')) return Icons.fork_left;
    if (m.contains('right')) return Icons.fork_right;
    return Icons.straight;
  }
  if (t == 'on ramp' || t == 'off ramp') {
    if (m.contains('left')) return Icons.ramp_left;
    if (m.contains('right')) return Icons.ramp_right;
  }

  switch (m) {
    case 'uturn':
      return Icons.u_turn_left;
    case 'sharp right':
      return Icons.turn_sharp_right;
    case 'right':
      return Icons.turn_right;
    case 'slight right':
      return Icons.turn_slight_right;
    case 'sharp left':
      return Icons.turn_sharp_left;
    case 'left':
      return Icons.turn_left;
    case 'slight left':
      return Icons.turn_slight_left;
    case 'straight':
    default:
      return Icons.straight;
  }
}

/// Format meters cleanly like Google Maps (`450 m`, `2.4 km`, `148 km`).
String formatDistance(double meters) {
  if (meters < 1000) {
    final rounded = (meters / 10).round() * 10;
    return '${rounded < 10 ? 0 : rounded} m';
  }
  final km = meters / 1000.0;
  if (km < 10) return '${km.toStringAsFixed(1)} km';
  if (km < 100) return '${km.toStringAsFixed(1)} km';
  return '${km.toStringAsFixed(0)} km';
}

/// Format duration cleanly like Google Maps (`12 min`, `1 hr 25 min`).
String formatDuration(double seconds) {
  final totalMin = (seconds / 60.0).ceil().clamp(1, 99999);
  if (totalMin < 60) return '$totalMin min';
  final hours = totalMin ~/ 60;
  final mins = totalMin % 60;
  if (mins == 0) return '$hours hr';
  return '$hours hr $mins min';
}

/// Format clock arrival time (`4:32 PM`).
String formatArrivalTime(double remainingSeconds) {
  final arrival = DateTime.now().add(Duration(seconds: remainingSeconds.round()));
  final period = arrival.hour >= 12 ? 'PM' : 'AM';
  final hour12 = arrival.hour > 12
      ? arrival.hour - 12
      : (arrival.hour == 0 ? 12 : arrival.hour);
  final min = arrival.minute.toString().padLeft(2, '0');
  return '$hour12:$min $period';
}
