import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../models/ride_room.dart';
import '../models/route_models.dart';

class SocketService {
  socket_io.Socket? _socket;
  Function(RideRoom)? onRoomState;
  Function(String)? onRideStarted;
  Function(bool)? onConnectionStatus;
  Function(String)? onRoomError;
  Function(Map<String, dynamic>)? onGroupPing;

  // Live Cloud WebSockets Server URL on Render.com
  static String customServerUrl = 'https://ridepulse-06mp.onrender.com';

  bool get isConnected => _socket?.connected ?? false;

  void init({
    required Function(RideRoom) onRoomStateUpdate,
    required Function(String) onRideStartedCallback,
    required Function(bool) onConnectionChanged,
    Function(String)? onError,
    Function(Map<String, dynamic>)? onPing,
  }) {
    onRoomState = onRoomStateUpdate;
    onRideStarted = onRideStartedCallback;
    onConnectionStatus = onConnectionChanged;
    onRoomError = onError;
    onGroupPing = onPing;

    final String serverUrl = customServerUrl;

    final s = socket_io.io(
      serverUrl,
      socket_io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(999)
          .setReconnectionDelay(2000)
          .build(),
    );
    _socket = s;

    s.onConnect((_) {
      debugPrint('[Socket] Connected to live cloud server: $serverUrl');
      onConnectionStatus?.call(true);
    });

    s.onDisconnect((_) {
      debugPrint('[Socket] Disconnected from server');
      onConnectionStatus?.call(false);
    });

    s.onConnectError((err) {
      debugPrint('[Socket] Connection error: $err');
      onConnectionStatus?.call(false);
    });

    s.on('ride:created', (data) {
      if (data is Map && data['roomState'] != null) {
        final room =
            RideRoom.fromJson(Map<String, dynamic>.from(data['roomState']));
        onRoomState?.call(room);
      }
    });

    s.on('room:state', (data) {
      if (data is Map) {
        final room = RideRoom.fromJson(Map<String, dynamic>.from(data));
        onRoomState?.call(room);
      }
    });

    s.on('room:joined', (data) {
      if (data is Map && data['roomState'] != null) {
        final room =
            RideRoom.fromJson(Map<String, dynamic>.from(data['roomState']));
        onRoomState?.call(room);
      }
    });

    s.on('ride:started', (data) {
      if (data is Map && data['code'] != null) {
        onRideStarted?.call(data['code'] as String);
      }
    });

    s.on('room:error', (data) {
      final msg = data is Map
          ? (data['error']?.toString() ?? 'Unable to join room')
          : data.toString();
      onRoomError?.call(msg);
    });

    s.on('group:ping', (data) {
      if (data is Map) {
        onGroupPing?.call(Map<String, dynamic>.from(data));
      }
    });
  }

  void updateServerUrl(String url) {
    customServerUrl = url;
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void createRide({
    required String rideName,
    required String routeKey,
    required String riderName,
    required String avatar,
    String? rideCode,
    Map<String, dynamic>? customDestination,
    RouteOption? routeOption,
    bool autoStart = false,
  }) {
    _socket?.emit('ride:create', {
      if (rideCode != null && rideCode.isNotEmpty) 'code': rideCode,
      'rideName': rideName,
      'routeKey': routeKey,
      'riderName': riderName,
      'avatar': avatar,
      'autoStart': autoStart,
      if (customDestination != null) 'customDestination': customDestination,
      if (routeOption != null) ...{
        'route': routeOption.polyline
            .map((p) => {
                  'lat': p.latitude,
                  'lng': p.longitude,
                  'name': '',
                  'instruction': '',
                })
            .toList(),
        'steps': routeOption.steps.map((s) => s.toJson()).toList(),
        'totalDistanceMeters': routeOption.totalDistanceMeters,
        'totalDurationSeconds': routeOption.totalDurationSeconds,
        'travelMode': routeOption.travelMode.name,
        'routeSummary': routeOption.summary,
        'isRealRoute': routeOption.isRealRoute,
      },
    });
  }

  void joinRide({
    required String rideCode,
    required String riderName,
    required String avatar,
    required double lat,
    required double lng,
  }) {
    _socket?.emit('ride:join', {
      'rideCode': rideCode,
      'riderName': riderName,
      'avatar': avatar,
      'lat': lat,
      'lng': lng,
    });
  }

  void updateDestination({
    required String rideCode,
    required String name,
    required double lat,
    required double lng,
    required RouteOption routeOption,
  }) {
    _socket?.emit('destination:update', {
      'rideCode': rideCode,
      'destination': {'name': name, 'lat': lat, 'lng': lng},
      'customRoute': routeOption.polyline
          .map((p) => {
                'lat': p.latitude,
                'lng': p.longitude,
                'name': '',
                'instruction': '',
              })
          .toList(),
      'steps': routeOption.steps.map((s) => s.toJson()).toList(),
      'totalDistanceMeters': routeOption.totalDistanceMeters,
      'totalDurationSeconds': routeOption.totalDurationSeconds,
      'travelMode': routeOption.travelMode.name,
      'routeSummary': routeOption.summary,
      'isRealRoute': routeOption.isRealRoute,
    });
  }

  void startRide(String rideCode) {
    _socket?.emit('ride:start', {'rideCode': rideCode});
  }

  void updateLocation({
    required String rideCode,
    required double lat,
    required double lng,
    required int speed,
    required int heading,
    required double accuracy,
    required int battery,
  }) {
    _socket?.emit('location:update', {
      'rideCode': rideCode,
      'lat': lat,
      'lng': lng,
      'speed': speed,
      'heading': heading,
      'accuracy': accuracy,
      'battery': battery,
      'isSharingLocation': true,
    });
  }

  void toggleSOS(bool status) {
    _socket?.emit('sos:toggle', {'status': status});
  }

  void sendQuickPing({
    required String type,
    required String message,
    required double lat,
    required double lng,
  }) {
    _socket?.emit('group:ping', {
      'type': type,
      'message': message,
      'lat': lat,
      'lng': lng,
    });
  }

  void toggleSimulation(String rideCode, bool active) {
    _socket?.emit('simulation:toggle', {'rideCode': rideCode, 'active': active});
  }

  void leaveRide() {
    _socket?.emit('ride:leave');
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
  }
}
