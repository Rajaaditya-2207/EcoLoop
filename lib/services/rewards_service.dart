import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rewards_models.dart';
import '../models/user_profile.dart';

/// Service for managing rewards and coupons
class RewardsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int pointsRequiredForCoupon = 1000;
  static const List<String> canteens = ['Red', 'Blue', 'Green', 'Yellow'];
  
  // Coupon tiers: [discount%, maxAmount]
  static const List<Map<String, int>> couponTiers = [
    {'discount': 10, 'maxAmount': 50},
    {'discount': 15, 'maxAmount': 100},
    {'discount': 20, 'maxAmount': 150},
  ];

  /// Claim a random coupon for 1000 points
  Future<ClaimResult> claimRandomCoupon(String userId) async {
    return _firestore.runTransaction<ClaimResult>((transaction) async {
      final userRef = _firestore.collection('users').doc(userId);
      final userDoc = await transaction.get(userRef);

      if (!userDoc.exists) {
        return ClaimResult.error('User not found');
      }

      final profile = UserProfile.fromFirestore(userDoc);

      // Check if user has enough points
      if (profile.totalPoints < pointsRequiredForCoupon) {
        return ClaimResult.error(
          'Not enough points! You need $pointsRequiredForCoupon points (You have: ${profile.totalPoints})',
        );
      }

      // Generate random coupon
      final random = Random();
      final tier = couponTiers[random.nextInt(couponTiers.length)];
      final canteen = canteens[random.nextInt(canteens.length)];

      final coupon = Coupon(
        id: '', // Will be set by Firestore
        userId: userId,
        discountPercentage: tier['discount']!,
        maxPurchaseAmount: tier['maxAmount']!,
        canteen: canteen,
        claimedAt: DateTime.now(),
      );

      // Deduct points
      transaction.update(userRef, {
        'totalPoints': FieldValue.increment(-pointsRequiredForCoupon),
      });

      // Create coupon document
      final couponRef = _firestore.collection('coupons').doc();
      transaction.set(couponRef, coupon.toFirestore());

      return ClaimResult.success(
        coupon.copyWith(id: couponRef.id),
        profile.totalPoints - pointsRequiredForCoupon,
      );
    });
  }

  /// Get user's coupons
  Stream<List<Coupon>> getUserCoupons(String userId, {bool activeOnly = false}) {
    var query = _firestore
        .collection('coupons')
        .where('userId', isEqualTo: userId)
        .orderBy('claimedAt', descending: true);

    if (activeOnly) {
      query = query.where('isUsed', isEqualTo: false) as Query<Map<String, dynamic>>;
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Coupon.fromFirestore(doc)).toList();
    });
  }

  /// Mark coupon as used
  Future<bool> useCoupon(String couponId) async {
    try {
      await _firestore.collection('coupons').doc(couponId).update({
        'isUsed': true,
        'usedAt': Timestamp.fromDate(DateTime.now()),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get coupon by ID
  Future<Coupon?> getCoupon(String couponId) async {
    final doc = await _firestore.collection('coupons').doc(couponId).get();
    if (!doc.exists) return null;
    return Coupon.fromFirestore(doc);
  }
}

/// Result of coupon claim
class ClaimResult {
  final bool success;
  final Coupon? coupon;
  final int? remainingPoints;
  final String? error;

  ClaimResult._({
    required this.success,
    this.coupon,
    this.remainingPoints,
    this.error,
  });

  factory ClaimResult.success(Coupon coupon, int remainingPoints) =>
      ClaimResult._(
        success: true,
        coupon: coupon,
        remainingPoints: remainingPoints,
      );

  factory ClaimResult.error(String message) => ClaimResult._(
        success: false,
        error: message,
      );
}

/// Extension to add copyWith to Coupon
extension CouponCopyWith on Coupon {
  Coupon copyWith({
    String? id,
    String? userId,
    int? discountPercentage,
    int? maxPurchaseAmount,
    String? canteen,
    DateTime? claimedAt,
    bool? isUsed,
    DateTime? usedAt,
  }) {
    return Coupon(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      discountPercentage: discountPercentage ?? this.discountPercentage,
      maxPurchaseAmount: maxPurchaseAmount ?? this.maxPurchaseAmount,
      canteen: canteen ?? this.canteen,
      claimedAt: claimedAt ?? this.claimedAt,
      isUsed: isUsed ?? this.isUsed,
      usedAt: usedAt ?? this.usedAt,
    );
  }
}
