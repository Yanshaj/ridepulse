import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/route_models.dart';
import '../../data/services/place_search_service.dart';
import 'maneuver_icon.dart';

class RoutePreviewSheet extends StatefulWidget {
  final PlaceSearchResult destination;
  final List<RouteOption> routes;
  final int selectedRouteIndex;
  final TravelMode travelMode;
  final bool isLoading;
  final VoidCallback onClose;
  final ValueChanged<TravelMode> onTravelModeChanged;
  final ValueChanged<int> onSelectRoute;
  final VoidCallback onStartNavigation;
  final VoidCallback onCreateGroupRide;

  const RoutePreviewSheet({
    super.key,
    required this.destination,
    required this.routes,
    required this.selectedRouteIndex,
    required this.travelMode,
    required this.isLoading,
    required this.onClose,
    required this.onTravelModeChanged,
    required this.onSelectRoute,
    required this.onStartNavigation,
    required this.onCreateGroupRide,
  });

  @override
  State<RoutePreviewSheet> createState() => _RoutePreviewSheetState();
}

class _RoutePreviewSheetState extends State<RoutePreviewSheet> {
  bool _showSteps = false;

  IconData _modeIcon(TravelMode mode) {
    switch (mode) {
      case TravelMode.driving:
        return Icons.directions_car;
      case TravelMode.motorcycle:
        return Icons.two_wheeler;
      case TravelMode.cycling:
        return Icons.pedal_bike;
      case TravelMode.walking:
        return Icons.directions_walk;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedRoute = widget.routes.isNotEmpty
        ? widget.routes[
            widget.selectedRouteIndex.clamp(0, widget.routes.length - 1)]
        : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * (_showSteps ? 0.72 : 0.48),
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Destination Header
              Row(
                children: [
                  const Icon(Icons.location_on,
                      color: AppColors.rose, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.destination.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.destination.subtitle.isNotEmpty)
                          Text(
                            widget.destination.subtitle,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Travel Mode Selector Chips (Google Maps style)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: TravelMode.values.map((mode) {
                    final active = widget.travelMode == mode;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(
                          _modeIcon(mode),
                          size: 16,
                          color: active ? Colors.white : AppColors.textSecondary,
                        ),
                        label: Text(
                          mode.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                        selected: active,
                        selectedColor: AppColors.googleBlue,
                        backgroundColor: AppColors.card,
                        side: BorderSide(
                          color: active
                              ? AppColors.googleBlue
                              : AppColors.cardBorder,
                        ),
                        onSelected: (_) => widget.onTravelModeChanged(mode),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              if (widget.isLoading) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.googleBlue,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Finding best road routes...',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ] else if (selectedRoute != null) ...[
                if (!selectedRoute.isRealRoute)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.45)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.wifi_off, color: AppColors.amber, size: 15),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Offline estimate — road routing server unreachable.',
                            style:
                                TextStyle(fontSize: 11, color: AppColors.amber),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Alternative Routes Strip
                SizedBox(
                  height: 76,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.routes.length,
                    itemBuilder: (context, index) {
                      final r = widget.routes[index];
                      final isSelected = index == widget.selectedRouteIndex;
                      return GestureDetector(
                        onTap: () => widget.onSelectRoute(index),
                        child: Container(
                          width: widget.routes.length == 1
                              ? MediaQuery.of(context).size.width - 32
                              : 215,
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.googleBlue.withValues(alpha: 0.18)
                                : AppColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.googleBlue
                                  : AppColors.cardBorder,
                              width: isSelected ? 1.8 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    formatDuration(r.totalDurationSeconds),
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: isSelected
                                          ? AppColors.emerald
                                          : Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatDistance(r.totalDistanceMeters),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (index == 0 && widget.routes.length > 1)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.emerald
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Best',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.emerald,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                r.summary,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Expandable Step-by-Step Preview
                if (_showSteps && selectedRoute.steps.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Flexible(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: selectedRoute.steps.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          color: AppColors.cardBorder,
                          indent: 48,
                        ),
                        itemBuilder: (_, idx) {
                          final step = selectedRoute.steps[idx];
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              maneuverIconFor(
                                  step.maneuverType, step.maneuverModifier),
                              color: AppColors.cyan,
                              size: 20,
                            ),
                            title: Text(
                              step.instruction,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                            trailing: step.distanceMeters > 0
                                ? Text(
                                    formatDistance(step.distanceMeters),
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Action Buttons Row (Start / Steps / Group Ride)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.googleNavGreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          icon: const Icon(Icons.navigation,
                              color: Colors.white, size: 18),
                          label: const Text(
                            'Start',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          onPressed: widget.onStartNavigation,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: AppColors.googleBlue, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          icon: const Icon(Icons.group_add,
                              color: AppColors.googleBlue, size: 18),
                          label: const Text(
                            'Group Ride',
                            style: TextStyle(
                              color: AppColors.googleBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          onPressed: widget.onCreateGroupRide,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      style: IconButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        minimumSize: const Size(46, 46),
                      ),
                      tooltip: _showSteps ? 'Hide steps' : 'Preview steps',
                      icon: Icon(
                        _showSteps ? Icons.expand_more : Icons.list_alt,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _showSteps = !_showSteps),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
