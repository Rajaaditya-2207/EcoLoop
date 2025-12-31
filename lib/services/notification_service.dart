import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';
import '../models/rewards_models.dart';

/// Service for managing notifications and reminders
class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Check if user needs a streak reminder (hasn't scanned today)
  Future<bool> shouldSendStreakReminder(String userId) async {
    try {
      final profile = await _firestore.collection('users').doc(userId).get();
      if (!profile.exists) return false;

      final data = profile.data() as Map<String, dynamic>;
      final lastScanDate = (data['lastScanDate'] as Timestamp?)?.toDate();
      
      if (lastScanDate == null) return true; // Never scanned, send reminder

      final today = DateTime.now();
      final lastScan = DateTime(lastScanDate.year, lastScanDate.month, lastScanDate.day);
      final todayDate = DateTime(today.year, today.month, today.day);

      // If last scan was not today, send reminder
      return lastScan.isBefore(todayDate);
    } catch (e) {
      return false;
    }
  }

  /// Get coupons expiring in 1 day
  Future<List<Coupon>> getCouponsExpiringTomorrow(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('coupons')
          .where('userId', isEqualTo: userId)
          .where('isUsed', isEqualTo: false)
          .get();

      final coupons = snapshot.docs.map((doc) => Coupon.fromFirestore(doc)).toList();
      
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);

      return coupons.where((coupon) {
        final expiryDate = DateTime(
          coupon.expiryDate.year,
          coupon.expiryDate.month,
          coupon.expiryDate.day,
        );
        return expiryDate.isAtSameMomentAs(tomorrowDate);
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Show browser notification for streak reminder
  void showStreakReminder() {
    _showBrowserNotification(
      title: '🔥 Keep Your Streak Alive!',
      body: 'Don\'t forget to scan recyclables today to maintain your streak',
      tag: 'streak-reminder',
    );
  }

  /// Show browser notification for coupon expiry
  void showCouponExpiryReminder(Coupon coupon) {
    _showBrowserNotification(
      title: '⏰ Coupon Expiring Tomorrow!',
      body: '${coupon.discountDescription} at ${coupon.canteen} Canteen expires tomorrow. Use it now!',
      tag: 'coupon-expiry-${coupon.id}',
    );
  }

  /// Show browser notification (Web only)
  void _showBrowserNotification({
    required String title,
    required String body,
    String? tag,
  }) {
    // For web, we'll show an in-app notification since browser notifications
    // require user permission and service workers
    print('📢 Notification: $title - $body');
    // In a real implementation, you'd use the Notifications API
    // or a package like flutter_local_notifications
  }

  /// Check and send all pending reminders
  Future<void> checkAndSendReminders() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    // Check streak reminder
    final needsStreakReminder = await shouldSendStreakReminder(userId);
    if (needsStreakReminder) {
      showStreakReminder();
    }

    // Check coupon expiry reminders
    final expiringCoupons = await getCouponsExpiringTomorrow(userId);
    for (final coupon in expiringCoupons) {
      showCouponExpiryReminder(coupon);
    }
  }

  /// Schedule daily reminder check (call this on app start)
  void scheduleDailyReminders() {
    // Check reminders every hour
    Future.delayed(const Duration(hours: 1), () {
      checkAndSendReminders();
      scheduleDailyReminders(); // Reschedule
    });
  }
}
