import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _vehicleController;
  late TextEditingController _emergencyController;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.displayName ?? 'Yanshaj');
    _vehicleController = TextEditingController(text: user?.vehicleModel ?? 'Himalayan 450 🏔️');
    _emergencyController = TextEditingController(text: user?.emergencyContact ?? '+91 98765 00000');
  }

  void _saveProfile() {
    final cur = ref.read(authProvider).user;
    if (cur != null) {
      final updated = cur.copyWith(
        displayName: _nameController.text.trim(),
        vehicleModel: _vehicleController.text.trim(),
        emergencyContact: _emergencyController.text.trim(),
      );
      ref.read(authProvider.notifier).updateProfile(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rider profile updated!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final rides = auth.savedRides;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rider Profile & History', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.check, color: AppColors.cyan),
            onPressed: _saveProfile,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Overview Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppColors.cyan.withValues(alpha: 0.2),
                          child: Text(user?.avatar ?? '🏍️', style: const TextStyle(fontSize: 32)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?.displayName ?? 'Yanshaj', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                              Text(user?.vehicleModel ?? 'Himalayan 450', style: const TextStyle(fontSize: 13, color: AppColors.cyan, fontWeight: FontWeight.w600)),
                              Text(user?.phoneNumber ?? '+91 98765 43210', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('Total Distance', '${user?.totalKmRidden.toInt() ?? 1428} km', AppColors.cyan),
                        _buildStatItem('Completed Rides', '${user?.completedRidesCount ?? 18}', AppColors.emerald),
                        _buildStatItem('Blood Group', user?.bloodGroup ?? 'O+', AppColors.rose),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Profile Fields
            const Text('VEHICLE & EMERGENCY SETTINGS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.1)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        prefixIcon: Icon(Icons.badge_outlined, color: AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _vehicleController,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Model (Shown to Group)',
                        prefixIcon: Icon(Icons.two_wheeler_outlined, color: AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emergencyController,
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact (SOS Beacon)',
                        prefixIcon: Icon(Icons.emergency_outlined, color: AppColors.rose),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Saved Ride History
            const Text('SAVED TRIP HISTORY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.1)),
            const SizedBox(height: 12),
            if (rides.isEmpty)
              const Center(child: Text('No saved rides yet.'))
            else
              ...rides.map((ride) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(ride.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                              Text(DateFormat('MMM d, yyyy').format(ride.date), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('To: ${ride.destination}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _buildMiniBadge('${ride.distanceKm} km', AppColors.cyan),
                              const SizedBox(width: 8),
                              _buildMiniBadge('${ride.durationMinutes} mins', AppColors.emerald),
                              const SizedBox(width: 8),
                              _buildMiniBadge('Max: ${ride.topSpeedKmh} km/h', AppColors.amber),
                              const Spacer(),
                              Text('👥 ${ride.participants.length} riders', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
    );
  }
}
