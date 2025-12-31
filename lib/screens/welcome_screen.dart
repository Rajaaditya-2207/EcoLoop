import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

/// Welcome screen for first-time users to read rules before using the app
class WelcomeScreen extends StatefulWidget {
  final bool isSignUpFlow;

  const WelcomeScreen({super.key, this.isSignUpFlow = false});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _currentPage = 0;
  final PageController _pageController = PageController();
  bool _acceptedTerms = false;
  bool _isLoading = false;
  final AuthService _authService = AuthService();

  final List<WelcomePageData> _pages = [
    WelcomePageData(
      icon: Icons.recycling_rounded,
      title: 'Welcome to EcoLoop!',
      description:
          'Join SMVEC\'s circular economy initiative. Scan recyclables, earn points, and make a real impact on campus sustainability.',
      color: AppTheme.primarySeed,
    ),
    WelcomePageData(
      icon: Icons.camera_alt_rounded,
      title: 'How It Works',
      description: '1. Scan recyclables using your camera\n'
          '2. Our AI identifies items & awards points\n'
          '3. Compete on the leaderboard\n'
          '4. Track your environmental impact',
      color: AppTheme.secondaryColor,
    ),
    WelcomePageData(
      icon: Icons.rule_rounded,
      title: 'Important Rules',
      description: '• Maximum 5 items per scan\n'
          '• 1-minute cooldown between scans\n'
          '• Daily limit: 10 scans, 500 points\n'
          '• Only @smvec.ac.in emails allowed\n'
          '• 7-day streak bonus: +200 points\n'
          '• Points: Plastic=10, Paper=5, Metal=15, Glass=12, E-Waste=25, Organic=3',
      color: Color(0xFF4CAF50),
    ),
    WelcomePageData(
      icon: Icons.verified_user_rounded,
      title: 'Fair Play Policy',
      description: '• No duplicate scans of same items\n'
          '• Authentic recyclables only\n'
          '• No gaming the system\n'
          '• Violations may result in account suspension\n'
          '• Use campus recycling bins after scanning',
      color: Color(0xFFF44336),
    ),
  ];

  Future<void> _completeOnboarding() async {
    if (widget.isSignUpFlow) {
      // Sign-up flow: proceed to Google authentication
      setState(() => _isLoading = true);

      final result = await _authService.signInWithGoogle();

      setState(() => _isLoading = false);

      if (!mounted) return;

      if (result.success) {
        // Mark onboarding as complete
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('onboarding_completed', true);

        // Navigate to home screen with welcome dialog
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
        
        // Show welcome dialog for new users
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Row(
                  children: [
                    Icon(Icons.celebration, color: AppTheme.primarySeed, size: 28),
                    const SizedBox(width: 8),
                    const Text('Welcome to EcoLoop!', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                content: Text(
                  'You\'re all set! Start scanning recyclables to earn points and make an impact.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Start Scanning!', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            );
          }
        });
      } else if (result.cancelled) {
        // User cancelled, go back to login
        Navigator.of(context).pop();
      } else {
        // Show error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Sign up failed'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } else {
      // Normal onboarding flow (user already authenticated)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', true);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: List.generate(
                  _pages.length,
                  (index) => Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _currentPage >= index
                            ? AppTheme.primarySeed
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                    if (index != _pages.length - 1) {
                      _acceptedTerms = false;
                    }
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: page.color.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            page.icon,
                            size: 80,
                            color: page.color,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Title
                        Text(
                          page.title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),

                        // Description
                        Text(
                          page.description,
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // Accept terms checkbox (last page only)
                        if (index == _pages.length - 1)
                          CheckboxListTile(
                            value: _acceptedTerms,
                            onChanged: (value) {
                              setState(() {
                                _acceptedTerms = value ?? false;
                              });
                            },
                            title: const Text(
                              'I have read and agree to follow these rules',
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Navigation buttons
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Skip button (not on last page)
                  if (_currentPage < _pages.length - 1)
                    TextButton(
                      onPressed: () {
                        _pageController.animateToPage(
                          _pages.length - 1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: const Text('Skip'),
                    )
                  else
                    const SizedBox.shrink(),

                  // Next/Get Started button
                  ElevatedButton(
                    onPressed: _currentPage == _pages.length - 1
                        ? (_acceptedTerms && !_isLoading
                            ? _completeOnboarding
                            : null)
                        : () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _currentPage == _pages.length - 1
                                ? (widget.isSignUpFlow
                                    ? 'Complete Sign Up'
                                    : 'Get Started')
                                : 'Next',
                            style: const TextStyle(fontSize: 16),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WelcomePageData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  WelcomePageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}
