import 'package:cloud_firestore/cloud_firestore.dart';

/// Achievement model
class Achievement {
  final String id;
  final String title;
  final String description;
  final int pointsReward;
  final AchievementType type;
  final int targetValue;
  final String icon;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.pointsReward,
    required this.type,
    required this.targetValue,
    required this.icon,
  });

  static List<Achievement> get dailyAchievements => [
        Achievement(
          id: 'daily_first_scan',
          title: 'Early Bird',
          description: 'Complete your first scan today',
          pointsReward: 10,
          type: AchievementType.daily,
          targetValue: 1,
          icon: '🌅',
        ),
        Achievement(
          id: 'daily_2_scans',
          title: 'Getting Started',
          description: 'Complete 2 scans today',
          pointsReward: 15,
          type: AchievementType.daily,
          targetValue: 2,
          icon: '🌱',
        ),
        Achievement(
          id: 'daily_3_scans',
          title: 'Daily Champion',
          description: 'Complete all 3 scans today',
          pointsReward: 30,
          type: AchievementType.daily,
          targetValue: 3,
          icon: '🏆',
        ),
        Achievement(
          id: 'daily_30_points',
          title: 'Point Collector',
          description: 'Earn 30 points today',
          pointsReward: 20,
          type: AchievementType.daily,
          targetValue: 30,
          icon: '💎',
        ),
      ];

  static List<Achievement> get monthlyAchievements => [
        Achievement(
          id: 'monthly_streak_7',
          title: 'Weekly Warrior',
          description: 'Maintain a 7-day streak',
          pointsReward: 200,
          type: AchievementType.monthly,
          targetValue: 7,
          icon: '🔥',
        ),
        Achievement(
          id: 'monthly_100_points',
          title: 'Century Club',
          description: 'Earn 100 total points',
          pointsReward: 50,
          type: AchievementType.monthly,
          targetValue: 100,
          icon: '💯',
        ),
        Achievement(
          id: 'monthly_500_points',
          title: 'Eco Champion',
          description: 'Earn 500 total points',
          pointsReward: 100,
          type: AchievementType.monthly,
          targetValue: 500,
          icon: '⭐',
        ),
        Achievement(
          id: 'monthly_30_scans',
          title: 'Scan Master',
          description: 'Complete 30 total scans',
          pointsReward: 150,
          type: AchievementType.monthly,
          targetValue: 30,
          icon: '📸',
        ),
        Achievement(
          id: 'monthly_5_friends',
          title: 'Social Butterfly',
          description: 'Add 5 friends',
          pointsReward: 75,
          type: AchievementType.monthly,
          targetValue: 5,
          icon: '👥',
        ),
      ];
}

/// User achievement progress
class UserAchievement {
  final String userId;
  final String achievementId;
  final int currentValue;
  final bool completed;
  final DateTime? completedAt;
  final DateTime lastUpdated;

  const UserAchievement({
    required this.userId,
    required this.achievementId,
    required this.currentValue,
    required this.completed,
    this.completedAt,
    required this.lastUpdated,
  });

  factory UserAchievement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserAchievement(
      userId: data['userId'] as String,
      achievementId: data['achievementId'] as String,
      currentValue: data['currentValue'] as int? ?? 0,
      completed: data['completed'] as bool? ?? false,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'achievementId': achievementId,
        'currentValue': currentValue,
        'completed': completed,
        'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
        'lastUpdated': Timestamp.fromDate(lastUpdated),
      };
}

enum AchievementType {
  daily,
  monthly,
}
