import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/saved_ride.dart';

class AuthRepository {
  static const String _userKey = 'ridepulse_user_profile';
  static const String _ridesKey = 'ridepulse_saved_rides';

  Future<UserProfile?> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_userKey);
    if (jsonStr == null) {
      // Default initial mock profile for instant usability
      final defaultUser = UserProfile(id: 'usr_${DateTime.now().millisecondsSinceEpoch}', displayName: 'Yanshaj');
      await saveUserProfile(defaultUser);
      return defaultUser;
    }
    try {
      return UserProfile.fromJson(jsonDecode(jsonStr));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserProfile(UserProfile user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<List<SavedRide>> loadSavedRides() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_ridesKey);
    if (jsonStr == null) {
      final sampleRides = _getSampleRides();
      await saveRides(sampleRides);
      return sampleRides;
    }
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((e) => SavedRide.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRides(List<SavedRide> rides) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ridesKey, jsonEncode(rides.map((r) => r.toJson()).toList()));
  }

  List<SavedRide> _getSampleRides() {
    return [
      SavedRide(
        id: 'r_1',
        title: 'Manali Pass Ride 🏔️',
        destination: 'Solang Valley Ridge',
        date: DateTime.now().subtract(const Duration(days: 3)),
        distanceKm: 28.4,
        durationMinutes: 45,
        topSpeedKmh: 68,
        participants: ['Rahul', 'Aman', 'Rohit'],
      ),
      SavedRide(
        id: 'r_2',
        title: 'Pacific Coast Sunset Highway 🌊',
        destination: 'Half Moon Bay',
        date: DateTime.now().subtract(const Duration(days: 10)),
        distanceKm: 52.0,
        durationMinutes: 65,
        topSpeedKmh: 82,
        participants: ['Aman', 'Maya'],
      ),
    ];
  }
}
