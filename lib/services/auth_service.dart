import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';

/// Authentication service with @smvec.ac.in domain restriction
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Domain restriction - change this to your college domain
  static const String allowedDomain = 'smvec.ac.in';

  /// Current user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Current user
  User? get currentUser => _auth.currentUser;

  /// Check if user is logged in
  bool get isLoggedIn => currentUser != null;

  /// Sign in with Google (restricted to college domain)
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Trigger Google Sign In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return AuthResult.cancelled();
      }

      // Validate email domain
      final email = googleUser.email;
      if (!email.endsWith('@$allowedDomain')) {
        await _googleSignIn.signOut();
        return AuthResult.error(
          'Access restricted to @$allowedDomain email addresses only.',
        );
      }

      // Get auth credentials
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final user = userCredential.user;
      if (user == null) {
        return AuthResult.error('Failed to sign in. Please try again.');
      }

      // Create/update user profile in Firestore
      await _createOrUpdateUserProfile(user);

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(e.message ?? 'Authentication failed.');
    } catch (e) {
      return AuthResult.error('An unexpected error occurred: $e');
    }
  }

  /// Create or update user profile in Firestore
  Future<void> _createOrUpdateUserProfile(User user) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();

    if (!doc.exists) {
      // Create new user profile
      final profile = UserProfile(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? 'EcoLoop User',
        photoURL: user.photoURL,
        createdAt: DateTime.now(),
        materials: UserProfile.defaultMaterials,
      );
      await docRef.set(profile.toFirestore());
    } else {
      // Update last login (optional)
      await docRef.update({
        'displayName': user.displayName,
        'photoURL': user.photoURL,
      });
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Get user profile
  Future<UserProfile?> getUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;

    return UserProfile.fromFirestore(doc);
  }

  /// Stream user profile changes
  Stream<UserProfile?> userProfileStream() {
    final user = currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.exists ? UserProfile.fromFirestore(doc) : null);
  }
}

/// Result of authentication attempt
class AuthResult {
  final bool success;
  final User? user;
  final String? error;
  final bool cancelled;

  AuthResult._({
    required this.success,
    this.user,
    this.error,
    this.cancelled = false,
  });

  factory AuthResult.success(User user) => AuthResult._(
        success: true,
        user: user,
      );

  factory AuthResult.error(String message) => AuthResult._(
        success: false,
        error: message,
      );

  factory AuthResult.cancelled() => AuthResult._(
        success: false,
        cancelled: true,
      );
}
