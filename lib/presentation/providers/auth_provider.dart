import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_profile.dart';
import '../../data/models/saved_ride.dart';
import '../../data/repositories/auth_repository.dart';

final authRepositoryProvider = Provider((ref) => AuthRepository());

class AuthState {
  final bool isAuthenticated;
  final UserProfile? user;
  final List<SavedRide> savedRides;

  AuthState({
    this.isAuthenticated = true,
    this.user,
    this.savedRides = const [],
  });

  AuthState copyWith({
    bool? isAuthenticated,
    UserProfile? user,
    List<SavedRide>? savedRides,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      savedRides: savedRides ?? this.savedRides,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(AuthState()) {
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final profile = await _repository.loadUserProfile();
    final rides = await _repository.loadSavedRides();
    state = state.copyWith(
      user: profile,
      savedRides: rides,
      isAuthenticated: true,
    );
  }

  Future<void> loginWithPhone(String phone, String name) async {
    final current = state.user;
    final newUser = (current ??
            UserProfile(
              id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
              displayName: name.isNotEmpty ? name : 'Rider',
            ))
        .copyWith(
      displayName: name.isNotEmpty ? name : 'Rider',
      phoneNumber: phone,
    );
    await _repository.saveUserProfile(newUser);
    state = state.copyWith(user: newUser, isAuthenticated: true);
  }

  Future<void> loginWithGoogle() async {
    final current = state.user;
    final newUser = current ??
        UserProfile(
          id: 'usr_g_${DateTime.now().millisecondsSinceEpoch}',
          displayName: 'Rider',
        );
    await _repository.saveUserProfile(newUser);
    state = state.copyWith(user: newUser, isAuthenticated: true);
  }

  Future<void> updateProfile(UserProfile updated) async {
    await _repository.saveUserProfile(updated);
    state = state.copyWith(user: updated);
  }

  Future<void> recordCompletedRide(SavedRide ride) async {
    final updatedRides = [ride, ...state.savedRides];
    await _repository.saveRides(updatedRides);

    UserProfile? updatedUser = state.user;
    if (updatedUser != null) {
      updatedUser = updatedUser.copyWith(
        totalKmRidden: double.parse(
          (updatedUser.totalKmRidden + ride.distanceKm).toStringAsFixed(2),
        ),
        completedRidesCount: updatedUser.completedRidesCount + 1,
      );
      await _repository.saveUserProfile(updatedUser);
    }

    state = state.copyWith(
      savedRides: updatedRides,
      user: updatedUser,
    );
  }

  Future<void> deleteSavedRide(String rideId) async {
    final updatedRides =
        state.savedRides.where((r) => r.id != rideId).toList();
    await _repository.saveRides(updatedRides);
    state = state.copyWith(savedRides: updatedRides);
  }

  Future<void> clearSavedRides() async {
    await _repository.saveRides([]);
    state = state.copyWith(savedRides: []);
  }

  Future<void> logout() async {
    state = state.copyWith(isAuthenticated: false);
  }
}
