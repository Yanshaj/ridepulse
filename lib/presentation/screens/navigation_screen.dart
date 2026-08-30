import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/rider.dart';
import '../providers/ride_provider.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  final MapController _mapController = MapController();
  bool _isAudioMuted = false;
  bool _followMe = true;

  void _showRiderDetailDialog(Rider rider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.card,
              child: Text(rider.avatar, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rider.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                  const Text('🟢 Live in Group', style: TextStyle(fontSize: 12, color: AppColors.emerald, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              dense: true,
              leading: const Icon(Icons.speed, color: AppColors.cyan),
              title: const Text('Speed'),
              trailing: Text('${rider.speed} km/h', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.battery_charging_full, color: AppColors.emerald),
              title: const Text('Battery'),
              trailing: Text('${rider.battery}%', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.compass_calibration, color: AppColors.amber),
              title: const Text('Heading'),
              trailing: Text('${rider.heading}°', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.googleBlue),
            icon: const Icon(Icons.navigation, size: 16, color: Colors.white),
            label: Text('Navigate to ${rider.name.split(' ').first}', style: const TextStyle(color: Colors.white)),
            onPressed: () {
              Navigator.pop(context);
              _mapController.move(LatLng(rider.lat, rider.lng), 16);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Rerouting in Google Maps to meet ${rider.name}!')),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRidersBottomSheet(BuildContext context, List<Rider> riders) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Group Radar (${riders.length} Riders)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: riders.length,
                itemBuilder: (context, index) {
                  final r = riders[index];
                  final dist = r.distances.values.isNotEmpty ? '${r.distances.values.first} m' : 'Nearby';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.background,
                        child: Text(r.avatar, style: const TextStyle(fontSize: 18)),
                      ),
                      title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Speed: ${r.speed} km/h • Battery: ${r.battery}%'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(dist, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.cyan)),
                          Text(r.status == 'ONLINE' ? '🟢 Online' : '🟡 Stale', style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _mapController.move(LatLng(r.lat, r.lng), 15);
                        _showRiderDetailDialog(r);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rideProvider);
    final room = state.currentRoom;
    final riders = room?.riders ?? [];
    final route = room?.route ?? [];

    final routePoints = route.map((w) => LatLng(w.lat, w.lng)).toList();
    final centerPos = routePoints.isNotEmpty ? routePoints.first : LatLng(state.myLat, state.myLng);

    return Scaffold(
      body: Stack(
        children: [
          // 🗺️ Live Navigation Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: centerPos,
              initialZoom: 14.5,
              initialRotation: state.myHeading.toDouble(),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
              ),

              // 🔵 Google Navigation Route Polyline (Glow + Sharp Blue)
              if (routePoints.isNotEmpty) ...[
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 8.0,
                      color: AppColors.googleRouteBlue.withValues(alpha: 0.4),
                    ),
                    Polyline(
                      points: routePoints,
                      strokeWidth: 5.0,
                      color: AppColors.googleRouteBlue,
                    ),
                  ],
                ),
              ],

              // 📍 Start & Destination Pins
              MarkerLayer(
                markers: [
                  if (routePoints.length > 1)
                    Marker(
                      point: routePoints.last,
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.rose,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                        ),
                        child: const Center(child: Text('🏁', style: TextStyle(fontSize: 16))),
                      ),
                    ),

                  // 🔵 Iconic "ME" Google Navigation Blue Puck with Directional Chevron
                  Marker(
                    point: LatLng(state.myLat, state.myLng),
                    width: 50,
                    height: 50,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Accuracy Cone Pulse
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.googleBlue.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                        ),
                        // Center Navigation Puck
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.googleBlue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                          ),
                          child: const Center(
                            child: Icon(Icons.arrow_upward, color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 👥 Other Group Riders' Live Moving Markers
                  ...riders.map((r) {
                    return Marker(
                      point: LatLng(r.lat, r.lng),
                      width: 76,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _showRiderDetailDialog(r),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: r.sos ? AppColors.rose : AppColors.cyan, width: 2),
                                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(r.avatar, style: const TextStyle(fontSize: 13)),
                                  const SizedBox(width: 4),
                                  Text(
                                    r.name.split(' ').first,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${r.speed}k',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: AppColors.cyan),
                                  ),
                                ],
                              ),
                            ),
                            // Downward pointer
                            CustomPaint(
                              size: const Size(8, 5),
                              painter: _TrianglePainter(color: AppColors.surface),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),

          // 🟢 TOP ICONIC GOOGLE MAPS NAVIGATION GREEN HEADER BANNER
          Positioned(
            top: 44,
            left: 14,
            right: 14,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.googleNavDarkGreen,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 16, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  // Main Maneuver Banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Large Bold Turn Icon
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.googleNavGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.turn_right, color: Colors.white, size: 36),
                        ),
                        const SizedBox(width: 14),
                        // Distance and Street Name
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '300 m',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Turn Right onto Solang Valley Rd',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // "Then" Upcoming Sub-Banner (Google Maps style)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                    ),
                    child: const Row(
                      children: [
                        Text('Then', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_upward, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text('Continue straight for 4.2 km', style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 🎛️ FLOATING GOOGLE MAPS CONTROL BUTTONS (Right Side)
          Positioned(
            right: 16,
            top: 210,
            child: Column(
              children: [
                // Audio Guidance Mute Button
                _buildFloatingButton(
                  icon: _isAudioMuted ? Icons.volume_off : Icons.volume_up,
                  color: _isAudioMuted ? AppColors.textMuted : Colors.white,
                  onTap: () {
                    setState(() => _isAudioMuted = !_isAudioMuted);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(_isAudioMuted ? 'Voice guidance muted' : 'Voice guidance enabled')),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Re-center Compass Button (Google style)
                _buildFloatingButton(
                  icon: Icons.navigation_outlined,
                  color: _followMe ? AppColors.googleBlue : Colors.white,
                  onTap: () {
                    setState(() => _followMe = true);
                    _mapController.move(LatLng(state.myLat, state.myLng), 15);
                  },
                ),
                const SizedBox(height: 12),

                // Emergency SOS Button
                FloatingActionButton.small(
                  backgroundColor: AppColors.rose,
                  onPressed: () => ref.read(rideProvider.notifier).toggleSOS(),
                  child: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                ),
              ],
            ),
          ),

          // 🏎️ FLOATING DIGITAL SPEEDOMETER CIRCLE (Left Side)
          Positioned(
            left: 16,
            bottom: 116,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder, width: 2),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${state.mySpeed}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'monospace'),
                  ),
                  const Text(
                    'km/h',
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),

          // 🏁 BOTTOM GOOGLE MAPS TRIP BAR (ETA, Distance, Arrival Time & Exit)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, -4)),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // Red Close / Exit Navigation Button
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.rose),
                      icon: const Icon(Icons.close, color: Colors.white, size: 22),
                      onPressed: () => ref.read(rideProvider.notifier).leaveRide(),
                    ),
                    const SizedBox(width: 16),

                    // ETA Metrics (Google Maps exact layout)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              const Text(
                                '24 min',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '(14.2 km)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            '11:45 AM arrival · Solang Ridge',
                            style: TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),

                    // 👥 Group Riders Badge Button
                    InkWell(
                      onTap: () => _showRidersBottomSheet(context, riders),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.group, color: AppColors.cyan, size: 18),
                            const SizedBox(width: 6),
                            Text('${riders.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        onPressed: onTap,
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
