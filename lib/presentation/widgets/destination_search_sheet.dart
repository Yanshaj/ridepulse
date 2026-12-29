import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/place_search_service.dart';

class DestinationSearchSheet extends StatefulWidget {
  final double userLat;
  final double userLng;
  final Function(PlaceSearchResult place) onSelectDestination;
  final Function(PlaceSearchResult place)? onStartNavigationNow;
  final Function(PlaceSearchResult place)? onPreviewDirections;

  const DestinationSearchSheet({
    super.key,
    required this.userLat,
    required this.userLng,
    required this.onSelectDestination,
    this.onStartNavigationNow,
    this.onPreviewDirections,
  });

  @override
  State<DestinationSearchSheet> createState() => _DestinationSearchSheetState();
}

class _DestinationSearchSheetState extends State<DestinationSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  final PlaceSearchService _searchService = PlaceSearchService();
  Timer? _debounceTimer;

  bool _isLoading = false;
  String _selectedCategory = 'all';
  List<PlaceSearchResult> _results = [];
  List<PlaceSearchResult> _recentPlaces = [];
  PlaceSearchResult? _selectedPlace;

  final List<Map<String, String>> _categories = [
    {'key': 'all', 'label': 'All'},
    {'key': 'fuel', 'label': '⛽ Fuel'},
    {'key': 'restaurant', 'label': '🍽️ Food'},
    {'key': 'cafe', 'label': '☕ Cafes'},
    {'key': 'hospital', 'label': '🏥 Hospital'},
    {'key': 'parking', 'label': '🅿️ Parking'},
    {'key': 'mountain', 'label': '🏔️ Mountains'},
    {'key': 'landmark', 'label': '🏛️ Landmarks'},
    {'key': 'airport', 'label': '✈️ Airports'},
  ];

  static const Set<String> _nearbyCategories = {
    'fuel',
    'restaurant',
    'cafe',
    'hospital',
    'parking',
    'atm',
    'hotel',
  };

  @override
  void initState() {
    super.initState();
    _loadInitialDestinations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialDestinations() async {
    setState(() => _isLoading = true);
    final recents = await _searchService.loadRecentSearches();
    final places = await _searchService.searchPlaces(
      '',
      userLat: widget.userLat,
      userLng: widget.userLng,
      categoryFilter: _selectedCategory,
    );
    if (mounted) {
      setState(() {
        _recentPlaces = recents.map((p) {
          final dist = PlaceSearchService.calculateDistanceKm(
              widget.userLat, widget.userLng, p.lat, p.lng);
          return p.copyWithDistance(dist);
        }).toList();
        _results = places;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _isLoading = true);

      List<PlaceSearchResult> places;
      if (query.trim().isEmpty && _nearbyCategories.contains(_selectedCategory)) {
        places = await _searchService.searchNearby(
          category: _selectedCategory,
          lat: widget.userLat,
          lng: widget.userLng,
        );
      } else {
        places = await _searchService.searchPlaces(
          query,
          userLat: widget.userLat,
          userLng: widget.userLng,
          categoryFilter: _nearbyCategories.contains(_selectedCategory)
              ? null
              : _selectedCategory,
        );
      }

      if (mounted) {
        setState(() {
          _results = places;
          _isLoading = false;
        });
      }
    });
  }

  void _onCategorySelected(String catKey) {
    setState(() {
      _selectedCategory = catKey;
    });
    _onSearchChanged(_searchController.text);
  }

  Future<void> _recordAndRun(
    PlaceSearchResult place,
    VoidCallback action,
  ) async {
    await _searchService.saveRecentSearch(place);
    if (!mounted) return;
    Navigator.pop(context);
    action();
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'mountain':
        return Icons.terrain;
      case 'coastal':
        return Icons.beach_access;
      case 'landmark':
        return Icons.account_balance;
      case 'airport':
        return Icons.flight_takeoff;
      case 'fuel':
        return Icons.local_gas_station;
      case 'restaurant':
        return Icons.restaurant;
      case 'cafe':
        return Icons.local_cafe;
      case 'hospital':
        return Icons.local_hospital;
      case 'parking':
        return Icons.local_parking;
      case 'atm':
        return Icons.atm;
      case 'city':
        return Icons.location_city;
      default:
        return Icons.place;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'mountain':
        return AppColors.cyan;
      case 'coastal':
        return AppColors.googleRouteBlue;
      case 'landmark':
        return AppColors.amber;
      case 'airport':
        return AppColors.purple;
      case 'fuel':
      case 'hospital':
        return AppColors.rose;
      case 'restaurant':
      case 'cafe':
        return AppColors.trafficOrange;
      case 'parking':
        return AppColors.googleBlue;
      default:
        return AppColors.emerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showRecents = _searchController.text.trim().isEmpty &&
        _selectedCategory == 'all' &&
        _recentPlaces.isNotEmpty;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header Bar & Search Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: const [
                        BoxShadow(color: Colors.black38, blurRadius: 8)
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Search any place, street, or city...',
                        hintStyle: const TextStyle(
                            color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search,
                            color: AppColors.googleBlue, size: 22),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close,
                                    color: AppColors.textMuted, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  style:
                      IconButton.styleFrom(backgroundColor: AppColors.surface),
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Category Filter Chips
          SizedBox(
            height: 42,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat['key'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      cat['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color:
                            isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) _onCategorySelected(cat['key']!);
                    },
                    selectedColor: AppColors.googleBlue.withValues(alpha: 0.35),
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.googleBlue
                          : AppColors.cardBorder,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Recent Searches Section
          if (showRecents) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'RECENT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: AppColors.textMuted,
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await _searchService.clearRecentSearches();
                      if (mounted) setState(() => _recentPlaces = []);
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 0),
                    ),
                    child: const Text('Clear',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.cyan)),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _recentPlaces.length,
                itemBuilder: (context, i) {
                  final p = _recentPlaces[i];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.history,
                          size: 16, color: AppColors.textSecondary),
                      label: Text(
                        p.title,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.cardBorder),
                      onPressed: () => setState(() => _selectedPlace = p),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
          ],

          // Section Title & Loader
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _searchController.text.isNotEmpty
                      ? 'SEARCH RESULTS (${_results.length})'
                      : _nearbyCategories.contains(_selectedCategory)
                          ? 'NEARBY ${_selectedCategory.toUpperCase()} (${_results.length})'
                          : 'POPULAR DESTINATIONS',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: AppColors.textMuted,
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.googleBlue),
                  ),
              ],
            ),
          ),

          // Results List
          Expanded(
            child: _results.isEmpty && !_isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_off,
                            size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          _searchController.text.isNotEmpty
                              ? 'No places found for "${_searchController.text}"'
                              : 'No nearby results found',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Try searching city name, street, or landmark',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final place = _results[index];
                      final isSelected = _selectedPlace?.title == place.title &&
                          _selectedPlace?.lat == place.lat;
                      final catColor = _getCategoryColor(place.category);
                      final catIcon = _getCategoryIcon(place.category);

                      return Card(
                        color: isSelected
                            ? AppColors.googleBlue.withValues(alpha: 0.15)
                            : AppColors.surface,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.googleBlue
                                : AppColors.cardBorder,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() => _selectedPlace = place);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: catColor.withValues(alpha: 0.4)),
                                  ),
                                  child:
                                      Icon(catIcon, color: catColor, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        place.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        place.subtitle,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (place.distanceKm != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      place.distanceKm! < 1
                                          ? '${(place.distanceKm! * 1000).round()} m'
                                          : place.distanceKm! > 1000
                                              ? '${(place.distanceKm! / 1000).toStringAsFixed(1)}k km'
                                              : '${place.distanceKm!.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.cyan,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.directions,
                                      color: AppColors.googleBlue, size: 22),
                                  tooltip: 'Directions',
                                  onPressed: () {
                                    _recordAndRun(place, () {
                                      if (widget.onPreviewDirections != null) {
                                        widget.onPreviewDirections!(place);
                                      } else if (widget.onStartNavigationNow !=
                                          null) {
                                        widget.onStartNavigationNow!(place);
                                      } else {
                                        widget.onSelectDestination(place);
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Bottom Action Panel when a place is selected
          if (_selectedPlace != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border.all(
                    color: AppColors.googleBlue.withValues(alpha: 0.4)),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 16)
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.near_me,
                            color: AppColors.googleBlue, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selectedPlace!.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_selectedPlace!.distanceKm != null)
                          Text(
                            _selectedPlace!.distanceKm! < 1
                                ? '${(_selectedPlace!.distanceKm! * 1000).round()} m away'
                                : '${_selectedPlace!.distanceKm!.toStringAsFixed(1)} km away',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.emerald,
                            ),
                          ),
                      ],
                    ),
                    if (_selectedPlace!.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _selectedPlace!.subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (widget.onPreviewDirections != null) ...[
                          Expanded(
                            child: SizedBox(
                              height: 46,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.googleBlue,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                icon: const Icon(Icons.directions,
                                    color: Colors.white, size: 18),
                                label: const Text(
                                  'Directions',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                onPressed: () {
                                  final place = _selectedPlace!;
                                  _recordAndRun(place, () {
                                    widget.onPreviewDirections!(place);
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.googleNavGreen,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.navigation,
                                  color: Colors.white, size: 18),
                              label: const Text(
                                'Start',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              onPressed: () {
                                final place = _selectedPlace!;
                                _recordAndRun(place, () {
                                  if (widget.onStartNavigationNow != null) {
                                    widget.onStartNavigationNow!(place);
                                  } else {
                                    widget.onSelectDestination(place);
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: AppColors.cyan, width: 1.4),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.group_add,
                                  color: AppColors.cyan, size: 17),
                              label: const Text(
                                'Group',
                                style: TextStyle(
                                  color: AppColors.cyan,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              onPressed: () {
                                final place = _selectedPlace!;
                                _recordAndRun(place, () {
                                  widget.onSelectDestination(place);
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
