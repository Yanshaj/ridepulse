import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/place_search_service.dart';
import '../providers/ride_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/destination_search_sheet.dart';
import 'profile_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _rideNameController = TextEditingController(text: 'Manali Trip 🏔️');
  final _codeController = TextEditingController();
  String _selectedRouteKey = 'manali';
  PlaceSearchResult? _customDestination;

  final List<Map<String, String>> _scenicRoutes = [
    {
      'key': 'manali',
      'title': 'Manali to Solang 🏔️',
      'subtitle': 'Himalayan mountain curves · 14.2 km',
      'tag': 'Mountain',
      'color': '#00F2FE',
    },
    {
      'key': 'lonavala',
      'title': 'Mumbai to Lonavala 🏍️',
      'subtitle': 'Khandala Ghats & Hairpins · 42.0 km',
      'tag': 'Ghats',
      'color': '#10B981',
    },
    {
      'key': 'ladakh',
      'title': 'Leh to Khardung La 🏔️',
      'subtitle': 'Highest Motorroad (17,982 ft) · 38.5 km',
      'tag': 'High Altitude',
      'color': '#A855F7',
    },
    {
      'key': 'goa',
      'title': 'Goa Coastal Cruise 🌊',
      'subtitle': 'Panaji to Vagator Beach · 24.8 km',
      'tag': 'Coastal',
      'color': '#3B82F6',
    },
  ];

  void _openDestinationSearch() {
    final state = ref.read(rideProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DestinationSearchSheet(
        userLat: state.myLat,
        userLng: state.myLng,
        onSelectDestination: (place) {
          setState(() {
            _customDestination = place;
            _selectedRouteKey = 'custom';
            _rideNameController.text = 'Ride to ${place.title}';
          });
          ref.read(rideProvider.notifier).createRide(
                'Ride to ${place.title}',
                'custom',
                customDestination: {
                  'name': place.title,
                  'lat': place.lat,
                  'lng': place.lng,
                  'originLat': state.myLat,
                  'originLng': state.myLng,
                },
              );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Starting Group Ride to ${place.title}! 🚀'),
              backgroundColor: AppColors.googleNavGreen,
            ),
          );
        },
      ),
    );
  }

  void _showCreateDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final state = ref.watch(rideProvider);
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create New Group Ride Room',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _rideNameController,
                  decoration: InputDecoration(
                    labelText: 'Ride Title',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select Navigation Destination', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                const SizedBox(height: 8),

                // Custom Destination Search Option
                InkWell(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => DestinationSearchSheet(
                        userLat: state.myLat,
                        userLng: state.myLng,
                        onSelectDestination: (place) {
                          setModalState(() {
                            _customDestination = place;
                            _selectedRouteKey = 'custom';
                            _rideNameController.text = 'Ride to ${place.title}';
                          });
                          setState(() {
                            _customDestination = place;
                            _selectedRouteKey = 'custom';
                          });
                        },
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedRouteKey == 'custom'
                          ? AppColors.googleBlue.withValues(alpha: 0.15)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedRouteKey == 'custom' ? AppColors.googleBlue : AppColors.cardBorder,
                        width: _selectedRouteKey == 'custom' ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: AppColors.googleBlue, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _customDestination != null && _selectedRouteKey == 'custom'
                                    ? _customDestination!.title
                                    : 'Search Any Custom Destination...',
                                style: TextStyle(
                                  fontWeight: _selectedRouteKey == 'custom' ? FontWeight.bold : FontWeight.normal,
                                  color: _selectedRouteKey == 'custom' ? Colors.white : Colors.white70,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_customDestination != null && _selectedRouteKey == 'custom')
                                Text(
                                  _customDestination!.subtitle,
                                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                const Text('Or Pick A Popular Preset Route', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _scenicRoutes.map((r) {
                    final isSel = _selectedRouteKey == r['key'];
                    return ChoiceChip(
                      label: Text(r['title']!),
                      selected: isSel,
                      onSelected: (val) {
                        if (val) {
                          setModalState(() {
                            _selectedRouteKey = r['key']!;
                            _rideNameController.text = r['title']!;
                          });
                        }
                      },
                      selectedColor: AppColors.cyan.withValues(alpha: 0.3),
                      backgroundColor: AppColors.background,
                      labelStyle: TextStyle(
                        color: isSel ? AppColors.cyan : Colors.white70,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      final customDest = _customDestination != null && _selectedRouteKey == 'custom'
                          ? {
                              'name': _customDestination!.title,
                              'lat': _customDestination!.lat,
                              'lng': _customDestination!.lng,
                              'originLat': state.myLat,
                              'originLng': state.myLng,
                            }
                          : null;

                      ref.read(rideProvider.notifier).createRide(
                            _rideNameController.text.trim(),
                            _selectedRouteKey,
                            customDestination: customDest,
                          );
                    },
                    child: const Text('Generate 6-Digit Room Code 🚀'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showJoinDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter 6-Digit Ride Code',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask your ride leader for their 6-digit PIN',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _codeController,
              autofocus: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, letterSpacing: 8, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: '482731',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.emerald),
                onPressed: () {
                  final code = _codeController.text.trim().isEmpty ? '482731' : _codeController.text.trim();
                  Navigator.pop(context);
                  ref.read(rideProvider.notifier).joinRide(code);
                },
                child: const Text('Join Room & Start Sync 🟢', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rideProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Google Maps Styled Search & Profile Header Bar
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _openDestinationSearch,
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.googleBlue.withValues(alpha: 0.4)),
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10)],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: AppColors.googleBlue, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _customDestination != null
                                    ? _customDestination!.title
                                    : 'Search destination in Google Maps...',
                                style: TextStyle(
                                  color: _customDestination != null ? Colors.white : AppColors.textMuted,
                                  fontSize: 13,
                                  fontWeight: _customDestination != null ? FontWeight.w600 : FontWeight.normal,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: state.isConnected ? AppColors.emerald.withValues(alpha: 0.15) : AppColors.rose.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(radius: 3, backgroundColor: state.isConnected ? AppColors.emerald : AppColors.rose),
                                  const SizedBox(width: 4),
                                  Text(state.isConnected ? 'Live' : 'Offline', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: state.isConnected ? AppColors.emerald : AppColors.rose)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.googleBlue.withValues(alpha: 0.2),
                      child: Text(user?.avatar ?? '🏍️', style: const TextStyle(fontSize: 22)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Rider Banner Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.surface,
                        child: Text(user?.avatar ?? '🏍️', style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.displayName ?? 'Yanshaj', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                            Text('Vehicle: ${user?.vehicleModel ?? "Himalayan 450"}', style: const TextStyle(fontSize: 12, color: AppColors.cyan)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                        child: const Text('Edit Profile'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons Row (Create / Join)
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _showCreateDialog,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.cyan.withValues(alpha: 0.15), AppColors.blue.withValues(alpha: 0.1)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.add_circle, color: AppColors.cyan, size: 28),
                            SizedBox(height: 10),
                            Text('Create Ride', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                            SizedBox(height: 2),
                            Text('Generate 6-digit code', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: InkWell(
                      onTap: _showJoinDialog,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.emerald.withValues(alpha: 0.15), AppColors.surface],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.4)),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.login, color: AppColors.emerald, size: 28),
                            SizedBox(height: 10),
                            Text('Join Ride', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                            SizedBox(height: 2),
                            Text('Enter 6-digit PIN', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Scenic Preset Routes Section
              const Text('EXPLORE POPULAR GROUP ROUTES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.1)),
              const SizedBox(height: 12),
              SizedBox(
                height: 130,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _scenicRoutes.length,
                  itemBuilder: (context, index) {
                    final route = _scenicRoutes[index];
                    return Container(
                      width: 230,
                      margin: const EdgeInsets.only(right: 12),
                      child: InkWell(
                        onTap: () {
                          ref.read(rideProvider.notifier).createRide(route['title']!, route['key']!);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.cyan.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(route['tag']!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.cyan)),
                                    ),
                                    const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textMuted),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(route['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 2),
                                    Text(route['subtitle']!, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Quick Demo Ride Banner
              InkWell(
                onTap: () => ref.read(rideProvider.notifier).joinRide('482731'),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.purple.withValues(alpha: 0.2), AppColors.googleBlue.withValues(alpha: 0.15)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.purple.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.purple.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.auto_awesome, color: Colors.white),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Instant Demo (Code: 482731)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                            Text('Manali to Solang Pass with 3 live riders', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.cyan),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
