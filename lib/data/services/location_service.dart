import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'routing_service.dart';

enum LocationPermissionStatus {
  unknown,
  checking,
  granted,
  serviceDisabled,
  denied,
  deniedForever,
}

class LocationService {
  StreamSubscription<Position>? _positionSubscription;
  Position? _lastPosition;

  Future<LocationPermissionStatus> checkAndRequestPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationPermissionStatus.serviceDisabled;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return LocationPermissionStatus.denied;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return LocationPermissionStatus.deniedForever;
      }

      return LocationPermissionStatus.granted;
    } catch (e) {
      debugPrint('[LocationService] Permission check error: $e');
      return LocationPermissionStatus.denied;
    }
  }

  Future<bool> checkPermission() async {
    return (await checkAndRequestPermission()) ==
        LocationPermissionStatus.granted;
  }

  /// Request a single high-accuracy fix for recentering the map.
  Future<Position?> getCurrentPosition() async {
    final status = await checkAndRequestPermission();
    if (status != LocationPermissionStatus.granted) return null;

    try {
      final current = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 6),
      );
      _lastPosition = current;
      return current;
    } catch (e) {
      debugPrint('[LocationService] getCurrentPosition error: $e');
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Computes a smooth heading fallback when the GPS chip reports 0/NaN while moving.
  double resolveHeading(Position pos) {
    if (pos.heading.isFinite && pos.heading > 0) {
      return pos.heading;
    }
    if (_lastPosition != null) {
      final movedMeters = RoutingService.distanceMeters(
        _lastPosition!.latitude,
        _lastPosition!.longitude,
        pos.latitude,
        pos.longitude,
      );
      if (movedMeters > 3.0) {
        return RoutingService.bearingDegrees(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          pos.latitude,
          pos.longitude,
        );
      }
      if (_lastPosition!.heading.isFinite && _lastPosition!.heading > 0) {
        return _lastPosition!.heading;
      }
    }
    return 0.0;
  }

  Future<LocationPermissionStatus> startTracking(
    Function(Position) onPositionChanged, {
    Function(LocationPermissionStatus)? onStatusChanged,
  }) async {
    onStatusChanged?.call(LocationPermissionStatus.checking);
    final status = await checkAndRequestPermission();
    onStatusChanged?.call(status);
    if (status != LocationPermissionStatus.granted) return status;

    await _positionSubscription?.cancel();

    // 1. Immediate cached or live fix so map centers quickly on user.
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        _lastPosition = lastKnown;
        onPositionChanged(lastKnown);
      }
      final current = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 6),
      );
      _lastPosition = current;
      onPositionChanged(current);
    } catch (e) {
      debugPrint(
          '[LocationService] Immediate position fetch error (stream will continue): $e');
    }

    // 2. Continuous real-time GPS stream (background-ready on Android & iOS).
    final LocationSettings locationSettings = _buildLocationSettings();

    try {
      _positionSubscription =
          Geolocator.getPositionStream(locationSettings: locationSettings)
              .listen(
        (Position position) {
          onPositionChanged(position);
          _lastPosition = position;
        },
        onError: (err) => debugPrint('[LocationService] Stream error: $err'),
      );
    } catch (e) {
      debugPrint('[LocationService] Failed to listen to position stream: $e');
    }

    return status;
  }

  LocationSettings _buildLocationSettings() {
    if (kIsWeb) {
      return const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'RidePulse Live Navigation',
          notificationText: 'Tracking GPS & sharing live position with your group',
          notificationChannelName: 'RidePulse Navigation',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 3,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 3,
    );
  }

  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }

  Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }
}
