import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'database_service.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;

  const AuthResult({required this.success, this.errorMessage});

  factory AuthResult.ok() => const AuthResult(success: true);

  factory AuthResult.fail(String message) =>
      AuthResult(success: false, errorMessage: message);
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // ── Session Stream ─────────────────────────────────────────────────────────

  /// Listen to this stream to know if the user is logged in or out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Gets the currently signed in Firebase user, if any.
  User? get currentUser => _auth.currentUser;

  /// True if a user session is active.
  bool get isLoggedIn => currentUser != null;

  // ── Auth Methods ───────────────────────────────────────────────────────────

  /// Sign in with [email] and [password].
  Future<AuthResult> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(e.message ?? 'Login failed. Please try again.');
    } catch (e) {
      return AuthResult.fail('An unexpected error occurred.');
    }
  }

  /// Create a new account with [email] and [password].
  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (password != confirmPassword) {
      return AuthResult.fail('Passwords do not match.');
    }
    
    try {
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Update display name
      await credential.user?.updateDisplayName(fullName);
      
      return AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(e.message ?? 'Registration failed.');
    } catch (e) {
      return AuthResult.fail('An unexpected error occurred.');
    }
  }

  /// Sign in with Google using the native sign-in dialog.
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        return AuthResult.fail('Google sign in was canceled.');
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      // Persist user profile via DatabaseService (Repository Pattern)
      if (user != null) {
        await DatabaseService.instance.saveUser(
          UserModel(
            uid: user.uid,
            displayName:
                user.displayName ?? googleUser.displayName ?? '',
            email: user.email ?? googleUser.email,
            photoUrl: user.photoURL ?? googleUser.photoUrl ?? '',
          ),
        );
      }

      return AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(e.message ?? 'Firebase Google Sign-In failed.');
    } catch (e) {
      return AuthResult.fail('Failed to sign in with Google: $e');
    }
  }

  /// Send a password-reset email to [email].
  Future<AuthResult> resetPassword(String email) async {
    if (email.isEmpty || !email.contains('@')) {
      return AuthResult.fail('Please enter a valid email address.');
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      return AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(e.message ?? 'Failed to send reset email.');
    } catch (e) {
      return AuthResult.fail('An unexpected error occurred.');
    }
  }

  /// Sign the current user out of both Firebase and Google.
  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
