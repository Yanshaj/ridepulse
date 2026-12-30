import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PlaceSearchResult {
  final String title;
  final String subtitle;
  final double lat;
  final double lng;
  final String category;
  final double? distanceKm;

  PlaceSearchResult({
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
    this.category = 'poi',
    this.distanceKm,
  });

  PlaceSearchResult copyWithDistance(double? dist) {
    return PlaceSearchResult(
      title: title,
      subtitle: subtitle,
      lat: lat,
      lng: lng,
      category: category,
      distanceKm: dist,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'lat': lat,
        'lng': lng,
        'category': category,
      };

  factory PlaceSearchResult.fromJson(Map<String, dynamic> json) =>
      PlaceSearchResult(
        title: json['title'] as String? ?? 'Location',
        subtitle: json['subtitle'] as String? ?? '',
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        category: json['category'] as String? ?? 'poi',
      );
}

class PlaceSearchService {
  static const String _recentKey = 'ridepulse_recent_places_v1';
  static const String _favoritesKey = 'ridepulse_favorite_places_v1';
  static const Map<String, String> _nominatimHeaders = {
    'User-Agent': 'RidePulseGroupNavigationApp/1.0 (group-ride-navigation)',
  };

  // Curated fallback destinations used only when query is empty or device is offline.
  static final List<PlaceSearchResult> popularDestinations = [
    PlaceSearchResult(
      title: 'Manali Mall Road & Solang',
      subtitle: 'Himachal Pradesh, India · Himalayan Gateway',
      lat: 32.2396,
      lng: 77.1887,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Tiger Point Lonavala',
      subtitle: 'Maharashtra, India · Western Ghats Lookout',
      lat: 18.7557,
      lng: 73.4091,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Vagator Beach & Hilltop',
      subtitle: 'North Goa, India · Coastal Highway',
      lat: 15.6030,
      lng: 73.7336,
      category: 'coastal',
    ),
    PlaceSearchResult(
      title: 'Khardung La Pass Summit',
      subtitle: 'Ladakh, India · 17,982 ft Mountain Pass',
      lat: 34.2787,
      lng: 77.6047,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Taj Mahal',
      subtitle: 'Dharmapuri, Forest Colony, Agra, Uttar Pradesh',
      lat: 27.1751,
      lng: 78.0421,
      category: 'landmark',
    ),
    PlaceSearchResult(
      title: 'India Gate',
      subtitle: 'Rajpath, India Gate, New Delhi, Delhi',
      lat: 28.6129,
      lng: 77.2295,
      category: 'landmark',
    ),
    PlaceSearchResult(
      title: 'Gateway of India',
      subtitle: 'Apollo Bandar, Colaba, Mumbai, Maharashtra',
      lat: 18.9220,
      lng: 72.8347,
      category: 'landmark',
    ),
    PlaceSearchResult(
      title: 'Indira Gandhi International Airport (DEL)',
      subtitle: 'New Delhi, Delhi 110037',
      lat: 28.5562,
      lng: 77.1000,
      category: 'airport',
    ),
    PlaceSearchResult(
      title: 'Chhatrapati Shivaji Maharaj Airport (BOM)',
      subtitle: 'Sahar, Mumbai, Maharashtra 400099',
      lat: 19.0896,
      lng: 72.8656,
      category: 'airport',
    ),
    PlaceSearchResult(
      title: 'Hawa Mahal & Old City',
      subtitle: 'Badi Choupad, J.D.A. Market, Jaipur, Rajasthan',
      lat: 26.9239,
      lng: 75.8267,
      category: 'landmark',
    ),
    PlaceSearchResult(
      title: 'Rishikesh Laxman Jhula',
      subtitle: 'Tehri Garhwal, Uttarakhand · Ganga River Route',
      lat: 30.1364,
      lng: 78.3308,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Shimla Ridge & Mall Road',
      subtitle: 'The Ridge, Shimla, Himachal Pradesh',
      lat: 31.1048,
      lng: 77.1734,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Ooty Doddabetta Peak',
      subtitle: 'Nilgiris, Tamil Nadu · South India Ghats',
      lat: 11.4011,
      lng: 76.7360,
      category: 'mountain',
    ),
    PlaceSearchResult(
      title: 'Munnar Tea Gardens',
      subtitle: 'Idukki District, Kerala · Misty Ghats',
      lat: 10.0889,
      lng: 77.0595,
      category: 'mountain',
    ),
  ];

  static double calculateDistanceKm(
      double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  /// Load persisted recent search destinations.
  Future<List<PlaceSearchResult>> loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recentKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) =>
              PlaceSearchResult.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Persist a selected place at the top of recent searches (max 10).
  Future<void> saveRecentSearch(PlaceSearchResult place) async {
    try {
      final existing = await loadRecentSearches();
      existing.removeWhere((p) =>
          p.title.toLowerCase() == place.title.toLowerCase() &&
          (p.lat - place.lat).abs() < 0.001 &&
          (p.lng - place.lng).abs() < 0.001);
      existing.insert(0, place);
      final trimmed = existing.take(10).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recentKey,
        jsonEncode(trimmed.map((p) => p.toJson()).toList()),
      );
    } catch (_) {
      // Ignore persistence errors in restricted/test environments
    }
  }

  Future<void> clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentKey);
    } catch (_) {}
  }

  /// Load saved favorite shortcuts (e.g. 'home', 'work').
  Future<Map<String, PlaceSearchResult>> loadFavoritePlaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_favoritesKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final out = <String, PlaceSearchResult>{};
      decoded.forEach((k, v) {
        if (v is Map) {
          out[k] = PlaceSearchResult.fromJson(Map<String, dynamic>.from(v));
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  /// Save a place shortcut under a slot ('home' or 'work').
  Future<void> saveFavoritePlace(String slot, PlaceSearchResult place) async {
    try {
      final existing = await loadFavoritePlaces();
      existing[slot] = place;
      final prefs = await SharedPreferences.getInstance();
      final encoded = existing.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_favoritesKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<void> removeFavoritePlace(String slot) async {
    try {
      final existing = await loadFavoritePlaces();
      existing.remove(slot);
      final prefs = await SharedPreferences.getInstance();
      final encoded = existing.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_favoritesKey, jsonEncode(encoded));
    } catch (_) {}
  }

  /// Reverse geocode any map coordinate to a real place name & address.
  Future<PlaceSearchResult> reverseGeocode(double lat, double lng) async {
    // 1. Nominatim reverse geocoding (detailed street/area/city address)
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=$lat&lon=$lng&format=json&addressdetails=1&zoom=18',
      );
      final response = await http
          .get(uri, headers: _nominatimHeaders)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>? ?? {};
        final name = (data['name'] as String?)?.trim();
        final road = (addr['road'] as String?)?.trim();
        final suburb = (addr['suburb'] ??
                addr['neighbourhood'] ??
                addr['village'] ??
                addr['town'] ??
                addr['city_district'])
            ?.toString()
            .trim();
        final city = (addr['city'] ?? addr['county'] ?? addr['state_district'])
            ?.toString()
            .trim();
        final state = (addr['state'] as String?)?.trim();
        final country = (addr['country'] as String?)?.trim();

        final title = (name != null && name.isNotEmpty)
            ? name
            : (road != null && road.isNotEmpty
                ? road
                : (suburb != null && suburb.isNotEmpty
                    ? suburb
                    : (city ?? 'Dropped Pin')));

        final subtitleParts = <String>[
          if (road != null && road.isNotEmpty && road != title) road,
          if (suburb != null && suburb.isNotEmpty && suburb != title) suburb,
          if (city != null && city.isNotEmpty && city != title) city,
          if (state != null && state.isNotEmpty) state,
          if (country != null && country.isNotEmpty) country,
        ];

        return PlaceSearchResult(
          title: title,
          subtitle: subtitleParts.isNotEmpty
              ? subtitleParts.join(', ')
              : '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
          lat: lat,
          lng: lng,
          category: 'poi',
        );
      }
    } catch (e) {
      debugPrint('[PlaceSearch] Nominatim reverse geocode error: $e');
    }

    // 2. Photon reverse geocoding fallback
    try {
      final uri =
          Uri.parse('https://photon.komoot.io/reverse?lat=$lat&lon=$lng');
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final features = data['features'] as List? ?? [];
        if (features.isNotEmpty) {
          final parsed = _parsePhotonFeature(
              features.first as Map<String, dynamic>);
          if (parsed != null) return parsed;
        }
      }
    } catch (e) {
      debugPrint('[PlaceSearch] Photon reverse geocode error: $e');
    }

    return PlaceSearchResult(
      title: 'Dropped Pin',
      subtitle: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
      lat: lat,
      lng: lng,
      category: 'poi',
    );
  }

  /// Search real nearby POIs around a coordinate (Google Maps explore chips).
  Future<List<PlaceSearchResult>> searchNearby({
    required String category,
    required double lat,
    required double lng,
    double radiusDeg = 0.08,
    int limit = 15,
  }) async {
    final queryKeyword = switch (category) {
      'fuel' => 'petrol pump fuel station',
      'restaurant' => 'restaurant',
      'cafe' => 'cafe coffee',
      'hospital' => 'hospital clinic',
      'parking' => 'parking',
      'atm' => 'atm bank',
      'hotel' => 'hotel',
      _ => category,
    };

    final nominatimAmenity = switch (category) {
      'fuel' => 'fuel',
      'restaurant' => 'restaurant',
      'cafe' => 'cafe',
      'hospital' => 'hospital',
      'parking' => 'parking',
      'atm' => 'atm',
      'hotel' => 'hotel',
      _ => queryKeyword,
    };

    final results = <PlaceSearchResult>[];

    // 1. Bounded Nominatim search around viewport (accurate nearby POIs)
    try {
      final left = (lng - radiusDeg).toStringAsFixed(4);
      final right = (lng + radiusDeg).toStringAsFixed(4);
      final top = (lat + radiusDeg).toStringAsFixed(4);
      final bottom = (lat - radiusDeg).toStringAsFixed(4);
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeComponent(nominatimAmenity)}'
        '&format=json&addressdetails=1&bounded=1'
        '&viewbox=$left,$top,$right,$bottom&limit=$limit',
      );
      final response = await http
          .get(uri, headers: _nominatimHeaders)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List? ?? [];
        for (final item in list) {
          final parsed =
              _parseNominatimItem(item as Map<String, dynamic>, fallbackCat: category);
          if (parsed != null) results.add(parsed);
        }
      }
    } catch (e) {
      debugPrint('[PlaceSearch] Nearby Nominatim error: $e');
    }

    // 2. Fallback to location-biased Photon search
    if (results.isEmpty) {
      try {
        final uri = Uri.parse(
          'https://photon.komoot.io/api/'
          '?q=${Uri.encodeComponent(queryKeyword)}'
          '&lat=$lat&lon=$lng&limit=$limit',
        );
        final response =
            await http.get(uri).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final features = data['features'] as List? ?? [];
          for (final item in features) {
            final parsed = _parsePhotonFeature(
              item as Map<String, dynamic>,
              overrideCategory: category,
            );
            if (parsed != null) results.add(parsed);
          }
        }
      } catch (e) {
        debugPrint('[PlaceSearch] Nearby Photon error: $e');
      }
    }

    return _filterAndSortDestinations(results, lat, lng, null);
  }

  /// Live place autocomplete using location-biased Photon API with Nominatim fallback.
  Future<List<PlaceSearchResult>> searchPlaces(
    String query, {
    double? userLat,
    double? userLng,
    String? categoryFilter,
  }) async {
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) {
      return _filterAndSortDestinations(
          popularDestinations, userLat, userLng, categoryFilter);
    }

    List<PlaceSearchResult> results = [];

    // 1. Try Photon API with real user location bias
    try {
      final locationBias = (userLat != null && userLng != null)
          ? '&lat=$userLat&lon=$userLng'
          : '';
      final uri = Uri.parse(
        'https://photon.komoot.io/api/?q=${Uri.encodeComponent(cleanQuery)}&limit=12$locationBias',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final features = data['features'] as List? ?? [];

        for (final item in features) {
          final parsed =
              _parsePhotonFeature(item as Map<String, dynamic>);
          if (parsed != null) {
            results.add(parsed);
          }
        }
      }
    } catch (e) {
      debugPrint('[PlaceSearch] Photon search error: $e');
    }

    // 2. Fallback to Nominatim if Photon returned no results
    if (results.isEmpty) {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/search'
          '?q=${Uri.encodeComponent(cleanQuery)}&format=json&addressdetails=1&limit=10',
        );
        final response = await http
            .get(uri, headers: _nominatimHeaders)
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final list = jsonDecode(response.body) as List? ?? [];
          for (final item in list) {
            final parsed =
                _parseNominatimItem(item as Map<String, dynamic>);
            if (parsed != null) results.add(parsed);
          }
        }
      } catch (e) {
        debugPrint('[PlaceSearch] Nominatim search error: $e');
      }
    }

    // 3. Offline curated fallback only when network yielded nothing
    if (results.isEmpty) {
      final qLower = cleanQuery.toLowerCase();
      results = popularDestinations.where((p) {
        return p.title.toLowerCase().contains(qLower) ||
            p.subtitle.toLowerCase().contains(qLower);
      }).toList();
    }

    return _filterAndSortDestinations(
        results, userLat, userLng, categoryFilter);
  }

  PlaceSearchResult? _parsePhotonFeature(
    Map<String, dynamic> item, {
    String? overrideCategory,
  }) {
    final props = item['properties'] as Map<String, dynamic>? ?? {};
    final geometry = item['geometry'] as Map<String, dynamic>? ?? {};
    final coords = geometry['coordinates'] as List? ?? [];

    if (coords.length < 2) return null;
    final double lng = (coords[0] as num).toDouble();
    final double lat = (coords[1] as num).toDouble();

    final String name = props['name']?.toString() ??
        props['street']?.toString() ??
        props['city']?.toString() ??
        'Location';

    final List<String> subParts = [];
    if (props['street'] != null && props['street'].toString() != name) {
      subParts.add(props['street'].toString());
    }
    if (props['district'] != null && props['district'].toString() != name) {
      subParts.add(props['district'].toString());
    }
    if (props['city'] != null && props['city'].toString() != name) {
      subParts.add(props['city'].toString());
    }
    if (props['state'] != null) {
      subParts.add(props['state'].toString());
    }
    if (props['country'] != null) {
      subParts.add(props['country'].toString());
    }

    final subtitle = subParts.isNotEmpty
        ? subParts.join(', ')
        : (props['osm_value']?.toString() ?? '');

    String cat = overrideCategory ?? 'poi';
    if (overrideCategory == null) {
      final osmValue = (props['osm_value'] ?? '').toString().toLowerCase();
      final osmKey = (props['osm_key'] ?? '').toString().toLowerCase();
      if (osmKey == 'aeroway' || osmValue.contains('airport')) {
        cat = 'airport';
      } else if (osmKey == 'natural' ||
          osmValue.contains('peak') ||
          osmValue.contains('mountain')) {
        cat = 'mountain';
      } else if (osmValue.contains('beach') || osmValue.contains('coast')) {
        cat = 'coastal';
      } else if (osmKey == 'historic' || osmKey == 'tourism') {
        cat = 'landmark';
      } else if (osmKey == 'amenity' && osmValue.contains('fuel')) {
        cat = 'fuel';
      } else if (osmKey == 'amenity' &&
          (osmValue.contains('restaurant') || osmValue.contains('fast_food'))) {
        cat = 'restaurant';
      } else if (osmKey == 'amenity' && osmValue.contains('cafe')) {
        cat = 'cafe';
      } else if (osmKey == 'amenity' && osmValue.contains('hospital')) {
        cat = 'hospital';
      } else if (osmKey == 'amenity' && osmValue.contains('parking')) {
        cat = 'parking';
      } else if (osmKey == 'amenity' &&
          (osmValue.contains('atm') || osmValue.contains('bank'))) {
        cat = 'atm';
      } else if (osmKey == 'place') {
        cat = 'city';
      }
    }

    return PlaceSearchResult(
      title: name,
      subtitle: subtitle,
      lat: lat,
      lng: lng,
      category: cat,
    );
  }

  PlaceSearchResult? _parseNominatimItem(
    Map<String, dynamic> item, {
    String? fallbackCat,
  }) {
    final lat = double.tryParse(item['lat']?.toString() ?? '');
    final lng = double.tryParse(item['lon']?.toString() ?? '');
    if (lat == null || lng == null) return null;

    final displayName = item['display_name']?.toString() ?? '';
    final parts = displayName.split(',');
    final rawName = (item['name'] as String?)?.trim();
    final title = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (parts.isNotEmpty ? parts.first.trim() : displayName);
    final subtitle = parts.length > 1
        ? parts.sublist(1).take(3).join(',').trim()
        : '';

    return PlaceSearchResult(
      title: title,
      subtitle: subtitle,
      lat: lat,
      lng: lng,
      category: fallbackCat ?? item['type']?.toString() ?? 'poi',
    );
  }

  static List<PlaceSearchResult> _filterAndSortDestinations(
    List<PlaceSearchResult> list,
    double? userLat,
    double? userLng,
    String? categoryFilter,
  ) {
    var filtered = list;
    if (categoryFilter != null &&
        categoryFilter.isNotEmpty &&
        categoryFilter != 'all') {
      filtered = filtered.where((p) => p.category == categoryFilter).toList();
    }

    return filtered.map((p) {
      double? dist;
      if (userLat != null && userLng != null) {
        dist = calculateDistanceKm(userLat, userLng, p.lat, p.lng);
      }
      return p.copyWithDistance(dist);
    }).toList()
      ..sort((a, b) {
        if (a.distanceKm != null && b.distanceKm != null) {
          return a.distanceKm!.compareTo(b.distanceKm!);
        }
        return 0;
      });
  }
}
