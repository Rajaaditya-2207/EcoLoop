import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';
import '../models/scan_result.dart';

/// Firestore service with atomic transactions for point management
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Anti-exploitation limits
  static const int maxDailyScans = 10;
  static const int maxDailyPoints = 500;
  static const int maxPointsPerScan = 100;
  static const int streakBonusPoints = 200;
  static const int streakBonusDays = 7;

  /// Get user profile
  Future<UserProfile?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromFirestore(doc);
  }

  /// Stream user profile
  Stream<UserProfile?> userProfileStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserProfile.fromFirestore(doc) : null);
  }

  /// Record scan and award points using atomic transaction
  /// Returns the actual points awarded (may be capped)
  Future<ScanTransactionResult> recordScan({
    required String uid,
    required ScanResult scanResult,
    required String imageHash,
  }) async {
    return _firestore
        .runTransaction<ScanTransactionResult>((transaction) async {
      final userRef = _firestore.collection('users').doc(uid);
      final userDoc = await transaction.get(userRef);

      if (!userDoc.exists) {
        throw Exception('User profile not found');
      }

      final profile = UserProfile.fromFirestore(userDoc);

      // Check if daily limits should reset (new day)
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastReset = profile.lastResetDate;
      final shouldReset = lastReset == null ||
          DateTime(lastReset.year, lastReset.month, lastReset.day)
              .isBefore(today);

      int currentDailyScans = shouldReset ? 0 : profile.dailyScans;
      int currentDailyPoints = shouldReset ? 0 : profile.dailyPoints;

      // Check daily scan limit
      if (currentDailyScans >= maxDailyScans) {
        return ScanTransactionResult.limitReached(
          'Daily scan limit reached ($maxDailyScans scans). Try again tomorrow!',
        );
      }

      // Calculate points to award (with caps)
      int requestedPoints = scanResult.totalPoints;

      // Cap per-scan points
      if (requestedPoints > maxPointsPerScan) {
        requestedPoints = maxPointsPerScan;
      }

      // Cap to remaining daily points
      final remainingDailyPoints = maxDailyPoints - currentDailyPoints;
      int actualPoints = requestedPoints > remainingDailyPoints
          ? remainingDailyPoints
          : requestedPoints;

      if (actualPoints <= 0) {
        return ScanTransactionResult.limitReached(
          'Daily points limit reached ($maxDailyPoints points). Try again tomorrow!',
        );
      }

      // Update material counts
      final updatedMaterials = Map<String, int>.from(profile.materials);
      for (final item in scanResult.items) {
        updatedMaterials[item.material] =
            (updatedMaterials[item.material] ?? 0) + 1;
      }

      // Calculate streak
      int newStreak = profile.streakDays;
      int bonusPoints = 0;

      if (profile.lastScanAt != null) {
        final lastScanDate = DateTime(
          profile.lastScanAt!.year,
          profile.lastScanAt!.month,
          profile.lastScanAt!.day,
        );
        final yesterday = today.subtract(const Duration(days: 1));

        if (lastScanDate == yesterday) {
          newStreak += 1;
        } else if (lastScanDate != today) {
          newStreak = 1;
        }
      } else {
        newStreak = 1;
      }

      // Award streak bonus every 7 days
      if (newStreak > 0 && newStreak % streakBonusDays == 0) {
        bonusPoints = streakBonusPoints;
        actualPoints += bonusPoints;
      }

      // Update user document
      transaction.update(userRef, {
        'totalPoints': FieldValue.increment(actualPoints),
        'totalScans': FieldValue.increment(1),
        'streakDays': newStreak,
        'lastScanAt': Timestamp.fromDate(now),
        'materials': updatedMaterials,
        'dailyScans': currentDailyScans + 1,
        'dailyPoints': currentDailyPoints + actualPoints,
        'lastResetDate': Timestamp.fromDate(today),
      });

      // Create transaction record
      final txRef = _firestore.collection('transactions').doc();
      transaction.set(txRef, {
        'uid': uid,
        'items': scanResult.items.map((i) => i.toJson()).toList(),
        'totalPoints': actualPoints,
        'itemCount': scanResult.itemCount,
        'funFact': scanResult.funFact,
        'campusTip': scanResult.campusTip,
        'imageHash': imageHash,
        'createdAt': Timestamp.fromDate(now),
      });

      // Update campus stats
      final statsRef = _firestore.collection('campus_stats').doc('global');
      transaction.set(
          statsRef,
          {
            'totalPoints': FieldValue.increment(actualPoints),
            'totalScans': FieldValue.increment(1),
            'lastUpdated': Timestamp.fromDate(now),
          },
          SetOptions(merge: true));

      return ScanTransactionResult.success(
        pointsAwarded: actualPoints,
        newTotalPoints: profile.totalPoints + actualPoints,
        itemsScanned: scanResult.itemCount,
        wasCapped: actualPoints < scanResult.totalPoints,
        streakBonus: bonusPoints,
        currentStreak: newStreak,
      );
    });
  }

  /// Get campus leaderboard
  Stream<List<LeaderboardEntry>> getLeaderboard({int limit = 50}) {
    return _firestore
        .collection('users')
        .orderBy('totalPoints', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final doc = entry.value;
        final data = doc.data();
        return LeaderboardEntry(
          rank: rank,
          uid: doc.id,
          displayName: data['displayName'] ?? 'Anonymous',
          photoURL: data['photoURL'],
          totalPoints: data['totalPoints'] ?? 0,
          totalScans: data['totalScans'] ?? 0,
        );
      }).toList();
    });
  }

  /// Get users by department for department leaderboard
  Stream<List<UserProfile>> getUsersByDepartment(String department) {
    return _firestore
        .collection('users')
        .where('department', isEqualTo: department)
        .orderBy('totalPoints', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => UserProfile.fromFirestore(doc)).toList();
    });
  }

  /// Get campus stats
  Stream<CampusStats?> getCampusStats() {
    return _firestore
        .collection('campus_stats')
        .doc('global')
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      final data = doc.data()!;
      return CampusStats(
        totalPoints: data['totalPoints'] ?? 0,
        totalScans: data['totalScans'] ?? 0,
        totalUsers: data['totalUsers'] ?? 0,
      );
    });
  }

  /// Get user's transaction history
  Stream<List<TransactionRecord>> getUserTransactions(String uid,
      {int limit = 20}) {
    return _firestore
        .collection('transactions')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return TransactionRecord(
          id: doc.id,
          items: (data['items'] as List)
              .map((i) => ScannedItem.fromJson(i))
              .toList(),
          totalPoints: data['totalPoints'] ?? 0,
          itemCount: data['itemCount'] ?? 0,
          funFact: data['funFact'] ?? '',
          campusTip: data['campusTip'] ?? '',
          createdAt: (data['createdAt'] as Timestamp).toDate(),
        );
      }).toList();
    });
  }
}

