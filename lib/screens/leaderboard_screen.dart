import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../services/friends_service.dart';
import '../models/user_profile.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final FriendsService _friendsService = FriendsService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  late TabController _tabController;
  UserProfile? _currentUserProfile;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadCurrentUserProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUserProfile() async {
    if (_currentUserId != null) {
      final profile = await _firestoreService.getUserProfile(_currentUserId!);
      if (mounted) {
        setState(() => _currentUserProfile = profile);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Campus Leaderboard',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primaryContainer,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Campus Stats Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildCampusStatsCard(colorScheme),
            ),
          ),

          // Tab Bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyTabBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: colorScheme.primary,
                unselectedLabelColor: colorScheme.onSurface.withOpacity(0.6),
                indicatorColor: colorScheme.primary,
                labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                tabs: const [
                  Tab(text: 'Overall'),
                  Tab(text: 'Department'),
                  Tab(text: 'Friends'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverallLeaderboard(colorScheme),
            _buildDepartmentLeaderboard(colorScheme),
            _buildFriendsLeaderboard(colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildCampusStatsCard(ColorScheme colorScheme) {
    return StreamBuilder<CampusStats?>(
      stream: _firestoreService.getCampusStats(),
      builder: (context, snapshot) {
        final stats = snapshot.data;
        
        return Card(
          elevation: 4,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorScheme.secondaryContainer,
                  colorScheme.tertiaryContainer,
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn(
                  icon: Icons.recycling_rounded,
                  value: _formatNumber(stats?.totalScans ?? 0),
                  label: 'Total Scans',
                  colorScheme: colorScheme,
                ),
                Container(
                  width: 1,
                  height: 50,
                  color: colorScheme.outline.withOpacity(0.3),
                ),
                _buildStatColumn(
                  icon: Icons.stars_rounded,
                  value: _formatNumber(stats?.totalPoints ?? 0),
                  label: 'Total Points',
                  colorScheme: colorScheme,
                ),
                Container(
                  width: 1,
                  height: 50,
                  color: colorScheme.outline.withOpacity(0.3),
                ),
                _buildStatColumn(
                  icon: Icons.people_rounded,
                  value: _formatNumber(stats?.totalUsers ?? 0),
                  label: 'Recyclers',
                  colorScheme: colorScheme,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String value,
    required String label,
    required ColorScheme colorScheme,
  }) {
    return Column(
      children: [
        Icon(icon, color: colorScheme.primary, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSecondaryContainer,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: colorScheme.onSecondaryContainer.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildTopThreeCard(
    LeaderboardEntry entry,
    int index,
    ColorScheme colorScheme,
    bool isCurrentUser,
  ) {
    final medals = ['🥇', '🥈', '🥉'];
    final colors = [
      const Color(0xFFFFD700), // Gold
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFFCD7F32), // Bronze
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: isCurrentUser ? 8 : 4,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: isCurrentUser
                ? Border.all(color: colorScheme.primary, width: 2)
                : null,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors[index].withOpacity(0.2),
                colors[index].withOpacity(0.05),
              ],
            ),
          ),
          child: Row(
            children: [
              Text(
                medals[index],
                style: const TextStyle(fontSize: 36),
              ),
              const SizedBox(width: 16),
              CircleAvatar(
                radius: 24,
                backgroundImage: entry.photoURL != null
                    ? NetworkImage(entry.photoURL!)
                    : null,
                child: entry.photoURL == null
                    ? Icon(Icons.person, color: colorScheme.onPrimaryContainer)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.displayName,
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isCurrentUser) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'YOU',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${entry.totalScans} scans',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.totalPoints}',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                  Text(
                    'points',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaderboardTile(
    LeaderboardEntry entry,
    ColorScheme colorScheme,
    bool isCurrentUser,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: isCurrentUser ? 4 : 1,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: isCurrentUser
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.primary, width: 2),
                )
              : null,
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  '#${entry.rank}',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ),
              CircleAvatar(
                radius: 20,
                backgroundImage: entry.photoURL != null
                    ? NetworkImage(entry.photoURL!)
                    : null,
                child: entry.photoURL == null
                    ? Icon(Icons.person, size: 20)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.displayName,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'YOU',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '${entry.totalPoints} pts',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  Widget _buildOverallLeaderboard(ColorScheme colorScheme) {
    return StreamBuilder<List<LeaderboardEntry>>(
      stream: _firestoreService.getLeaderboard(),
      builder: (context, snapshot) => _buildLeaderboardContent(snapshot, colorScheme, 'overall'),
    );
  }

  Widget _buildDepartmentLeaderboard(ColorScheme colorScheme) {
    if (_currentUserProfile?.department == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.school_outlined, size: 64, color: colorScheme.onSurface.withOpacity(0.3)),
              const SizedBox(height: 16),
              Text(
                'Department Required',
                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Complete your profile to view department leaderboard',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<List<UserProfile>>(
      stream: _firestoreService.getUsersByDepartment(_currentUserProfile!.department!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                  const SizedBox(height: 16),
                  Text(
                    'Unable to Load',
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Firestore index may be building. This can take a few minutes for new deployments.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {});
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final profiles = snapshot.data ?? [];
        
        if (profiles.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 64, color: colorScheme.onSurface.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text(
                    'No Recyclers Yet',
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Be the first from ${_currentUserProfile!.department} to start recycling!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        
        final entries = profiles
            .asMap()
            .entries
            .map((e) => LeaderboardEntry(
                  rank: e.key + 1,
                  uid: e.value.uid,
                  displayName: e.value.displayName,
                  photoURL: e.value.photoURL,
                  totalPoints: e.value.totalPoints,
                  totalScans: e.value.totalScans,
                ))
            .toList();

        return _buildLeaderboardList(entries, colorScheme);
      },
    );
  }

  Widget _buildFriendsLeaderboard(ColorScheme colorScheme) {
    if (_currentUserProfile?.friends.isEmpty ?? true) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: colorScheme.onSurface.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text(
              'No friends yet!',
              style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Add friends to see their rankings',
              style: GoogleFonts.poppins(color: colorScheme.onSurface.withOpacity(0.6)),
            ),
          ],
        ),
      );
    }

    return FutureBuilder<List<UserProfile>>(
      future: _friendsService.getFriendsProfiles(_currentUserProfile!.friends),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        var profiles = snapshot.data ?? [];
        profiles.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));

        final entries = profiles
            .asMap()
            .entries
            .map((e) => LeaderboardEntry(
                  rank: e.key + 1,
                  uid: e.value.uid,
                  displayName: e.value.displayName,
                  photoURL: e.value.photoURL,
                  totalPoints: e.value.totalPoints,
                  totalScans: e.value.totalScans,
                ))
            .toList();

        return _buildLeaderboardList(entries, colorScheme);
      },
    );
  }

  Widget _buildLeaderboardContent(
      AsyncSnapshot<List<LeaderboardEntry>> snapshot, ColorScheme colorScheme, String type) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorScheme.error),
            const SizedBox(height: 16),
            Text('Failed to load leaderboard'),
          ],
        ),
      );
    }

    final entries = snapshot.data ?? [];
    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events_outlined, size: 64, color: colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text('No recyclers yet!', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Be the first to scan and earn points.', style: GoogleFonts.poppins(color: colorScheme.onSurface.withOpacity(0.6))),
          ],
        ),
      );
    }

    return _buildLeaderboardList(entries, colorScheme);
  }

  Widget _buildLeaderboardList(List<LeaderboardEntry> entries, ColorScheme colorScheme) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final isCurrentUser = entry.uid == _currentUserId;

        if (index < 3) {
          return _buildTopThreeCard(entry, index, colorScheme, isCurrentUser);
        }

        return _buildLeaderboardTile(entry, colorScheme, isCurrentUser);
      },
    );
  }
}

// Sticky tab bar delegate
class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _StickyTabBarDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_StickyTabBarDelegate oldDelegate) => false;
}
