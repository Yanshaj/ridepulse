import 'package:flutter_test/flutter_test.dart';
import 'package:group_ride_flutter/data/services/place_search_service.dart';

void main() {
  group('PlaceSearchService Tests', () {
    final searchService = PlaceSearchService();

    test('calculateDistanceKm computes accurate haversine distance', () {
      // Delhi (28.6139, 77.2090) to Rishikesh (30.1364, 78.3308) is ~195 km
      final dist = PlaceSearchService.calculateDistanceKm(
          28.6139, 77.2090, 30.1364, 78.3308);
      expect(dist, greaterThan(180));
      expect(dist, lessThan(220));
    });

    test('calculateDistanceKm returns 0 for identical points', () {
      final dist = PlaceSearchService.calculateDistanceKm(
          32.2396, 77.1887, 32.2396, 77.1887);
      expect(dist, closeTo(0.0, 0.001));
    });

    test('empty query returns sorted popular destinations with distances',
        () async {
      final results = await searchService.searchPlaces(
        '',
        userLat: 28.6139,
        userLng: 77.2090,
      );

      expect(results.isNotEmpty, true);
      expect(results.first.distanceKm, isNotNull);
      for (int i = 0; i < results.length - 1; i++) {
        if (results[i].distanceKm != null &&
            results[i + 1].distanceKm != null) {
          expect(results[i].distanceKm! <= results[i + 1].distanceKm!, true);
        }
      }
    });

    test('category filter returns only places matching that category',
        () async {
      final results = await searchService.searchPlaces(
        '',
        categoryFilter: 'mountain',
      );

      expect(results.isNotEmpty, true);
      for (final r in results) {
        expect(r.category, 'mountain');
      }
    });

    test('curated fallback matches local keywords', () async {
      final results = await searchService.searchPlaces(
        'Taj Mahal',
        userLat: 28.6139,
        userLng: 77.2090,
      );

      expect(results.any((p) => p.title.contains('Taj Mahal')), true);
    });
  });
}
