import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/route_models.dart';

/// Real road routing engine powered by OSRM (OpenStreetMap road network).
/// Returns road-snapped polylines, alternative routes, ETA, and turn-by-turn steps.
class RoutingService {
  static const String _osrmBase = 'https://router.project-osrm.org/route/v1';

  /// Threshold beyond which the rider is considered off-route (meters).
  static const double offRouteThresholdMeters = 120.0;

  /// Distance from destination considered arrived (meters).
  static const double arrivalThresholdMeters = 45.0;

  /// Fetch real driving/cycling/walking routes with alternatives.
  Future<List<RouteOption>> getRoutes({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    String destinationName = 'Destination',
    TravelMode travelMode = TravelMode.driving,
    bool alternatives = true,
  }) async {
    final profile = _profileForMode(travelMode);
    final coords = '$originLng,$originLat;$destLng,$destLat';
    final uri = Uri.parse(
      '$_osrmBase/$profile/$coords'
      '?overview=full&geometries=geojson&steps=true'
      '&alternatives=${alternatives ? 'true' : 'false'}',
    );

    try {
      final response = await http
          .get(
            uri,
            headers: const {'User-Agent': 'RidePulseGroupNavigationApp/1.0'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rawRoutes = data['routes'] as List? ?? [];
        if (rawRoutes.isNotEmpty) {
          final parsed = <RouteOption>[];
          for (int i = 0; i < rawRoutes.length; i++) {
            final routeMap = rawRoutes[i] as Map<String, dynamic>;
            final option = _parseOsrmRoute(
              routeMap,
              index: i,
              destinationName: destinationName,
              travelMode: travelMode,
            );
            if (option != null) {
              parsed.add(option);
            }
          }
          if (parsed.isNotEmpty) {
            return parsed;
          }
        }
      } else {
        debugPrint(
            '[RoutingService] OSRM returned HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[RoutingService] OSRM routing error: $e');
    }

    // Fallback when completely offline so the user is never stranded with a blank map.
    return [
      buildOfflineFallbackRoute(
        originLat: originLat,
        originLng: originLng,
        destLat: destLat,
        destLng: destLng,
        destinationName: destinationName,
        travelMode: travelMode,
      ),
    ];
  }

  String _profileForMode(TravelMode mode) {
    switch (mode) {
      case TravelMode.cycling:
        return 'bike';
      case TravelMode.walking:
        return 'foot';
      case TravelMode.driving:
      case TravelMode.motorcycle:
        return 'driving';
    }
  }

  RouteOption? _parseOsrmRoute(
    Map<String, dynamic> routeMap, {
    required int index,
    required String destinationName,
    required TravelMode travelMode,
  }) {
    final geometry = routeMap['geometry'] as Map<String, dynamic>?;
    final coords = geometry?['coordinates'] as List? ?? [];
    if (coords.length < 2) return null;

    final polyline = coords
        .map((c) {
          final pair = c as List;
          return LatLng(
            (pair[1] as num).toDouble(),
            (pair[0] as num).toDouble(),
          );
        })
        .toList();

    final double totalDistance =
        (routeMap['distance'] as num?)?.toDouble() ?? 0.0;
    double totalDuration =
        (routeMap['duration'] as num?)?.toDouble() ?? 0.0;

    // Slight realistic adjustment for motorcycle filtering/mountain pace vs car
    if (travelMode == TravelMode.motorcycle && totalDuration > 0) {
      totalDuration = totalDuration * 0.92;
    }

    final legs = routeMap['legs'] as List? ?? [];
    final steps = <RouteStep>[];
    String summary = '';

    for (final leg in legs) {
      final legMap = leg as Map<String, dynamic>;
      if (summary.isEmpty) {
        summary = (legMap['summary'] as String?)?.trim() ?? '';
      }
      final rawSteps = legMap['steps'] as List? ?? [];
      for (final s in rawSteps) {
        final stepMap = s as Map<String, dynamic>;
        final maneuver = stepMap['maneuver'] as Map<String, dynamic>? ?? {};
        final loc = maneuver['location'] as List? ?? [];
        if (loc.length < 2) continue;

        final type = (maneuver['type'] as String? ?? 'continue').toLowerCase();
        final modifier = (maneuver['modifier'] as String? ?? '').toLowerCase();
        final exitNum = (maneuver['exit'] as num?)?.toInt();
        final roadName = (stepMap['name'] as String? ?? '').trim();
        final ref = (stepMap['ref'] as String? ?? '').trim();
        final displayRoad = roadName.isNotEmpty
            ? roadName
            : (ref.isNotEmpty ? ref : '');
        final dist = (stepMap['distance'] as num?)?.toDouble() ?? 0.0;
        final dur = (stepMap['duration'] as num?)?.toDouble() ?? 0.0;

        // Skip zero-distance intermediate steps unless depart/arrive
        if (dist < 1 && type != 'depart' && type != 'arrive') continue;

        final instruction = formatOsrmInstruction(
          type: type,
          modifier: modifier,
          roadName: displayRoad,
          destinationName: destinationName,
          exitNumber: exitNum,
        );

        steps.add(RouteStep(
          instruction: instruction,
          maneuverType: type,
          maneuverModifier: modifier,
          roadName: displayRoad,
          distanceMeters: dist,
          durationSeconds: dur,
          lng: (loc[0] as num).toDouble(),
          lat: (loc[1] as num).toDouble(),
          exitNumber: exitNum,
        ));
      }
    }

    if (summary.isEmpty) {
      summary = steps
          .map((s) => s.roadName)
          .where((r) => r.isNotEmpty)
          .take(2)
          .join(', ');
    }
    if (summary.isEmpty) {
      summary = 'Via direct road to $destinationName';
    }

    return RouteOption(
      id: 'osrm_${travelMode.name}_$index',
      summary: summary,
      polyline: polyline,
      steps: steps,
      totalDistanceMeters: totalDistance,
      totalDurationSeconds: totalDuration,
      travelMode: travelMode,
      isRealRoute: true,
    );
  }

  /// Convert OSRM maneuver metadata into crisp Google Maps-style text.
  static String formatOsrmInstruction({
    required String type,
    required String modifier,
    required String roadName,
    required String destinationName,
    int? exitNumber,
  }) {
    final onto = roadName.isNotEmpty ? ' onto $roadName' : '';
    final on = roadName.isNotEmpty ? ' on $roadName' : '';

    switch (type) {
      case 'depart':
        if (roadName.isNotEmpty) return 'Head ${modifier.isNotEmpty ? modifier : 'out'} on $roadName';
        return 'Head towards $destinationName';
      case 'arrive':
        if (modifier == 'left') return 'Arrive at $destinationName on the left';
        if (modifier == 'right') return 'Arrive at $destinationName on the right';
        return 'Arrive at $destinationName';
      case 'turn':
        return '${_modifierLabel(modifier, verb: 'Turn')}$onto';
      case 'new name':
        return 'Continue$onto';
      case 'continue':
        if (modifier.contains('uturn')) return 'Make a U-turn$onto';
        if (modifier.isNotEmpty && modifier != 'straight') {
          return '${_modifierLabel(modifier, verb: 'Keep')}$onto';
        }
        return 'Continue straight$on';
      case 'merge':
        return 'Merge ${modifier.isNotEmpty ? modifier : ''}$onto'.replaceAll('  ', ' ');
      case 'on ramp':
        return 'Take the ramp${modifier.isNotEmpty ? ' $modifier' : ''}$onto';
      case 'off ramp':
        return 'Take the exit${modifier.isNotEmpty ? ' $modifier' : ''}$onto';
      case 'fork':
        return 'Keep ${modifier.isNotEmpty ? modifier : 'straight'} at the fork$onto';
      case 'end of road':
        return '${_modifierLabel(modifier, verb: 'Turn')} at the end of the road$onto';
      case 'roundabout':
      case 'rotary':
      case 'roundabout turn':
        final exitText = exitNumber != null
            ? 'take the ${_ordinal(exitNumber)} exit'
            : 'exit';
        return 'At the roundabout, $exitText$onto';
      case 'exit roundabout':
      case 'exit rotary':
        return 'Exit the roundabout$onto';
      default:
        if (modifier.isNotEmpty) {
          return '${_modifierLabel(modifier, verb: 'Go')}$onto';
        }
        return 'Continue$on';
    }
  }

  static String _modifierLabel(String modifier, {required String verb}) {
    switch (modifier) {
      case 'uturn':
        return 'Make a U-turn';
      case 'sharp right':
        return 'Make a sharp right';
      case 'right':
        return '$verb right';
      case 'slight right':
        return 'Keep slight right';
      case 'sharp left':
        return 'Make a sharp left';
      case 'left':
        return '$verb left';
      case 'slight left':
        return 'Keep slight left';
      case 'straight':
        return 'Continue straight';
      default:
        return verb;
    }
  }

  static String _ordinal(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  /// Offline fallback route when the network is completely unreachable.
  static RouteOption buildOfflineFallbackRoute({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    required String destinationName,
    TravelMode travelMode = TravelMode.driving,
  }) {
    final distMeters = distanceMeters(originLat, originLng, destLat, destLng);
    final avgSpeedMps = switch (travelMode) {
      TravelMode.walking => 1.35,
      TravelMode.cycling => 4.5,
      TravelMode.motorcycle => 13.5,
      TravelMode.driving => 12.5,
    };
    final durationSec = distMeters / avgSpeedMps;

    final p1 = LatLng(
      originLat + (destLat - originLat) * 0.5,
      originLng + (destLng - originLng) * 0.5,
    );

    return RouteOption(
      id: 'offline_fallback',
      summary: 'Direct line (offline — no road data)',
      polyline: [
        LatLng(originLat, originLng),
        p1,
        LatLng(destLat, destLng),
      ],
      steps: [
        RouteStep(
          instruction: 'Head towards $destinationName (offline mode)',
          maneuverType: 'depart',
          maneuverModifier: 'straight',
          distanceMeters: distMeters,
          durationSeconds: durationSec,
          lat: originLat,
          lng: originLng,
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
      totalDistanceMeters: distMeters,
      totalDurationSeconds: durationSec,
      travelMode: travelMode,
      isRealRoute: false,
    );
  }

  /// Compute rider progress, next maneuver distance, remaining ETA, and off-route status.
  static RouteProgress computeProgress({
    required double lat,
    required double lng,
    required List<LatLng> polyline,
    required List<RouteStep> steps,
    required double totalDistanceMeters,
    required double totalDurationSeconds,
    int currentStepIndex = 0,
  }) {
    if (polyline.length < 2) {
      return const RouteProgress(
        closestPointIndex: 0,
        distanceFromRouteMeters: 0,
        remainingDistanceMeters: 0,
        remainingDurationSeconds: 0,
        activeStepIndex: 0,
        distanceToNextStepMeters: 0,
        hasArrived: false,
        isOffRoute: false,
      );
    }

    // 1. Find closest vertex on polyline
    int closestIdx = 0;
    double minDist = double.infinity;
    for (int i = 0; i < polyline.length; i++) {
      final d = distanceMeters(lat, lng, polyline[i].latitude, polyline[i].longitude);
      if (d < minDist) {
        minDist = d;
        closestIdx = i;
      }
    }

    // 2. Remaining distance along polyline from closest vertex to destination
    double remainingDist = 0.0;
    for (int i = closestIdx; i < polyline.length - 1; i++) {
      remainingDist += distanceMeters(
        polyline[i].latitude,
        polyline[i].longitude,
        polyline[i + 1].latitude,
        polyline[i + 1].longitude,
      );
    }

    final dest = polyline.last;
    final directToDest = distanceMeters(lat, lng, dest.latitude, dest.longitude);
    final bool hasArrived = directToDest <= arrivalThresholdMeters;
    final bool isOffRoute = !hasArrived && minDist > offRouteThresholdMeters;

    // 3. Remaining duration proportionally estimated from route speed profile
    double remainingDuration;
    if (totalDistanceMeters > 1 && totalDurationSeconds > 1) {
      remainingDuration = totalDurationSeconds * (remainingDist / totalDistanceMeters);
    } else {
      remainingDuration = remainingDist / 12.5;
    }

    // 4. Advance active turn-by-turn step cleanly
    int activeIdx = currentStepIndex.clamp(0, max(0, steps.length - 1));
    double distToNext = remainingDist;

    if (steps.isNotEmpty) {
      // Find the next upcoming step (skip step 0 "depart" if we already have step 1 close or ahead)
      if (activeIdx == 0 && steps.length > 1) {
        final d0 = distanceMeters(lat, lng, steps[0].lat, steps[0].lng);
        if (d0 < 80) activeIdx = 1;
      }

      // Advance past steps the rider has reached
      while (activeIdx < steps.length - 1) {
        final step = steps[activeIdx];
        final dToStep = distanceMeters(lat, lng, step.lat, step.lng);
        if (dToStep <= 35) {
          activeIdx++;
        } else {
          break;
        }
      }

      final nextStep = steps[activeIdx];
      distToNext = distanceMeters(lat, lng, nextStep.lat, nextStep.lng);
    }

    return RouteProgress(
      closestPointIndex: closestIdx,
      distanceFromRouteMeters: minDist,
      remainingDistanceMeters: hasArrived ? 0 : remainingDist,
      remainingDurationSeconds: hasArrived ? 0 : remainingDuration,
      activeStepIndex: activeIdx,
      distanceToNextStepMeters: hasArrived ? 0 : distToNext,
      hasArrived: hasArrived,
      isOffRoute: isOffRoute,
    );
  }

  /// Haversine distance in meters between two WGS84 coordinates.
  static double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const double r = 6371000.0;
    const double p = pi / 180.0;
    final double dLat = (lat2 - lat1) * p;
    final double dLon = (lon2 - lon1) * p;
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * p) * cos(lat2 * p) * sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  /// Compass bearing in degrees (0..360) from point 1 to point 2.
  static double bearingDegrees(double lat1, double lon1, double lat2, double lon2) {
    const double p = pi / 180.0;
    final double y = sin((lon2 - lon1) * p) * cos(lat2 * p);
    final double x = cos(lat1 * p) * sin(lat2 * p) -
        sin(lat1 * p) * cos(lat2 * p) * cos((lon2 - lon1) * p);
    return (atan2(y, x) * 180.0 / pi + 360.0) % 360.0;
  }
}
