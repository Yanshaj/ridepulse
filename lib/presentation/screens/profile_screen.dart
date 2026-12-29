import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/ride_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _vehicleController;
  late TextEditingController _emergencyController;
  late String _selectedAvatar;
  late String _selectedBloodGroup;

  static const List<String> _avatars = ['🏍️', '🚗', '🚴', '🚙', '🛴', '🧭'];
  static const List<String> _bloodGroups = [
    '',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.displayName ?? 'Rider');
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _vehicleController = TextEditingController(text: user?.vehicleModel ?? '');
    _emergencyController =
        TextEditingController(text: user?.emergencyContact ?? '');
    _selectedAvatar = user?.avatar ?? '🏍️';
    _selectedBloodGroup = _bloodGroups.contains(user?.bloodGroup ?? '')
        ? (user?.bloodGroup ?? '')
        : '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final cur = ref.read(authProvider).user;
    if (cur == null) return;
    final cleanName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Rider';
    final updated = cur.copyWith(
      displayName: cleanName,
      phoneNumber: _phoneController.text.trim(),
      vehicleModel: _vehicleController.text.trim(),
      emergencyContact: _emergencyController.text.trim(),
      avatar: _selectedAvatar,
      bloodGroup: _selectedBloodGroup,
    );
    ref.read(authProvider.notifier).updateProfile(updated);
    ref.read(rideProvider.notifier).setProfile(cleanName, _selectedAvatar);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile saved & synced with group rides'),
        backgroundColor: AppColors.googleNavGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final rides = auth.savedRides;

    final double totalKm = rides.fold<double>(
      0.0,
      (sum, r) => sum + r.distanceKm,
    );
    final int completedCount = rides.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rider Profile & History',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton.icon(
            onPressed: _saveProfile,
            icon: const Icon(Icons.check, color: AppColors.cyan, size: 18),
            label: const Text('Save', style: TextStyle(color: AppColors.cyan)),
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
                          backgroundColor:
                              AppColors.googleBlue.withValues(alpha: 0.2),
                          child: Text(_selectedAvatar,
                              style: const TextStyle(fontSize: 32)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? 'Rider',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if ((user?.vehicleModel ?? '').isNotEmpty)
                                Text(
                                  user!.vehicleModel,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.cyan,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if ((user?.phoneNumber ?? '').isNotEmpty)
                                Text(
                                  user!.phoneNumber,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          'Distance',
                          '${totalKm.toStringAsFixed(1)} km',
                          AppColors.cyan,
                        ),
                        _buildStatItem(
                          'Trips',
                          '$completedCount',
                          AppColors.emerald,
                        ),
                        _buildStatItem(
                          'Blood Group',
                          (user?.bloodGroup ?? '').isNotEmpty
                              ? user!.bloodGroup
                              : '—',
                          AppColors.rose,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Avatar Picker
            const Text(
              'MAP ICON',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _avatars.map((emoji) {
                final selected = _selectedAvatar == emoji;
                return ChoiceChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 20)),
                  selected: selected,
                  selectedColor: AppColors.googleBlue.withValues(alpha: 0.35),
                  backgroundColor: AppColors.surface,
                  onSelected: (_) => setState(() => _selectedAvatar = emoji),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Profile Fields
            const Text(
              'VEHICLE & EMERGENCY SETTINGS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        prefixIcon:
                            Icon(Icons.badge_outlined, color: AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'Optional',
                        prefixIcon:
                            Icon(Icons.phone_outlined, color: AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _vehicleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Model',
                        hintText: 'e.g. Himalayan 450, Honda City',
                        prefixIcon: Icon(Icons.two_wheeler_outlined,
                            color: AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emergencyController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact (SOS)',
                        hintText: 'Name & phone number',
                        prefixIcon: Icon(Icons.emergency_outlined,
                            color: AppColors.rose),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedBloodGroup,
                      dropdownColor: AppColors.surface,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Blood Group',
                        prefixIcon:
                            Icon(Icons.bloodtype_outlined, color: AppColors.rose),
                      ),
                      items: _bloodGroups
                          .map((bg) => DropdownMenuItem(
                                value: bg,
                                child: Text(bg.isEmpty ? 'Not set' : bg),
                              ))
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedBloodGroup = val ?? ''),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Saved Ride History
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'TRIP HISTORY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                    letterSpacing: 1.1,
                  ),
                ),
                if (rides.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      ref.read(authProvider.notifier).clearSavedRides();
                    },
                    child: const Text('Clear all',
                        style: TextStyle(color: AppColors.rose, fontSize: 12)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (rides.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.route_outlined,
                            size: 36, color: AppColors.textMuted),
                        SizedBox(height: 8),
                        Text(
                          'No completed trips yet',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your real trips will appear here automatically after navigation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...rides.map(
                (ride) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ride.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              DateFormat('MMM d, yyyy').format(ride.date),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            IconButton(
                              padding: const EdgeInsets.only(left: 6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.textMuted),
                              onPressed: () => ref
                                  .read(authProvider.notifier)
                                  .deleteSavedRide(ride.id),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'To: ${ride.destination}',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _buildMiniBadge(
                                '${ride.distanceKm.toStringAsFixed(1)} km',
                                AppColors.cyan),
                            const SizedBox(width: 8),
                            _buildMiniBadge('${ride.durationMinutes} min',
                                AppColors.emerald),
                            const SizedBox(width: 8),
                            _buildMiniBadge('Max ${ride.topSpeedKmh} km/h',
                                AppColors.amber),
                            const Spacer(),
                            Text(
                              '${ride.participants.length} ${ride.participants.length == 1 ? 'rider' : 'riders'}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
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
      child: Text(text,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold, color: color)),
    );
  }
}
