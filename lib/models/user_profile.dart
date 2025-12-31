import 'package:cloud_firestore/cloud_firestore.dart';

/// User profile model matching Firestore schema
class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String? photoURL;
  final int totalPoints;
  final int totalScans;
  final int streakDays;
  final DateTime? lastScanAt;
  final DateTime createdAt;
  final Map<String, int> materials;
  
  // Daily limits tracking
  final int dailyScans;
  final int dailyPoints;
  final DateTime? lastResetDate;

  // New fields for profile completion
  final String? department;
  final String? year;
  
  // Friends system
  final List<String> friends; // List of friend UIDs

  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoURL,
    this.totalPoints = 0,
    this.totalScans = 0,
    this.streakDays = 0,
    this.lastScanAt,
    required this.createdAt,
    this.materials = const {},
    this.dailyScans = 0,
    this.dailyPoints = 0,
    this.lastResetDate,
    this.department,
    this.year,
    this.friends = const [],
  });

  /// Check if profile is complete
  bool get isProfileComplete => department != null && year != null;

  /// Default materials map
  static Map<String, int> get defaultMaterials => {
    'Plastic': 0,
    'Paper': 0,
    'Metal': 0,
    'Glass': 0,
    'E-Waste': 0,
    'Organic': 0,
    'Other': 0,
  };

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProfile(
      uid: doc.id,
      email: data['email'] as String,
      displayName: data['displayName'] as String,
      photoURL: data['photoURL'] as String?,
      totalPoints: data['totalPoints'] as int? ?? 0,
      totalScans: data['totalScans'] as int? ?? 0,
      streakDays: data['streakDays'] as int? ?? 0,
      lastScanAt: (data['lastScanAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      materials: Map<String, int>.from(data['materials'] ?? defaultMaterials),
      dailyScans: data['dailyScans'] as int? ?? 0,
      dailyPoints: data['dailyPoints'] as int? ?? 0,
      lastResetDate: (data['lastResetDate'] as Timestamp?)?.toDate(),
      department: data['department'] as String?,
      year: data['year'] as String?,
      friends: List<String>.from(data['friends'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'email': email,
    'displayName': displayName,
    'photoURL': photoURL,
    'totalPoints': totalPoints,
    'totalScans': totalScans,
    'streakDays': streakDays,
    'lastScanAt': lastScanAt != null ? Timestamp.fromDate(lastScanAt!) : null,
    'createdAt': Timestamp.fromDate(createdAt),
    'materials': materials,
    'dailyScans': dailyScans,
    'dailyPoints': dailyPoints,
    'lastResetDate': lastResetDate != null ? Timestamp.fromDate(lastResetDate!) : null,
    'department': department,
    'year': year,
    'friends': friends,
  };

  UserProfile copyWith({
    int? totalPoints,
    int? totalScans,
    int? streakDays,
    DateTime? lastScanAt,
    Map<String, int>? materials,
    int? dailyScans,
    int? dailyPoints,
    DateTime? lastResetDate,
    String? department,
    String? year,
    List<String>? friends,
  }) {
    return UserProfile(
      uid: uid,
      email: email,
      displayName: displayName,
      photoURL: photoURL,
      totalPoints: totalPoints ?? this.totalPoints,
      totalScans: totalScans ?? this.totalScans,
      streakDays: streakDays ?? this.streakDays,
      lastScanAt: lastScanAt ?? this.lastScanAt,
      createdAt: createdAt,
      materials: materials ?? this.materials,
      dailyScans: dailyScans ?? this.dailyScans,
      dailyPoints: dailyPoints ?? this.dailyPoints,
      lastResetDate: lastResetDate ?? this.lastResetDate,
      department: department ?? this.department,
      year: year ?? this.year,
      friends: friends ?? this.friends,
    );
  }
}
