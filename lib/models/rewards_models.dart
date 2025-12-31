import 'package:cloud_firestore/cloud_firestore.dart';

/// Coupon model for reward system
class Coupon {
  final String id;
  final String userId;
  final int discountPercentage; // 10%, 15%, or 20%
  final int maxPurchaseAmount; // 50rs, 100rs, or 150rs
  final String canteen; // Red, Blue, Green, Yellow
  final DateTime claimedAt;
  final bool isUsed;
  final DateTime? usedAt;

  const Coupon({
    required this.id,
    required this.userId,
    required this.discountPercentage,
    required this.maxPurchaseAmount,
    required this.canteen,
    required this.claimedAt,
    this.isUsed = false,
    this.usedAt,
  });

  /// Coupon validity is 7 days from claimed date
  DateTime get expiryDate => claimedAt.add(const Duration(days: 7));

  /// Check if coupon is expired
  bool get isExpired => DateTime.now().isAfter(expiryDate);

  /// Check if coupon is valid (not used and not expired)
  bool get isValid => !isUsed && !isExpired;

  factory Coupon.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Coupon(
      id: doc.id,
      userId: data['userId'] as String,
      discountPercentage: data['discountPercentage'] as int,
      maxPurchaseAmount: data['maxPurchaseAmount'] as int,
      canteen: data['canteen'] as String,
      claimedAt: (data['claimedAt'] as Timestamp).toDate(),
      isUsed: data['isUsed'] as bool? ?? false,
      usedAt: (data['usedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'discountPercentage': discountPercentage,
    'maxPurchaseAmount': maxPurchaseAmount,
    'canteen': canteen,
    'claimedAt': Timestamp.fromDate(claimedAt),
    'isUsed': isUsed,
    'usedAt': usedAt != null ? Timestamp.fromDate(usedAt!) : null,
  };

  /// Get discount description
  String get discountDescription => '$discountPercentage% OFF up to ₹$maxPurchaseAmount';

  /// Get canteen color
  String get canteenColor {
    switch (canteen.toLowerCase()) {
      case 'red':
        return '🔴';
      case 'blue':
        return '🔵';
      case 'green':
        return '🟢';
      case 'yellow':
        return '🟡';
      default:
        return '⚪';
    }
  }
}

/// Friend request model
class FriendRequest {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderPhoto;
  final String receiverId;
  final FriendRequestStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;

  const FriendRequest({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhoto,
    required this.receiverId,
    required this.status,
    required this.createdAt,
    this.respondedAt,
  });

  factory FriendRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendRequest(
      id: doc.id,
      senderId: data['senderId'] as String,
      senderName: data['senderName'] as String,
      senderPhoto: data['senderPhoto'] as String?,
      receiverId: data['receiverId'] as String,
      status: FriendRequestStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => FriendRequestStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      respondedAt: (data['respondedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'senderId': senderId,
    'senderName': senderName,
    'senderPhoto': senderPhoto,
    'receiverId': receiverId,
    'status': status.name,
    'createdAt': Timestamp.fromDate(createdAt),
    'respondedAt': respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
  };
}

/// Friend request status enum
enum FriendRequestStatus {
  pending,
  accepted,
  rejected,
}
