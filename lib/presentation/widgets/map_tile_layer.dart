import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import '../../core/constants/app_colors.dart';

enum MapLayerStyle {
  street('Default', 'Clean road map with labels', Icons.map_outlined),
  dark('Dark', 'Night cockpit navigation', Icons.dark_mode_outlined),
  satellite('Satellite', 'Aerial imagery', Icons.satellite_alt_outlined),
  terrain('Terrain', 'Topographic contours & hills', Icons.terrain_outlined),
  osm('Standard OSM', 'Detailed OpenStreetMap roads', Icons.layers_outlined);

  final String label;
  final String subtitle;
  final IconData icon;

  const MapLayerStyle(this.label, this.subtitle, this.icon);

  String get urlTemplate {
    switch (this) {
      case MapLayerStyle.street:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
      case MapLayerStyle.dark:
      case MapLayerStyle.osm:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
      case MapLayerStyle.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case MapLayerStyle.terrain:
        return 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png';
    }
  }

  List<String> get subdomains {
    switch (this) {
      case MapLayerStyle.terrain:
        return const ['a', 'b', 'c'];
      case MapLayerStyle.street:
      case MapLayerStyle.dark:
      case MapLayerStyle.satellite:
      case MapLayerStyle.osm:
        return const [];
    }
  }

  bool get isDark =>
      this == MapLayerStyle.dark || this == MapLayerStyle.satellite;

  /// Night-mode color filter that turns OSM tiles into crisp Google Maps Dark Mode
  /// while keeping every street name, highway shield, and POI label readable.
  static const ColorFilter _darkModeFilter = ColorFilter.matrix(<double>[
    -0.82, 0, 0, 0, 215,
    0, -0.78, 0, 0, 212,
    0, 0, -0.68, 0, 218,
    0, 0, 0, 1, 0,
  ]);

  fmap.TileLayer toTileLayer() {
    final isDarkFiltered = this == MapLayerStyle.dark;
    return fmap.TileLayer(
      urlTemplate: urlTemplate,
      subdomains: subdomains,
      maxZoom: this == MapLayerStyle.terrain ? 17 : 19,
      userAgentPackageName: 'com.ridepulse.app.groupRideFlutter',
      tileBuilder: isDarkFiltered
          ? (context, tileWidget, tile) =>
              ColorFiltered(colorFilter: _darkModeFilter, child: tileWidget)
          : null,
    );
  }
}

Future<void> showMapLayerPickerSheet({
  required BuildContext context,
  required MapLayerStyle currentStyle,
  required ValueChanged<MapLayerStyle> onStyleChanged,
  bool? useNativeGoogleMaps,
  ValueChanged<bool>? onToggleNativeGoogleMaps,
  bool? trafficEnabled,
  ValueChanged<bool>? onToggleTraffic,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        var selected = currentStyle;
        var nativeVal = useNativeGoogleMaps ?? false;
        var trafficVal = trafficEnabled ?? true;

        return SafeArea(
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
                  'Map Type',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.15,
                  children: MapLayerStyle.values.map((style) {
                    final isActive = selected == style && !nativeVal;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        selected = style;
                        nativeVal = false;
                        onStyleChanged(style);
                        if (onToggleNativeGoogleMaps != null) {
                          onToggleNativeGoogleMaps(false);
                        }
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.googleBlue.withValues(alpha: 0.2)
                              : AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isActive
                                ? AppColors.googleBlue
                                : AppColors.cardBorder,
                            width: isActive ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              style.icon,
                              color: isActive
                                  ? AppColors.googleBlue
                                  : Colors.white70,
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              style.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isActive
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isActive ? Colors.white : Colors.white70,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (onToggleNativeGoogleMaps != null ||
                    onToggleTraffic != null) ...[
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.cardBorder),
                ],
                if (onToggleNativeGoogleMaps != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.public, color: AppColors.cyan),
                    title: const Text(
                      'Native Google Maps SDK',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Requires an active Google Maps API key with billing',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                    value: nativeVal,
                    onChanged: (val) {
                      setSheetState(() => nativeVal = val);
                      onToggleNativeGoogleMaps(val);
                    },
                  ),
                if (onToggleTraffic != null && nativeVal)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.traffic,
                        color: AppColors.trafficOrange),
                    title: const Text(
                      'Live Traffic Layer',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Available on Native Google Maps SDK',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                    value: trafficVal,
                    onChanged: (val) {
                      setSheetState(() => trafficVal = val);
                      onToggleTraffic(val);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
