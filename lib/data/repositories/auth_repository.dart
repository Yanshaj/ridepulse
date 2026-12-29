import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/saved_ride.dart';

class AuthRepository {
  static const String _userKey = 'ridepulse_user_profile_v2';
  static const String _ridesKey = 'ridepulse_saved_rides_v2';

  Future<UserProfile?> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_userKey);
    if (jsonStr == null) {
      final defaultUser = UserProfile(
        id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
        displayName: 'Rider',
      );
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
    if (jsonStr == null || jsonStr.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded
          .map((e) => SavedRide.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRides(List<SavedRide> rides) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _ridesKey, jsonEncode(rides.map((r) => r.toJson()).toList()));
  }
}
