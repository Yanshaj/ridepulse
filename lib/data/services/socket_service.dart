import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../models/ride_room.dart';

class SocketService {
  late socket_io.Socket socket;
  Function(RideRoom)? onRoomState;
  Function(String)? onRideStarted;
  Function(bool)? onConnectionStatus;

  // Live Cloud WebSockets Server URL on Render.com
  static String customServerUrl = 'https://ridepulse-06mp.onrender.com';

  void init({
    required Function(RideRoom) onRoomStateUpdate,
    required Function(String) onRideStartedCallback,
    required Function(bool) onConnectionChanged,
  }) {
    onRoomState = onRoomStateUpdate;
    onRideStarted = onRideStartedCallback;
    onConnectionStatus = onConnectionChanged;

    final String serverUrl = customServerUrl;

    socket = socket_io.io(
      serverUrl,
      socket_io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      debugPrint('[Socket] Connected to live cloud server: $serverUrl');
      onConnectionStatus?.call(true);
    });

    socket.onDisconnect((_) {
      debugPrint('[Socket] Disconnected from server');
      onConnectionStatus?.call(false);
    });

    socket.on('room:state', (data) {
      if (data is Map<String, dynamic>) {
        final room = RideRoom.fromJson(data);
        onRoomState?.call(room);
      }
    });

    socket.on('room:joined', (data) {
      if (data is Map && data['roomState'] != null) {
        final room = RideRoom.fromJson(Map<String, dynamic>.from(data['roomState']));
        onRoomState?.call(room);
      }
    });

    socket.on('ride:started', (data) {
      if (data is Map && data['code'] != null) {
        onRideStarted?.call(data['code'] as String);
      }
    });
  }

  void updateServerUrl(String url) {
    customServerUrl = url;
    socket.disconnect();
    socket.dispose();
  }

  void createRide({
    required String rideName,
    required String routeKey,
    required String riderName,
    required String avatar,
    Map<String, dynamic>? customDestination,
  }) {
    socket.emit('ride:create', {
      'rideName': rideName,
      'routeKey': routeKey,
      'riderName': riderName,
      'avatar': avatar,
      if (customDestination != null) 'customDestination': customDestination,
    });
  }

  void joinRide({
    required String rideCode,
    required String riderName,
    required String avatar,
    required double lat,
    required double lng,
  }) {
    socket.emit('ride:join', {
      'rideCode': rideCode,
      'riderName': riderName,
      'avatar': avatar,
      'lat': lat,
      'lng': lng,
    });
  }

  void startRide(String rideCode) {
    socket.emit('ride:start', {'rideCode': rideCode});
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
    socket.emit('location:update', {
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
    socket.emit('sos:toggle', {'status': status});
  }

  void toggleSimulation(String rideCode, bool active) {
    socket.emit('simulation:toggle', {'rideCode': rideCode, 'active': active});
  }

  void leaveRide() {
    socket.emit('ride:leave');
  }

  void dispose() {
    socket.dispose();
  }
}
