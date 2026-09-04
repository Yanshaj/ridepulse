import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as latlong;
import '../../core/constants/app_colors.dart';
import '../../data/models/rider.dart';
import '../../data/services/place_search_service.dart';
import '../providers/ride_provider.dart';
import '../widgets/destination_search_sheet.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  gmaps.GoogleMapController? _googleMapController;
  final fmap.MapController _fmapController = fmap.MapController();

  bool _isAudioMuted = false;
  bool _followMe = true;
  bool _trafficEnabled = true;
  bool _useNativeGoogleMaps = false; // Default to reliable OpenStreetMap road engine without requiring API keys
  gmaps.MapType _googleMapType = gmaps.MapType.normal;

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
              if (_useNativeGoogleMaps && _googleMapController != null) {
                _googleMapController!.animateCamera(
                  gmaps.CameraUpdate.newLatLngZoom(gmaps.LatLng(rider.lat, rider.lng), 16.0),
                );
              } else {
                _fmapController.move(latlong.LatLng(rider.lat, rider.lng), 16.0);
              }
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
                Text('Google Maps Group Radar (${riders.length} Riders)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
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
                        if (_useNativeGoogleMaps && _googleMapController != null) {
                          _googleMapController!.animateCamera(
                            gmaps.CameraUpdate.newLatLngZoom(gmaps.LatLng(r.lat, r.lng), 15.5),
                          );
                        } else {
                          _fmapController.move(latlong.LatLng(r.lat, r.lng), 15.5);
                        }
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

  void _showMapLayersDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Google Maps Layer Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.map, color: AppColors.cyan),
                title: const Text('Google Maps Engine'),
                subtitle: Text(_useNativeGoogleMaps ? 'Native Google Maps 3D SDK' : 'Vector Dark Mode'),
                trailing: Switch(
                  value: _useNativeGoogleMaps,
                  onChanged: (val) {
                    setState(() => _useNativeGoogleMaps = val);
                    setDialogState(() {});
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.traffic, color: AppColors.trafficOrange),
                title: const Text('Live Google Traffic Layer'),
                subtitle: const Text('Show real-time traffic congestion colors'),
                trailing: Switch(
                  value: _trafficEnabled,
                  onChanged: (val) {
                    setState(() => _trafficEnabled = val);
                    setDialogState(() {});
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.satellite_alt, color: AppColors.googleBlue),
                title: const Text('Satellite / Hybrid View'),
                subtitle: const Text('Photorealistic satellite imagery'),
                trailing: Switch(
                  value: _googleMapType == gmaps.MapType.satellite || _googleMapType == gmaps.MapType.hybrid,
                  onChanged: (val) {
                    setState(() {
                      _googleMapType = val ? gmaps.MapType.hybrid : gmaps.MapType.normal;
                    });
                    setDialogState(() {});
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Set<gmaps.Marker> _buildGoogleMarkers(List<Rider> riders, double myLat, double myLng, List<dynamic> route) {
    final markers = <gmaps.Marker>{};

    // ME Marker
    markers.add(
      gmaps.Marker(
        markerId: const gmaps.MarkerId('me'),
        position: gmaps.LatLng(myLat, myLng),
        icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(gmaps.BitmapDescriptor.hueAzure),
        infoWindow: const gmaps.InfoWindow(title: 'YOU (Ride Leader)'),
      ),
    );

    // Destination Marker
    if (route.isNotEmpty) {
      final dest = route.last;
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('destination_pin'),
          position: gmaps.LatLng(dest.lat, dest.lng),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(gmaps.BitmapDescriptor.hueRose),
          infoWindow: gmaps.InfoWindow(title: '🏁 Destination: ${dest.name}'),
        ),
      );
    }

    // Other group riders
    for (final r in riders) {
      markers.add(
        gmaps.Marker(
          markerId: gmaps.MarkerId(r.id),
          position: gmaps.LatLng(r.lat, r.lng),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
            r.sos ? gmaps.BitmapDescriptor.hueRed : gmaps.BitmapDescriptor.hueCyan,
          ),
          infoWindow: gmaps.InfoWindow(
            title: '${r.avatar} ${r.name} (${r.speed} km/h)',
            snippet: 'Battery: ${r.battery}% · ${r.status}',
          ),
          onTap: () => _showRiderDetailDialog(r),
        ),
      );
    }

    return markers;
  }

  Set<gmaps.Polyline> _buildGooglePolylines(List<dynamic> route) {
    if (route.isEmpty) return {};

    final points = route.map((w) => gmaps.LatLng(w.lat, w.lng)).toList();
    return {
      gmaps.Polyline(
        polylineId: const gmaps.PolylineId('google_nav_route'),
        points: points,
        width: 6,
        color: AppColors.googleRouteBlue,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rideProvider);
    final room = state.currentRoom;
    final riders = room?.riders ?? [];
    final route = room?.route ?? [];

    final gRoutePoints = route.map((w) => gmaps.LatLng(w.lat, w.lng)).toList();
    final fRoutePoints = route.map((w) => latlong.LatLng(w.lat, w.lng)).toList();
    final centerGPos = gRoutePoints.isNotEmpty ? gRoutePoints.first : gmaps.LatLng(state.myLat, state.myLng);
    final centerFPos = fRoutePoints.isNotEmpty ? fRoutePoints.first : latlong.LatLng(state.myLat, state.myLng);

    final destName = (room != null && room.destinationName.isNotEmpty) ? room.destinationName : 'Destination';

    double remainingKm = 14.2;
    if (route.isNotEmpty) {
      final destPoint = route.last;
      final dist = PlaceSearchService.calculateDistanceKm(state.myLat, state.myLng, destPoint.lat, destPoint.lng);
      remainingKm = dist > 0.05 ? dist : 1.0;
    }
    final int etaMinutes = (remainingKm / 45 * 60).round().clamp(1, 999);
    final arrivalTime = DateTime.now().add(Duration(minutes: etaMinutes));
    final String formattedPeriod = arrivalTime.hour >= 12 ? 'PM' : 'AM';
    final int hour12 = arrivalTime.hour > 12 ? arrivalTime.hour - 12 : (arrivalTime.hour == 0 ? 12 : arrivalTime.hour);
    final String formattedTime = '$hour12:${arrivalTime.minute.toString().padLeft(2, '0')} $formattedPeriod';

    final String topManeuver = route.isNotEmpty && route.first.instruction.isNotEmpty
        ? route.first.instruction
        : 'Continue towards $destName';

    return Scaffold(
      body: Stack(
        children: [
          // 🗺️ GOOGLE MAPS ENGINE (Native Google Maps SDK or Vector fallback)
          if (_useNativeGoogleMaps) ...[
            gmaps.GoogleMap(
              initialCameraPosition: gmaps.CameraPosition(
                target: centerGPos,
                zoom: 14.5,
                tilt: 45.0, // 3D Navigation Perspective!
                bearing: state.myHeading.toDouble(),
              ),
              mapType: _googleMapType,
              trafficEnabled: _trafficEnabled,
              buildingsEnabled: true,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              markers: _buildGoogleMarkers(riders, state.myLat, state.myLng, route),
              polylines: _buildGooglePolylines(route),
              onMapCreated: (controller) => _googleMapController = controller,
            ),
          ] else ...[
            // Vector Fallback View
            fmap.FlutterMap(
              mapController: _fmapController,
              options: fmap.MapOptions(
                initialCenter: centerFPos,
                initialZoom: 14.5,
                initialRotation: state.myHeading.toDouble(),
              ),
              children: [
                fmap.TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.ridepulse.app.group_ride_flutter',
                  maxZoom: 19,
                ),
                if (fRoutePoints.isNotEmpty) ...[
                  fmap.PolylineLayer(
                    polylines: [
                      fmap.Polyline(
                        points: fRoutePoints,
                        strokeWidth: 8.0,
                        color: AppColors.googleRouteBlue.withValues(alpha: 0.4),
                      ),
                      fmap.Polyline(
                        points: fRoutePoints,
                        strokeWidth: 5.0,
                        color: AppColors.googleRouteBlue,
                      ),
                    ],
                  ),
                ],
                fmap.MarkerLayer(
                  markers: [
                    // Destination Marker
                    if (route.isNotEmpty) ...[
                      fmap.Marker(
                        point: latlong.LatLng(route.last.lat, route.last.lng),
                        width: 50,
                        height: 50,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.rose,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                          ),
                          child: const Center(
                            child: Icon(Icons.flag, color: Colors.white, size: 22),
                          ),
                        ),
                      ),
                    ],
                    // ME Marker
                    fmap.Marker(
                      point: latlong.LatLng(state.myLat, state.myLng),
                      width: 50,
                      height: 50,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.googleBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                        ),
                        child: const Center(
                          child: Icon(Icons.navigation, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                    // Group Rider Markers
                    ...riders.map((r) {
                      return fmap.Marker(
                        point: latlong.LatLng(r.lat, r.lng),
                        width: 76,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _showRiderDetailDialog(r),
                          child: Container(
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
                                Text(r.name.split(' ').first, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ],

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
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.googleNavGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.turn_right, color: Colors.white, size: 36),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                remainingKm < 1 ? '${(remainingKm * 1000).toStringAsFixed(0)} m' : '${remainingKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                topManeuver,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // "Then" Upcoming Sub-Banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                    ),
                    child: Row(
                      children: [
                        const Text('Then', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_upward, color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Arrive at $destName',
                            style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 🎛️ FLOATING GOOGLE MAPS CONTROLS (Right Side)
          Positioned(
            right: 16,
            top: 210,
            child: Column(
              children: [
                // 🔍 Search & Change Destination Button
                _buildFloatingButton(
                  icon: Icons.search,
                  color: AppColors.googleBlue,
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => DestinationSearchSheet(
                        userLat: state.myLat,
                        userLng: state.myLng,
                        onSelectDestination: (place) {
                          ref.read(rideProvider.notifier).createRide(
                                'Ride to ${place.title}',
                                'custom',
                                customDestination: {
                                  'name': place.title,
                                  'lat': place.lat,
                                  'lng': place.lng,
                                  'originLat': state.myLat,
                                  'originLng': state.myLng,
                                },
                              );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Rerouting group to ${place.title}! 🚀'),
                              backgroundColor: AppColors.googleNavGreen,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Layers & Google Maps Settings Toggle
                _buildFloatingButton(
                  icon: Icons.layers_outlined,
                  color: AppColors.cyan,
                  onTap: _showMapLayersDialog,
                ),
                const SizedBox(height: 12),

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

                // Re-center Google Maps Compass Button
                _buildFloatingButton(
                  icon: Icons.navigation_outlined,
                  color: _followMe ? AppColors.googleBlue : Colors.white,
                  onTap: () {
                    setState(() => _followMe = true);
                    if (_useNativeGoogleMaps && _googleMapController != null) {
                      _googleMapController!.animateCamera(
                        gmaps.CameraUpdate.newCameraPosition(
                          gmaps.CameraPosition(
                            target: gmaps.LatLng(state.myLat, state.myLng),
                            zoom: 15.5,
                            tilt: 45.0,
                            bearing: state.myHeading.toDouble(),
                          ),
                        ),
                      );
                    } else {
                      _fmapController.move(latlong.LatLng(state.myLat, state.myLng), 15.5);
                    }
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
                    // Red Exit Navigation Button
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
                              Text(
                                '$etaMinutes min',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '(${remainingKm.toStringAsFixed(1)} km)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$formattedTime arrival · $destName',
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
