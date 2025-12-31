import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rewards_models.dart';
import '../models/user_profile.dart';

/// Service for managing friends and friend requests
class FriendsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send a friend request
  Future<FriendRequestResult> sendFriendRequest({
    required String senderId,
    required String senderName,
    String? senderPhoto,
    required String receiverId,
  }) async {
    try {
      // Check if already friends
      final senderDoc = await _firestore.collection('users').doc(senderId).get();
      if (senderDoc.exists) {
        final senderProfile = UserProfile.fromFirestore(senderDoc);
        if (senderProfile.friends.contains(receiverId)) {
          return FriendRequestResult.error('Already friends with this user');
        }
      }

      // Check if request already exists
      final existingRequest = await _firestore
          .collection('friend_requests')
          .where('senderId', isEqualTo: senderId)
          .where('receiverId', isEqualTo: receiverId)
          .where('status', isEqualTo: FriendRequestStatus.pending.name)
          .get();

      if (existingRequest.docs.isNotEmpty) {
        return FriendRequestResult.error('Friend request already sent');
      }

      // Create friend request
      final request = FriendRequest(
        id: '',
        senderId: senderId,
        senderName: senderName,
        senderPhoto: senderPhoto,
        receiverId: receiverId,
        status: FriendRequestStatus.pending,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('friend_requests')
          .add(request.toFirestore());

      return FriendRequestResult.success('Friend request sent!', docRef.id);
    } catch (e) {
      return FriendRequestResult.error('Failed to send request: $e');
    }
  }

  /// Accept a friend request
  Future<FriendRequestResult> acceptFriendRequest(String requestId) async {
    return _firestore.runTransaction<FriendRequestResult>((transaction) async {
      try {
        final requestRef = _firestore.collection('friend_requests').doc(requestId);
        final requestDoc = await transaction.get(requestRef);

        if (!requestDoc.exists) {
          return FriendRequestResult.error('Request not found');
        }

        final request = FriendRequest.fromFirestore(requestDoc);

        // Update request status
        transaction.update(requestRef, {
          'status': FriendRequestStatus.accepted.name,
          'respondedAt': Timestamp.fromDate(DateTime.now()),
        });

        // Add to both users' friends list
        final senderRef = _firestore.collection('users').doc(request.senderId);
        final receiverRef = _firestore.collection('users').doc(request.receiverId);

        transaction.update(senderRef, {
          'friends': FieldValue.arrayUnion([request.receiverId]),
        });

        transaction.update(receiverRef, {
          'friends': FieldValue.arrayUnion([request.senderId]),
        });

        return FriendRequestResult.success('Friend request accepted!', requestId);
      } catch (e) {
        return FriendRequestResult.error('Failed to accept request: $e');
      }
    });
  }

  /// Reject a friend request
  Future<FriendRequestResult> rejectFriendRequest(String requestId) async {
    try {
      await _firestore.collection('friend_requests').doc(requestId).update({
        'status': FriendRequestStatus.rejected.name,
        'respondedAt': Timestamp.fromDate(DateTime.now()),
      });

      return FriendRequestResult.success('Friend request rejected', requestId);
    } catch (e) {
      return FriendRequestResult.error('Failed to reject request: $e');
    }
  }

  /// Get pending friend requests for a user
  Stream<List<FriendRequest>> getPendingRequests(String userId) {
    return _firestore
        .collection('friend_requests')
        .where('receiverId', isEqualTo: userId)
        .where('status', isEqualTo: FriendRequestStatus.pending.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => FriendRequest.fromFirestore(doc)).toList();
    });
  }

  /// Get user's friends profiles
  Future<List<UserProfile>> getFriendsProfiles(List<String> friendIds) async {
    if (friendIds.isEmpty) return [];

    final friends = <UserProfile>[];
    
    // Firestore 'in' query supports up to 10 items, so batch them
    for (var i = 0; i < friendIds.length; i += 10) {
      final batch = friendIds.skip(i).take(10).toList();
      final snapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      friends.addAll(
        snapshot.docs.map((doc) => UserProfile.fromFirestore(doc)),
      );
    }

    return friends;
  }

  /// Remove a friend
  Future<bool> removeFriend(String userId, String friendId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final userRef = _firestore.collection('users').doc(userId);
        final friendRef = _firestore.collection('users').doc(friendId);

        transaction.update(userRef, {
          'friends': FieldValue.arrayRemove([friendId]),
        });

        transaction.update(friendRef, {
          'friends': FieldValue.arrayRemove([userId]),
        });
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update user profile (department and year)
  Future<bool> updateUserProfile({
    required String userId,
    required String department,
    required String year,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'department': department,
        'year': year,
      });
      return true;
    } catch (e) {
      return false;
    }
  }
}

/// Result of friend request action
class FriendRequestResult {
  final bool success;
  final String message;
  final String? requestId;

  FriendRequestResult._({
    required this.success,
    required this.message,
    this.requestId,
  });

  factory FriendRequestResult.success(String message, String? requestId) =>
      FriendRequestResult._(
        success: true,
        message: message,
        requestId: requestId,
      );

  factory FriendRequestResult.error(String message) => FriendRequestResult._(
        success: false,
        message: message,
      );
}
