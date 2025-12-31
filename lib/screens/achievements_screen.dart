import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/achievement_models.dart';
import '../services/achievements_service.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final colorScheme = Theme.of(context).colorScheme;
    final achievementsService = AchievementsService();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Achievements',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: userId == null
          ? const Center(child: Text('Please sign in'))
          : StreamBuilder<List<AchievementWithProgress>>(
              stream: achievementsService.getUserAchievements(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  print('Achievement error: ${snapshot.error}');
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading achievements',
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            style: GoogleFonts.poppins(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              // Force rebuild by navigating back and forth
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Go Back'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final achievements = snapshot.data ?? [];
                
                // Debug: Print achievement count
                print('Total achievements: ${achievements.length}');
                
                final daily = achievements
                    .where((a) => a.achievement.type == AchievementType.daily)
                    .toList();
                final monthly = achievements
                    .where((a) => a.achievement.type == AchievementType.monthly)
                    .toList();
                    
                print('Daily: ${daily.length}, Monthly: ${monthly.length}');

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Daily Achievements',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...daily.map((a) => _buildAchievementCard(a, colorScheme)),
                    const SizedBox(height: 24),
                    Text(
                      'Monthly Achievements',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...monthly.map((a) => _buildAchievementCard(a, colorScheme)),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildAchievementCard(
      AchievementWithProgress item, ColorScheme colorScheme) {
    final achievement = item.achievement;
    final isCompleted = item.isCompleted;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(achievement.icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    achievement.description,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: item.progressPercentage / 100,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    color: isCompleted ? Colors.green : colorScheme.primary,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item.currentValue}/${achievement.targetValue}',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
                      Text(
                        '+${achievement.pointsReward} pts',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isCompleted)
              Icon(Icons.check_circle, color: Colors.green, size: 32),
          ],
        ),
      ),
    );
  }
}