/// Result of scan transaction
class ScanTransactionResult {
  final bool success;
  final int pointsAwarded;
  final int newTotalPoints;
  final int itemsScanned;
  final bool wasCapped;
  final int streakBonus;
  final int currentStreak;
  final String? error;

  ScanTransactionResult._({
    required this.success,
    this.pointsAwarded = 0,
    this.newTotalPoints = 0,
    this.itemsScanned = 0,
    this.wasCapped = false,
    this.streakBonus = 0,
    this.currentStreak = 0,
    this.error,
  });

  factory ScanTransactionResult.success({
    required int pointsAwarded,
    required int newTotalPoints,
    required int itemsScanned,
    required bool wasCapped,
    int? streakBonus,
    int? currentStreak,
  }) =>
      ScanTransactionResult._(
        success: true,
        pointsAwarded: pointsAwarded,
        newTotalPoints: newTotalPoints,
        itemsScanned: itemsScanned,
        wasCapped: wasCapped,
        streakBonus: streakBonus ?? 0,
        currentStreak: currentStreak ?? 0,
      );

  factory ScanTransactionResult.limitReached(String message) =>
      ScanTransactionResult._(
        success: false,
        error: message,
      );
}

/// Leaderboard entry
class LeaderboardEntry {
  final int rank;
  final String uid;
  final String displayName;
  final String? photoURL;
  final int totalPoints;
  final int totalScans;

  const LeaderboardEntry({
    required this.rank,
    required this.uid,
    required this.displayName,
    this.photoURL,
    required this.totalPoints,
    required this.totalScans,
  });
}

/// Campus-wide statistics
class CampusStats {
  final int totalPoints;
  final int totalScans;
  final int totalUsers;

  const CampusStats({
    required this.totalPoints,
    required this.totalScans,
    required this.totalUsers,
  });
}

/// Transaction record
class TransactionRecord {
  final String id;
  final List<ScannedItem> items;
  final int totalPoints;
  final int itemCount;
  final String funFact;
  final String campusTip;
  final DateTime createdAt;

  const TransactionRecord({
    required this.id,
    required this.items,
    required this.totalPoints,
    required this.itemCount,
    required this.funFact,
    required this.campusTip,
    required this.createdAt,
  });
}

String _formatDate(dynamic timestamp) {
  if (timestamp == null) return 'unknown date';
  try {
    final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
    return '${date.day}/${date.month}/${date.year}';
  } catch (e) {
    return 'unknown date';
  }
}
