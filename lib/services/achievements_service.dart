import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/achievement_models.dart';
import '../models/user_profile.dart';

/// Service for managing achievements
class AchievementsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Check and award achievements after a scan
  Future<List<Achievement>> checkAndAwardAchievements({
    required String userId,
    required UserProfile profile,
  }) async {
    final awardedAchievements = <Achievement>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Check daily achievements
    for (final achievement in Achievement.dailyAchievements) {
      final progress = await _getAchievementProgress(userId, achievement.id);

      // Reset if from different day
      final shouldReset = progress != null &&
          DateTime(progress.lastUpdated.year, progress.lastUpdated.month,
                      progress.lastUpdated.day)
                  .isBefore(today);

      int currentValue = shouldReset ? 0 : (progress?.currentValue ?? 0);

      // Calculate new value based on achievement type
      if (achievement.id.contains('scans')) {
        currentValue = profile.dailyScans;
      } else if (achievement.id.contains('points')) {
        currentValue = profile.dailyPoints;
      }

      // Check if completed
      if (currentValue >= achievement.targetValue &&
          (progress == null || !progress.completed || shouldReset)) {
        await _awardAchievement(userId, achievement, currentValue);
        awardedAchievements.add(achievement);
      } else {
        // Update progress
        await _updateProgress(userId, achievement.id, currentValue);
      }
    }

    // Check monthly achievements
    final thisMonth = DateTime(now.year, now.month, 1);
    for (final achievement in Achievement.monthlyAchievements) {
      final progress = await _getAchievementProgress(userId, achievement.id);

      // Reset if from different month
      final shouldReset = progress != null &&
          DateTime(progress.lastUpdated.year, progress.lastUpdated.month, 1)
              .isBefore(thisMonth);

      int currentValue = shouldReset ? 0 : (progress?.currentValue ?? 0);

      // Calculate new value
      if (achievement.id.contains('scans')) {
        currentValue = profile.totalScans;
      } else if (achievement.id.contains('points')) {
        currentValue = profile.totalPoints;
      } else if (achievement.id.contains('streak')) {
        currentValue = profile.streakDays;
      } else if (achievement.id.contains('friends')) {
        // Get friends count from friends subcollection
        final friendsSnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('friends')
            .get();
        currentValue = friendsSnapshot.docs.length;
      }

      // Check if completed
      if (currentValue >= achievement.targetValue &&
          (progress == null || !progress.completed || shouldReset)) {
        await _awardAchievement(userId, achievement, currentValue);
        awardedAchievements.add(achievement);
      } else {
        await _updateProgress(userId, achievement.id, currentValue);
      }
    }

    return awardedAchievements;
  }

  /// Get achievement progress for a user
  Future<UserAchievement?> _getAchievementProgress(
      String userId, String achievementId) async {
    final doc = await _firestore
        .collection('achievements')
        .doc('${userId}_$achievementId')
        .get();

    if (!doc.exists) return null;
    return UserAchievement.fromFirestore(doc);
  }

  /// Update achievement progress
  Future<void> _updateProgress(
      String userId, String achievementId, int value) async {
    await _firestore
        .collection('achievements')
        .doc('${userId}_$achievementId')
        .set({
      'userId': userId,
      'achievementId': achievementId,
      'currentValue': value,
      'completed': false,
      'lastUpdated': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Award achievement and give points
  Future<void> _awardAchievement(
      String userId, Achievement achievement, int currentValue) async {
    // Mark achievement as completed
    await _firestore
        .collection('achievements')
        .doc('\${userId}_\${achievement.id}')
        .set({
      'userId': userId,
      'achievementId': achievement.id,
      'currentValue': currentValue,
      'completed': true,
      'completedAt': Timestamp.fromDate(DateTime.now()),
      'lastUpdated': Timestamp.fromDate(DateTime.now()),
    });

    // Award points
    await _firestore.collection('users').doc(userId).update({
      'totalPoints': FieldValue.increment(achievement.pointsReward),
    });
  }

  /// Get all achievements with user progress
  Stream<List<AchievementWithProgress>> getUserAchievements(String userId) async* {
    try {
      // Get user profile for current stats
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      
      final totalScans = userData['totalScans'] as int? ?? 0;
      final totalPoints = userData['totalPoints'] as int? ?? 0;
      final dailyScans = userData['dailyScans'] as int? ?? 0;
      final dailyPoints = userData['dailyPoints'] as int? ?? 0;
      final streakDays = userData['streakDays'] as int? ?? 0;
      
      // Get friends count
      final friendsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('friends')
          .get();
      final friendsCount = friendsSnapshot.docs.length;

      // Get all achievement progress from Firestore
      final achievementsSnapshot = await _firestore
          .collection('achievements')
          .where('userId', isEqualTo: userId)
          .get();
      
      final progressMap = <String, UserAchievement>{};
      for (final doc in achievementsSnapshot.docs) {
        try {
          final achievement = UserAchievement.fromFirestore(doc);
          progressMap[achievement.achievementId] = achievement;
        } catch (e) {
          print('Error parsing achievement: $e');
        }
      }

      // Combine all achievements with their progress
      final allAchievements = [
        ...Achievement.dailyAchievements,
        ...Achievement.monthlyAchievements,
      ];

      final result = allAchievements.map((achievement) {
        var progress = progressMap[achievement.id];
        
        // Calculate current value based on achievement type
        int currentValue = progress?.currentValue ?? 0;
        
        // Update current value with live stats
        if (achievement.id.contains('daily') && achievement.id.contains('scans')) {
          currentValue = dailyScans;
        } else if (achievement.id.contains('daily') && achievement.id.contains('points')) {
          currentValue = dailyPoints;
        } else if (achievement.id.contains('scans') && !achievement.id.contains('daily')) {
          currentValue = totalScans;
        } else if (achievement.id.contains('points') && !achievement.id.contains('daily')) {
          currentValue = totalPoints;
        } else if (achievement.id.contains('streak')) {
          currentValue = streakDays;
        } else if (achievement.id.contains('friends')) {
          currentValue = friendsCount;
        }
        
        // Create updated progress
        if (currentValue > 0 && progress == null) {
          progress = UserAchievement(
            userId: userId,
            achievementId: achievement.id,
            currentValue: currentValue,
            completed: currentValue >= achievement.targetValue,
            lastUpdated: DateTime.now(),
          );
        } else if (progress != null && progress.currentValue != currentValue) {
          progress = UserAchievement(
            userId: userId,
            achievementId: achievement.id,
            currentValue: currentValue,
            completed: progress.completed || currentValue >= achievement.targetValue,
            completedAt: progress.completedAt,
            lastUpdated: DateTime.now(),
          );
        }
        
        return AchievementWithProgress(
          achievement: achievement,
          progress: progress,
        );
      }).toList();

      yield result;
      
      // Now listen for real-time updates
      await for (final snapshot in _firestore
          .collection('achievements')
          .where('userId', isEqualTo: userId)
          .snapshots()) {
        
        final updatedProgressMap = <String, UserAchievement>{};
        for (final doc in snapshot.docs) {
          try {
            final achievement = UserAchievement.fromFirestore(doc);
            updatedProgressMap[achievement.achievementId] = achievement;
          } catch (e) {
            print('Error parsing achievement: $e');
          }
        }

        final updatedResult = allAchievements.map((achievement) {
          final progress = updatedProgressMap[achievement.id];
          return AchievementWithProgress(
            achievement: achievement,
            progress: progress,
          );
        }).toList();

        yield updatedResult;
      }
    } catch (e) {
      print('Error in getUserAchievements: $e');
      // Yield empty list with all achievements (no progress) on error
      final allAchievements = [
        ...Achievement.dailyAchievements,
        ...Achievement.monthlyAchievements,
      ];
      
      yield allAchievements.map((achievement) {
        return AchievementWithProgress(
          achievement: achievement,
          progress: null,
        );
      }).toList();
    }
  }
}

/// Achievement with user progress
class AchievementWithProgress {
  final Achievement achievement;
  final UserAchievement? progress;

  const AchievementWithProgress({
    required this.achievement,
    this.progress,
  });

  int get currentValue => progress?.currentValue ?? 0;
  bool get isCompleted => progress?.completed ?? false;
  double get progressPercentage =>
      (currentValue / achievement.targetValue * 100).clamp(0, 100);
}
