import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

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
}

class PlaceSearchService {
  // Built-in curated popular & touring destinations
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

  static double calculateDistanceKm(double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  /// Live place search using Photon API (OpenStreetMap data) with Nominatim fallback
  Future<List<PlaceSearchResult>> searchPlaces(
    String query, {
    double? userLat,
    double? userLng,
    String? categoryFilter,
  }) async {
    final cleanQuery = query.trim();

    // If query is empty, return popular destinations filtered by category
    if (cleanQuery.isEmpty) {
      return _filterAndSortDestinations(popularDestinations, userLat, userLng, categoryFilter);
    }

    List<PlaceSearchResult> results = [];

    // 1. Try Photon API (Ultra-fast geocoder backed by OSM)
    try {
      final uri = Uri.parse('https://photon.komoot.io/api/?q=${Uri.encodeComponent(cleanQuery)}&limit=10');
      final response = await http.get(uri).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data['features'] as List? ?? [];

        for (final item in features) {
          final props = item['properties'] as Map<String, dynamic>? ?? {};
          final geometry = item['geometry'] as Map<String, dynamic>? ?? {};
          final coords = geometry['coordinates'] as List? ?? [];

          if (coords.length >= 2) {
            final double lng = (coords[0] as num).toDouble();
            final double lat = (coords[1] as num).toDouble();

            final String name = props['name']?.toString() ?? props['street']?.toString() ?? 'Location';
            final List<String> subParts = [];

            if (props['city'] != null) subParts.add(props['city'].toString());
            if (props['state'] != null) subParts.add(props['state'].toString());
            if (props['country'] != null) subParts.add(props['country'].toString());

            final subtitle = subParts.isNotEmpty ? subParts.join(', ') : (props['osm_value']?.toString() ?? '');

            String cat = 'poi';
            final osmValue = (props['osm_value'] ?? '').toString().toLowerCase();
            final osmKey = (props['osm_key'] ?? '').toString().toLowerCase();
            if (osmKey == 'aeroway' || osmValue.contains('airport')) {
              cat = 'airport';
            } else if (osmKey == 'natural' || osmValue.contains('peak') || osmValue.contains('mountain')) {
              cat = 'mountain';
            } else if (osmValue.contains('beach') || osmValue.contains('coast')) {
              cat = 'coastal';
            } else if (osmKey == 'historic' || osmKey == 'tourism') {
              cat = 'landmark';
            } else if (osmKey == 'amenity' && osmValue.contains('fuel')) {
              cat = 'fuel';
            } else if (osmKey == 'place') {
              cat = 'city';
            }

            results.add(PlaceSearchResult(
              title: name,
              subtitle: subtitle,
              lat: lat,
              lng: lng,
              category: cat,
            ));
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
            'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(cleanQuery)}&format=json&addressdetails=1&limit=8');
        final response = await http.get(uri, headers: {
          'User-Agent': 'RidePulseGroupNavigationApp/1.0'
        }).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200) {
          final list = jsonDecode(response.body) as List? ?? [];
          for (final item in list) {
            final lat = double.tryParse(item['lat']?.toString() ?? '');
            final lng = double.tryParse(item['lon']?.toString() ?? '');
            if (lat != null && lng != null) {
              final displayName = item['display_name']?.toString() ?? '';
              final parts = displayName.split(',');
              final title = parts.isNotEmpty ? parts.first.trim() : displayName;
              final subtitle = parts.length > 1 ? parts.sublist(1).take(3).join(',').trim() : '';

              results.add(PlaceSearchResult(
                title: title,
                subtitle: subtitle,
                lat: lat,
                lng: lng,
                category: item['type']?.toString() ?? 'poi',
              ));
            }
          }
        }
      } catch (e) {
        debugPrint('[PlaceSearch] Nominatim search error: $e');
      }
    }

    // 3. Fallback: Search local curated popular places if network search yielded nothing
    if (results.isEmpty) {
      final qLower = cleanQuery.toLowerCase();
      results = popularDestinations.where((p) {
        return p.title.toLowerCase().contains(qLower) || p.subtitle.toLowerCase().contains(qLower);
      }).toList();
    }

    return _filterAndSortDestinations(results, userLat, userLng, categoryFilter);
  }

  static List<PlaceSearchResult> _filterAndSortDestinations(
    List<PlaceSearchResult> list,
    double? userLat,
    double? userLng,
    String? categoryFilter,
  ) {
    var filtered = list;
    if (categoryFilter != null && categoryFilter.isNotEmpty && categoryFilter != 'all') {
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
