import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:latlong2/latlong.dart' as latlong;
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/rider.dart';
import '../../data/models/route_models.dart';
import '../../data/services/routing_service.dart';
import '../providers/auth_provider.dart';
import '../providers/ride_provider.dart';
import '../widgets/destination_search_sheet.dart';
import '../widgets/maneuver_icon.dart';
import '../widgets/map_tile_layer.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  gmaps.GoogleMapController? _googleMapController;
  final fmap.MapController _fmapController = fmap.MapController();

  bool _fmapReady = false;
  bool _followMe = true;
  bool _headingUp = true;
  bool _trafficEnabled = true;
  bool _useNativeGoogleMaps = false; // Safe reliable road tiles by default
  MapLayerStyle _layerStyle = MapLayerStyle.dark;
  final gmaps.MapType _googleMapType = gmaps.MapType.normal;

  @override
  void initState() {
    super.initState();
    try {
      WakelockPlus.enable();
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      WakelockPlus.disable();
    } catch (_) {}
    _googleMapController?.dispose();
    super.dispose();
  }

  void _moveCamera(double lat, double lng, {double? zoom, double? bearing}) {
    if (_useNativeGoogleMaps && _googleMapController != null) {
      _googleMapController!.animateCamera(
        gmaps.CameraUpdate.newCameraPosition(
          gmaps.CameraPosition(
            target: gmaps.LatLng(lat, lng),
            zoom: zoom ?? 16.0,
            tilt: 45.0,
            bearing: bearing ?? 0.0,
          ),
        ),
      );
    } else if (_fmapReady) {
      try {
        _fmapController.moveAndRotate(
          latlong.LatLng(lat, lng),
          zoom ?? _fmapController.camera.zoom,
          bearing != null ? -bearing : 0.0,
        );
      } catch (_) {}
    }
  }

  void _fitRouteOverview(List<latlong.LatLng> routePoints) {
    if (routePoints.length < 2) return;
    setState(() => _followMe = false);

    if (_useNativeGoogleMaps && _googleMapController != null) {
      double minLat = routePoints.first.latitude;
      double maxLat = routePoints.first.latitude;
      double minLng = routePoints.first.longitude;
      double maxLng = routePoints.first.longitude;
      for (final p in routePoints) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }
      _googleMapController!.animateCamera(
        gmaps.CameraUpdate.newLatLngBounds(
          gmaps.LatLngBounds(
            southwest: gmaps.LatLng(minLat, minLng),
            northeast: gmaps.LatLng(maxLat, maxLng),
          ),
          80,
        ),
      );
    } else if (_fmapReady) {
      try {
        final bounds = fmap.LatLngBounds.fromPoints(routePoints);
        _fmapController.fitCamera(
          fmap.CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.fromLTRB(48, 170, 68, 130),
            maxZoom: 16.5,
          ),
        );
      } catch (_) {}
    }
  }

  void _showDirectionsStepsSheet(
    List<RouteStep> steps,
    int activeStepIndex,
    String destinationName,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.35,
        builder: (_, scrollController) => Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Directions to $destinationName',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.cardBorder, height: 1),
            Expanded(
              child: steps.isEmpty
                  ? const Center(
                      child: Text(
                        'No step-by-step maneuvers available for this route.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: steps.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        indent: 62,
                        color: AppColors.cardBorder,
                      ),
                      itemBuilder: (_, idx) {
                        final step = steps[idx];
                        final isCurrent = idx == activeStepIndex;
                        final isPast = idx < activeStepIndex;
                        return ListTile(
                          tileColor: isCurrent
                              ? AppColors.googleNavGreen.withValues(alpha: 0.16)
                              : null,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? AppColors.googleNavGreen
                                  : isPast
                                      ? AppColors.card
                                      : AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              maneuverIconFor(
                                step.maneuverType,
                                step.maneuverModifier,
                              ),
                              color: isPast ? AppColors.textMuted : Colors.white,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            step.instruction,
                            style: TextStyle(
                              fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isPast
                                  ? AppColors.textMuted
                                  : Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          trailing: step.distanceMeters > 0
                              ? Text(
                                  formatDistance(step.distanceMeters),
                                  style: TextStyle(
                                    color: isCurrent
                                        ? AppColors.emerald
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() => _followMe = false);
                            _moveCamera(step.lat, step.lng, zoom: 17.0, bearing: 0);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRiderDetailDialog(Rider rider, double myLat, double myLng) {
    final distMeters =
        RoutingService.distanceMeters(myLat, myLng, rider.lat, rider.lng);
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
                  Text(rider.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.white)),
                  Text(
                    rider.sos
                        ? 'SOS EMERGENCY'
                        : '${rider.status} · ${formatDistance(distMeters)} away',
                    style: TextStyle(
                      fontSize: 12,
                      color: rider.sos ? AppColors.rose : AppColors.emerald,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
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
              trailing: Text('${rider.speed} km/h',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.battery_charging_full,
                  color: AppColors.emerald),
              title: const Text('Battery'),
              trailing: Text('${rider.battery}%',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.gps_fixed, color: AppColors.amber),
              title: const Text('GPS Accuracy'),
              trailing: Text('±${rider.accuracy.toStringAsFixed(0)} m',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.googleBlue),
            icon: const Icon(Icons.navigation, size: 16, color: Colors.white),
            label: Text(
              'Route to ${rider.name.split(' ').first}',
              style: const TextStyle(color: Colors.white),
            ),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _followMe = true);
              await ref.read(rideProvider.notifier).navigateToRider(rider);
              if (!mounted) return;
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(
                  content: Text('Calculated road route to ${rider.name}'),
                  backgroundColor: AppColors.googleNavGreen,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRidersBottomSheet(
    BuildContext context,
    List<Rider> riders,
    double myLat,
    double myLng,
  ) {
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
                Text(
                  'Group Radar (${riders.length} ${riders.length == 1 ? 'Rider' : 'Riders'})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: riders.length,
                itemBuilder: (context, index) {
                  final r = riders[index];
                  final distMeters = RoutingService.distanceMeters(
                      myLat, myLng, r.lat, r.lng);
                  final isSelf = r.id == 'me';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.background,
                        child: Text(r.avatar,
                            style: const TextStyle(fontSize: 18)),
                      ),
                      title: Text(
                        isSelf ? '${r.name} (You)' : r.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${r.speed} km/h · ±${r.accuracy.toStringAsFixed(0)}m GPS',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isSelf ? 'Here' : formatDistance(distMeters),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.cyan,
                            ),
                          ),
                          Text(
                            r.sos
                                ? 'SOS'
                                : (r.status == 'STALE' ? 'Stale' : 'Online'),
                            style: TextStyle(
                              fontSize: 11,
                              color: r.sos
                                  ? AppColors.rose
                                  : (r.status == 'STALE'
                                      ? AppColors.amber
                                      : AppColors.emerald),
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _followMe = false);
                        _moveCamera(r.lat, r.lng, zoom: 16.0, bearing: 0);
                        if (!isSelf) {
                          _showRiderDetailDialog(r, myLat, myLng);
                        }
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

  void _showQuickPingsSheet() {
    const presets = [
      {'type': 'fuel', 'emoji': '⛽', 'label': 'Fuel stop needed'},
      {'type': 'wait', 'emoji': '⏳', 'label': 'Wait up! Catching up'},
      {'type': 'issue', 'emoji': '🛞', 'label': 'Flat tire / bike issue'},
      {'type': 'break', 'emoji': '☕', 'label': 'Tea / food break'},
      {'type': 'photo', 'emoji': '📸', 'label': 'Photo stop here'},
      {'type': 'regroup', 'emoji': '🤝', 'label': 'Regroup at my pin'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Quick Group Pings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Alert every rider in your room with your live GPS pin.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.6,
                children: presets.map((p) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.pop(ctx);
                      ref.read(rideProvider.notifier).sendQuickPing(
                            p['type']!,
                            p['label']!,
                          );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Text(p['emoji']!,
                              style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p['label']!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmExitRide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.flag_outlined, color: AppColors.rose),
            SizedBox(width: 10),
            Text(
              'End Navigation?',
              style:
                  TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        content: const Text(
          'Stop turn-by-turn navigation and leave this ride?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Riding'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () async {
              Navigator.pop(ctx);
              final notifier = ref.read(rideProvider.notifier);
              final summary = notifier.buildCompletedRideSummary();
              if (summary != null) {
                await ref
                    .read(authProvider.notifier)
                    .recordCompletedRide(summary);
              }
              notifier.leaveRide();
            },
            child: const Text(
              'End Ride',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Set<gmaps.Marker> _buildGoogleMarkers(
    List<Rider> riders,
    double myLat,
    double myLng,
    List<dynamic> route,
    String destName,
  ) {
    final markers = <gmaps.Marker>{
      gmaps.Marker(
        markerId: const gmaps.MarkerId('me'),
        position: gmaps.LatLng(myLat, myLng),
        icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
            gmaps.BitmapDescriptor.hueAzure),
        infoWindow: const gmaps.InfoWindow(title: 'You'),
      ),
    };

    if (route.isNotEmpty) {
      final dest = route.last;
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('destination_pin'),
          position: gmaps.LatLng(dest.lat, dest.lng),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
              gmaps.BitmapDescriptor.hueRose),
          infoWindow: gmaps.InfoWindow(title: destName),
        ),
      );
    }

    for (final r in riders) {
      if (r.id == 'me') continue;
      markers.add(
        gmaps.Marker(
          markerId: gmaps.MarkerId(r.id),
          position: gmaps.LatLng(r.lat, r.lng),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
            r.sos
                ? gmaps.BitmapDescriptor.hueRed
                : gmaps.BitmapDescriptor.hueCyan,
          ),
          infoWindow: gmaps.InfoWindow(
            title: '${r.avatar} ${r.name} (${r.speed} km/h)',
            snippet: 'Battery: ${r.battery}% · ${r.status}',
          ),
          onTap: () => _showRiderDetailDialog(r, myLat, myLng),
        ),
      );
    }

    return markers;
  }

  Set<gmaps.Polyline> _buildGooglePolylines(List<dynamic> route) {
    if (route.length < 2) return {};
    final points = route.map((w) => gmaps.LatLng(w.lat, w.lng)).toList();
    return {
      gmaps.Polyline(
        polylineId: const gmaps.PolylineId('active_nav_route'),
        points: points,
        width: 7,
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
    final steps = room?.steps ?? [];

    final fRoutePoints =
        route.map((w) => latlong.LatLng(w.lat, w.lng)).toList();
    final myPosF = latlong.LatLng(state.myLat, state.myLng);
    final myPosG = gmaps.LatLng(state.myLat, state.myLng);

    final destName = (room != null && room.destinationName.isNotEmpty)
        ? room.destinationName
        : 'Destination';

    final remainingMeters = state.remainingDistanceMeters > 0
        ? state.remainingDistanceMeters
        : (room?.totalDistanceMeters ?? 0.0);
    final remainingSeconds = state.remainingDurationSeconds > 0
        ? state.remainingDurationSeconds
        : (room?.totalDurationSeconds ?? 0.0);

    final currentStep = state.currentStep;
    final nextStep = state.nextStep;
    final maneuverInstruction = state.hasArrived
        ? 'You have arrived at $destName'
        : state.isRerouting
            ? 'Recalculating route...'
            : (currentStep?.instruction ?? 'Continue towards $destName');
    final maneuverDistMeters = state.hasArrived
        ? 0.0
        : (state.distanceToNextStepMeters > 0
            ? state.distanceToNextStepMeters
            : remainingMeters);

    final maneuverIcon = state.hasArrived
        ? Icons.flag
        : state.isRerouting
            ? Icons.sync
            : maneuverIconFor(
                currentStep?.maneuverType ?? 'continue',
                currentStep?.maneuverModifier ?? 'straight',
              );

    // Safely follow rider when live GPS moves
    ref.listen<RideState>(rideProvider, (prev, next) {
      if (_followMe &&
          (prev?.myLat != next.myLat || prev?.myLng != next.myLng)) {
        _moveCamera(
          next.myLat,
          next.myLng,
          bearing: _headingUp ? next.myHeading.toDouble() : 0.0,
        );
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          // 🗺️ MAP ENGINE
          if (_useNativeGoogleMaps)
            gmaps.GoogleMap(
              initialCameraPosition: gmaps.CameraPosition(
                target: myPosG,
                zoom: 16.0,
                tilt: 45.0,
                bearing: _headingUp ? state.myHeading.toDouble() : 0.0,
              ),
              mapType: _googleMapType,
              trafficEnabled: _trafficEnabled,
              buildingsEnabled: true,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              markers: _buildGoogleMarkers(
                  riders, state.myLat, state.myLng, route, destName),
              polylines: _buildGooglePolylines(route),
              onMapCreated: (controller) => _googleMapController = controller,
            )
          else
            fmap.FlutterMap(
              mapController: _fmapController,
              options: fmap.MapOptions(
                initialCenter: myPosF,
                initialZoom: 16.0,
                initialRotation: _headingUp ? -state.myHeading.toDouble() : 0.0,
                onMapReady: () {
                  _fmapReady = true;
                },
                onPositionChanged: (pos, hasGesture) {
                  if (hasGesture && _followMe) {
                    setState(() => _followMe = false);
                  }
                },
              ),
              children: [
                _layerStyle.toTileLayer(),

                // Real road polyline
                if (fRoutePoints.length >= 2)
                  fmap.PolylineLayer(
                    polylines: [
                      fmap.Polyline(
                        points: fRoutePoints,
                        strokeWidth: 10.0,
                        color: AppColors.googleRouteBlue.withValues(alpha: 0.3),
                      ),
                      fmap.Polyline(
                        points: fRoutePoints,
                        strokeWidth: 6.0,
                        color: (room?.isRealRoute ?? true)
                            ? AppColors.googleRouteBlue
                            : AppColors.amber,
                        isDotted: !(room?.isRealRoute ?? true),
                      ),
                    ],
                  ),

                fmap.MarkerLayer(
                  markers: [
                    // Destination Flag Marker
                    if (fRoutePoints.isNotEmpty)
                      fmap.Marker(
                        point: fRoutePoints.last,
                        width: 44,
                        height: 44,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.rose,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 8)
                            ],
                          ),
                          child: const Icon(Icons.flag,
                              color: Colors.white, size: 22),
                        ),
                      ),

                    // Other Real Group Riders
                    ...riders.where((r) => r.id != 'me').map(
                          (r) => fmap.Marker(
                            point: latlong.LatLng(r.lat, r.lng),
                            width: 82,
                            height: 42,
                            child: GestureDetector(
                              onTap: () => _showRiderDetailDialog(
                                  r, state.myLat, state.myLng),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: r.sos
                                        ? AppColors.rose
                                        : (r.status == 'STALE'
                                            ? AppColors.amber
                                            : AppColors.cyan),
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black54, blurRadius: 8)
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(r.avatar,
                                        style: const TextStyle(fontSize: 13)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        r.name.split(' ').first,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                          color: Colors.white,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                    // Live User Navigation Puck (rotates with real GPS heading)
                    fmap.Marker(
                      point: myPosF,
                      width: 48,
                      height: 48,
                      child: Transform.rotate(
                        angle: state.myHeading * 3.1415926535 / 180.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.googleBlue,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 3.5),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 8)
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.navigation,
                                color: Colors.white, size: 22),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

          // 🟢 TOP GOOGLE MAPS TURN-BY-TURN BANNER (tappable for all steps!)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 12,
            right: 12,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => _showDirectionsStepsSheet(
                    steps,
                    state.activeStepIndex,
                    destName,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: state.hasArrived
                          ? AppColors.googleNavGreen
                          : state.isRerouting
                              ? AppColors.googleBlue
                              : AppColors.googleNavDarkGreen,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 16,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(maneuverIcon,
                                    color: Colors.white, size: 34),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!state.hasArrived && !state.isRerouting)
                                      Text(
                                        formatDistance(maneuverDistMeters),
                                        style: const TextStyle(
                                          fontSize: 25,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                    Text(
                                      maneuverInstruction,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.list,
                                  color: Colors.white70, size: 20),
                            ],
                          ),
                        ),
                        if (nextStep != null && !state.hasArrived)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(18)),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  'Then',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  maneuverIconFor(nextStep.maneuverType,
                                      nextStep.maneuverModifier),
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    nextStep.instruction,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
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

                // SOS Emergency Banner
                if (room?.sosActive == true) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.rose,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(color: Colors.black45, blurRadius: 10)
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SOS ACTIVE — ${room?.sosRider ?? 'A rider'} requested help!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (room != null && room.isRealRoute == false) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.6)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.wifi_off, color: AppColors.amber, size: 15),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Offline direct line — reconnect to fetch road turns',
                            style:
                                TextStyle(fontSize: 11, color: AppColors.amber),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                // Live Group Quick Ping Banner
                if (state.latestGroupPing != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.cyan.withValues(alpha: 0.7)),
                      boxShadow: const [
                        BoxShadow(color: Colors.black45, blurRadius: 10)
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          state.latestGroupPing!['avatar']?.toString() ?? '📢',
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${state.latestGroupPing!['riderName'] ?? 'Rider'}: ${state.latestGroupPing!['message'] ?? ''}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (state.latestGroupPing!['lat'] != null &&
                            state.latestGroupPing!['lng'] != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 0),
                            ),
                            onPressed: () {
                              final p = state.latestGroupPing!;
                              final lat = (p['lat'] as num).toDouble();
                              final lng = (p['lng'] as num).toDouble();
                              final who = p['riderName']?.toString() ?? 'Rider';
                              ref.read(rideProvider.notifier).clearLatestPing();
                              ref
                                  .read(rideProvider.notifier)
                                  .rerouteToDestination(
                                    destName: '$who\'s ping',
                                    destLat: lat,
                                    destLng: lng,
                                  );
                            },
                            child: const Text('Route',
                                style: TextStyle(
                                    color: AppColors.cyan,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.close,
                              color: Colors.white70, size: 16),
                          onPressed: () =>
                              ref.read(rideProvider.notifier).clearLatestPing(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 🎛️ FLOATING RIGHT CONTROLS
          Positioned(
            right: 14,
            top: MediaQuery.of(context).padding.top + 148,
            child: Column(
              children: [
                _buildFloatingButton(
                  icon: Icons.search,
                  color: AppColors.googleBlue,
                  tooltip: 'Search / change destination',
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => DestinationSearchSheet(
                        userLat: state.myLat,
                        userLng: state.myLng,
                        onSelectDestination: (place) {
                          ref.read(rideProvider.notifier).rerouteToDestination(
                                destName: place.title,
                                destLat: place.lat,
                                destLng: place.lng,
                              );
                        },
                        onStartNavigationNow: (place) {
                          ref.read(rideProvider.notifier).rerouteToDestination(
                                destName: place.title,
                                destLat: place.lat,
                                destLng: place.lng,
                              );
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: Icons.layers_outlined,
                  color: Colors.white,
                  tooltip: 'Map type',
                  onTap: () => showMapLayerPickerSheet(
                    context: context,
                    currentStyle: _layerStyle,
                    useNativeGoogleMaps: _useNativeGoogleMaps,
                    trafficEnabled: _trafficEnabled,
                    onStyleChanged: (style) =>
                        setState(() => _layerStyle = style),
                    onToggleNativeGoogleMaps: (val) =>
                        setState(() => _useNativeGoogleMaps = val),
                    onToggleTraffic: (val) =>
                        setState(() => _trafficEnabled = val),
                  ),
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: Icons.alt_route,
                  color: Colors.white,
                  tooltip: 'Route overview',
                  onTap: () => _fitRouteOverview(fRoutePoints),
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: _headingUp ? Icons.explore : Icons.north,
                  color: _headingUp ? AppColors.cyan : Colors.white,
                  tooltip: _headingUp ? 'Heading up' : 'North up',
                  onTap: () {
                    setState(() {
                      _headingUp = !_headingUp;
                      _followMe = true;
                    });
                    _moveCamera(
                      state.myLat,
                      state.myLng,
                      zoom: 16.0,
                      bearing: _headingUp ? state.myHeading.toDouble() : 0.0,
                    );
                  },
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: Icons.my_location,
                  color: _followMe ? AppColors.googleBlue : Colors.white,
                  tooltip: 'Re-center',
                  onTap: () {
                    setState(() => _followMe = true);
                    _moveCamera(
                      state.myLat,
                      state.myLng,
                      zoom: 16.5,
                      bearing: _headingUp ? state.myHeading.toDouble() : 0.0,
                    );
                  },
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: state.isVoiceMuted
                      ? Icons.volume_off
                      : Icons.volume_up,
                  color: state.isVoiceMuted ? AppColors.textMuted : Colors.white,
                  tooltip: state.isVoiceMuted
                      ? 'Unmute voice guidance'
                      : 'Mute voice guidance',
                  onTap: () =>
                      ref.read(rideProvider.notifier).toggleVoiceMute(),
                ),
                const SizedBox(height: 10),
                _buildFloatingButton(
                  icon: Icons.campaign_outlined,
                  color: AppColors.amber,
                  tooltip: 'Send quick group ping',
                  onTap: _showQuickPingsSheet,
                ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  backgroundColor: room?.sosActive == true
                      ? Colors.white
                      : AppColors.rose,
                  tooltip: 'Toggle SOS alert',
                  onPressed: () => ref.read(rideProvider.notifier).toggleSOS(),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: room?.sosActive == true
                        ? AppColors.rose
                        : Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // 🏎️ DIGITAL SPEEDOMETER
          Positioned(
            left: 14,
            bottom: 106,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder, width: 2),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 10)
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${state.mySpeed}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const Text(
                    'km/h',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 🏁 BOTTOM GOOGLE MAPS TRIP BAR
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black45,
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton.filled(
                      style:
                          IconButton.styleFrom(backgroundColor: AppColors.rose),
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 22),
                      onPressed: () => _confirmExitRide(context),
                    ),
                    const SizedBox(width: 14),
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
                                state.hasArrived
                                    ? 'Arrived'
                                    : formatDuration(remainingSeconds),
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.emerald,
                                ),
                              ),
                              if (!state.hasArrived) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '(${formatDistance(remainingMeters)})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.hasArrived
                                ? destName
                                : '${formatArrivalTime(remainingSeconds)} · $destName',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => _showRidersBottomSheet(
                          context, riders, state.myLat, state.myLng),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.cyan.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.group,
                                color: AppColors.cyan, size: 18),
                            const SizedBox(width: 5),
                            Text(
                              '${riders.length}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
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

  Widget _buildFloatingButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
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
        tooltip: tooltip,
        icon: Icon(icon, color: color, size: 20),
        onPressed: onTap,
      ),
    );
  }
}
