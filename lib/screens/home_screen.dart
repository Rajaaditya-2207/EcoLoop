import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'leaderboard_screen.dart';
import 'scan_screen.dart';
import 'stats_screen.dart';
import 'rewards_screen.dart';
import 'profile_completion_screen.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _firestoreService = FirestoreService();
  final _notificationService = NotificationService();
  bool _checkedProfile = false;

  final List<Widget> _screens = const [
    StatsScreen(),      // Position 0 - Impact
    ScanScreen(),       // Position 1 - Scan
    LeaderboardScreen(), // Position 2 - Leaderboard
    RewardsScreen(),    // Position 3 - Rewards
  ];

  final List<NavigationDestination> _destinations = const [
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      selectedIcon: Icon(Icons.bar_chart_rounded),
      label: 'Impact',
    ),
    NavigationDestination(
      icon: Icon(Icons.qr_code_scanner_outlined),
      selectedIcon: Icon(Icons.qr_code_scanner_rounded),
      label: 'Scan',
    ),
    NavigationDestination(
      icon: Icon(Icons.leaderboard_outlined),
      selectedIcon: Icon(Icons.leaderboard_rounded),
      label: 'Leaderboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.card_giftcard_outlined),
      selectedIcon: Icon(Icons.card_giftcard_rounded),
      label: 'Rewards',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkProfileCompletion();
    _checkReminders();
  }

  Future<void> _checkReminders() async {
    // Wait a bit for the UI to load
    await Future.delayed(const Duration(seconds: 2));
    
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || !mounted) return;

    // Check for streak reminder
    final needsStreakReminder = await _notificationService.shouldSendStreakReminder(userId);
    if (needsStreakReminder && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Text('🔥'),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Keep your streak alive! Scan recyclables today.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'SCAN NOW',
            textColor: Colors.white,
            onPressed: () {
              setState(() => _currentIndex = 1); // Navigate to scan tab (position 1)
            },
          ),
        ),
      );
    }

    // Check for expiring coupons
    final expiringCoupons = await _notificationService.getCouponsExpiringTomorrow(userId);
    if (expiringCoupons.isNotEmpty && mounted) {
      final coupon = expiringCoupons.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Text('⏰'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Coupon expiring tomorrow: \\${coupon.discountDescription} at \\${coupon.canteen} Canteen',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.deepOrange,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'VIEW',
            textColor: Colors.white,
            onPressed: () {
              setState(() => _currentIndex = 3); // Navigate to rewards tab (position 3)
            },
          ),
        ),
      );
    }
  }

  Future<void> _checkProfileCompletion() async {
    if (_checkedProfile) return;
    
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final profile = await _firestoreService.getUserProfile(userId);
    if (profile != null && !profile.isProfileComplete) {
      if (mounted) {
        _checkedProfile = true;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const ProfileCompletionScreen(),
            fullscreenDialog: true,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: _destinations,
        animationDuration: const Duration(milliseconds: 400),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      ),
    );
  }
}
