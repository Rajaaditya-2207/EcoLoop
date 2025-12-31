import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");

  // Initialize Firebase with web config
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDuUgN4lEdKY3E3WmMAi2hliLv4BG4NUyg",
      authDomain: "ecoloop-146d8.firebaseapp.com",
      projectId: "ecoloop-146d8",
      storageBucket: "ecoloop-146d8.firebasestorage.app",
      messagingSenderId: "626786994798",
      appId: "1:626786994798:web:47038d10dc87c923b5b47f",
      measurementId: "G-DD988NXGHB",
    ),
  );

  runApp(const EcoLoopApp());
}

class EcoLoopApp extends StatelessWidget {
  const EcoLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoLoop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AuthWrapper(),
    );
  }
}

/// Wrapper to handle auth state and route accordingly
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<bool> _hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_completed') ?? false;
  }

  Future<bool> _userExistsInFirestore(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      return doc.exists;
    } catch (e) {
      print('Error checking user exists: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.recycling_rounded,
                    size: 80,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }

        // Check if user is logged in
        if (snapshot.hasData && snapshot.data != null) {
          // Check if user profile exists in Firestore (returning user)
          return FutureBuilder<bool>(
            future: _userExistsInFirestore(snapshot.data!.uid),
            builder: (context, userExistsSnapshot) {
              if (userExistsSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              // Returning user - go directly to home
              if (userExistsSnapshot.data == true) {
                return const HomeScreen();
              }

              // New user - show welcome screen
              return const WelcomeScreen(isSignUpFlow: true);
            },
          );
        }

        // Not logged in
        return const LoginScreen();
      },
    );
  }
}
