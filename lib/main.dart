import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/ride_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/screens/auth_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/lobby_screen.dart';
import 'presentation/screens/navigation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: RidePulseApp(),
    ),
  );
}

class RidePulseApp extends ConsumerWidget {
  const RidePulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AuthState>(authProvider, (prev, next) {
      final user = next.user;
      if (user != null &&
          (prev?.user?.displayName != user.displayName ||
              prev?.user?.avatar != user.avatar)) {
        ref
            .read(rideProvider.notifier)
            .setProfile(user.displayName, user.avatar);
      }
    });

    final authState = ref.watch(authProvider);
    final rideState = ref.watch(rideProvider);

    return MaterialApp(
      title: 'RidePulse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: !authState.isAuthenticated
          ? const AuthScreen()
          : rideState.currentScreen == 'HOME'
              ? const HomeScreen()
              : rideState.currentScreen == 'LOBBY'
                  ? const LobbyScreen()
                  : const NavigationScreen(),
    );
  }
}
