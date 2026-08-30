import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../providers/ride_provider.dart';

class LobbyScreen extends ConsumerWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(rideProvider);
    final room = state.currentRoom;
    final code = room?.code ?? '482731';
    final riders = room?.riders ?? [];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => ref.read(rideProvider.notifier).leaveRide(),
        ),
        title: const Text('Ride Lobby', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Code & Share Box
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('RIDE ROOM READY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    Text(room?.name ?? 'Manali Trip 🏔️', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4), style: BorderStyle.solid),
                      ),
                      child: Text(
                        code,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 10,
                          fontFamily: 'monospace',
                          color: AppColors.cyan,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Copy Code'),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Ride code copied!')),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Participants List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Joined Riders (${riders.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                const Text('Live Presence', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 10),

            // Riders List
            Expanded(
              child: riders.isEmpty
                  ? const Center(child: Text('Waiting for riders to join...'))
                  : ListView.builder(
                      itemCount: riders.length,
                      itemBuilder: (context, index) {
                        final rider = riders[index];
                        final isSelf = rider.name == state.riderName;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.surface,
                              child: Text(rider.avatar, style: const TextStyle(fontSize: 20)),
                            ),
                            title: Row(
                              children: [
                                Text(rider.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                if (isSelf) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.cyan,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('YOU', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black)),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text('GPS: ±${rider.accuracy.toInt()}m', style: const TextStyle(fontSize: 12)),
                            trailing: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(radius: 4, backgroundColor: AppColors.emerald),
                                SizedBox(width: 4),
                                Text('Online', style: TextStyle(fontSize: 12, color: AppColors.emerald, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Start Navigation Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Navigation for Group 🚀'),
                onPressed: () => ref.read(rideProvider.notifier).startNavigation(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
