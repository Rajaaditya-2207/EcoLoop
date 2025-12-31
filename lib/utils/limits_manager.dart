import '../models/user_profile.dart';

/// Daily limits manager for anti-exploitation (G6: Multi-Item Cap)
class LimitsManager {
  static const int maxDailyScans = 10;
  static const int maxDailyPoints = 500;
  static const int maxPointsPerScan = 100;
  static const int maxItemsPerScan = 3;

  /// Check if user can perform another scan today
  static LimitStatus checkLimits(UserProfile profile) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastReset = profile.lastResetDate;
    
    // Check if limits should reset
    final shouldReset = lastReset == null || 
        DateTime(lastReset.year, lastReset.month, lastReset.day).isBefore(today);

    final dailyScans = shouldReset ? 0 : profile.dailyScans;
    final dailyPoints = shouldReset ? 0 : profile.dailyPoints;

    // Check scan limit
    if (dailyScans >= maxDailyScans) {
      return LimitStatus.scansExhausted(
        remaining: 0,
        message: 'Daily scan limit reached! Come back tomorrow.',
      );
    }

    // Check points limit
    if (dailyPoints >= maxDailyPoints) {
      return LimitStatus.pointsExhausted(
        remaining: 0,
        message: 'Daily points limit reached! Come back tomorrow.',
      );
    }

    return LimitStatus.allowed(
      remainingScans: maxDailyScans - dailyScans,
      remainingPoints: maxDailyPoints - dailyPoints,
    );
  }

  /// Calculate actual points after applying caps
  static int capPoints(int requestedPoints, int remainingDailyPoints) {
    // First cap by per-scan maximum
    int capped = requestedPoints > maxPointsPerScan 
        ? maxPointsPerScan 
        : requestedPoints;
    
    // Then cap by remaining daily points
    return capped > remainingDailyPoints ? remainingDailyPoints : capped;
  }

  /// Format remaining limits for display
  static String formatLimitsDisplay(UserProfile profile) {
    final status = checkLimits(profile);
    if (!status.isAllowed) {
      return status.message ?? 'Limits reached';
    }
    return '${status.remainingScans} scans • ${status.remainingPoints} pts left today';
  }
}

/// Status of user limits
class LimitStatus {
  final bool isAllowed;
  final int remainingScans;
  final int remainingPoints;
  final String? message;
  final LimitType? exhaustedType;

  LimitStatus._({
    required this.isAllowed,
    this.remainingScans = 0,
    this.remainingPoints = 0,
    this.message,
    this.exhaustedType,
  });

  factory LimitStatus.allowed({
    required int remainingScans,
    required int remainingPoints,
  }) => LimitStatus._(
    isAllowed: true,
    remainingScans: remainingScans,
    remainingPoints: remainingPoints,
  );

  factory LimitStatus.scansExhausted({
    required int remaining,
    required String message,
  }) => LimitStatus._(
    isAllowed: false,
    remainingScans: remaining,
    message: message,
    exhaustedType: LimitType.scans,
  );

  factory LimitStatus.pointsExhausted({
    required int remaining,
    required String message,
  }) => LimitStatus._(
    isAllowed: false,
    remainingPoints: remaining,
    message: message,
    exhaustedType: LimitType.points,
  );
}

enum LimitType { scans, points }
