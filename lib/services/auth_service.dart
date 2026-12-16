import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

/// Thrown when the user closes the Google account picker.
class AuthCancelled implements Exception {
  const AuthCancelled();
}

/// Thrown while we wait after Firebase answered "too many requests".
class AuthCooldown implements Exception {
  const AuthCooldown();
}

/// All Firebase Authentication logic: Google and Email/Password.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Created only when Google login is used. Creating it at start-up crashed on web
  // (it needs a web client id), which broke Register and Login.
  late final GoogleSignIn _google = GoogleSignIn();

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  static DateTime? _blockedUntil;

  /// Readable reason why the last sign-up verification email could not be sent
  /// (null = it was sent). Shown on the "Verify your email" screen.
  String? verificationSendError;

  /// Stops calling Firebase for 2 minutes after a "too-many-requests" error.
  Future<T> _guard<T>(Future<T> Function() action) async {
    final until = _blockedUntil;
    if (until != null && DateTime.now().isBefore(until)) throw const AuthCooldown();
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        _blockedUntil = DateTime.now().add(const Duration(minutes: 2));
      }
      rethrow;
    }
  }

  // ---------------- Google ----------------
  // Google accounts are already verified by Google, so no code or link is needed.
  Future<UserCredential> signInWithGoogle() => _guard(() async {
        try {
          if (kIsWeb) {
            final provider = GoogleAuthProvider()
              ..setCustomParameters({'prompt': 'select_account'});
            return await _auth.signInWithPopup(provider);
          }
          final account = await _google.signIn();
          if (account == null) throw const AuthCancelled();
          final tokens = await account.authentication;
          final credential = GoogleAuthProvider.credential(
            accessToken: tokens.accessToken,
            idToken: tokens.idToken,
          );
          return await _auth.signInWithCredential(credential);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'cancelled-popup-request') throw const AuthCancelled();
          if (e.code == 'invalid-credential') {
            throw FormatException('google-config: ${e.message}');
          }
          rethrow;
        }
      });

  // ---------------- Email / Password ----------------
  /// Creates the account and emails Firebase's verification link (free).
  /// The "Verify your email" screen lets the user resend it.
  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _guard(() => _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ));
    verificationSendError = null;
    try {
      await cred.user?.updateDisplayName(name.trim());
    } catch (e) {
      debugPrint('Could not save display name: $e'); // not important for sign-up
    }
    // The first send can fail (network, Firebase limits). Try twice, and if it still
    // fails remember why so the Verify screen can tell the user and let them resend.
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        await sendEmailVerification();
        verificationSendError = null;
        break;
      } catch (e) {
        verificationSendError = friendlyError(e);
        if (attempt == 0) await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    return cred;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _guard(
        () => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));
  }

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  // ---------------- Email verification link ----------------
  // (The 6-digit email code needs the paid Cloud Functions plan, so the free setup
  // uses Firebase's verification link instead.)
  Future<void> sendEmailVerification() => _guard<void>(() async {
        await _auth.currentUser?.sendEmailVerification();
      });

  Future<bool> reloadAndCheckVerified() => _guard(() async {
        await _auth.currentUser?.reload();
        final user = _auth.currentUser;
        if (user == null || !user.emailVerified) return false;
        await user.getIdToken(true);
        return true;
      });

  // ---------------- Session ----------------
  /// Asks Firebase's servers to confirm the saved login. Returns false only when the
  /// server says the session is over (account deleted or disabled, password changed,
  /// token revoked). Offline or temporary errors count as valid, so people are never
  /// logged out just because they have no internet.
  Future<bool> sessionStillValid() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.getIdToken(true);
      return true;
    } on FirebaseAuthException catch (e) {
      const ended = {
        'user-token-expired',
        'user-disabled',
        'user-not-found',
        'invalid-user-token',
      };
      return !ended.contains(e.code);
    } catch (_) {
      return true;
    }
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb) await _google.signOut();
    } catch (_) {
      // Google was not used for this session - ignore.
    }
    await _auth.signOut();
  }

  /// Deletes the Firebase account. Firestore data is cleaned by a Cloud Function.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.delete();
  }

  // ---------------- Errors ----------------
  /// Converts technical errors into simple English for the user.
  static String friendlyError(Object e) {
    // Shows the real error in the Android Studio Run window to help fix problems.
    debugPrint('AUTH ERROR: $e');
    if (e is AuthCooldown) return 'Too many tries. Please wait 2 minutes.';
    if (e is FormatException && e.message.startsWith('google-config')) {
      return 'Google sign-in is not set up correctly for this app. Use email for now.';
    }
    if (e is PlatformException && e.code == 'sign_in_failed') {
      return 'Google sign-in is not set up for this app build. Use email for now.';
    }
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'popup-closed-by-user':
          return 'The Google window closed before sign-in finished. Please try again.';
        case 'popup-blocked':
          return 'Your browser blocked the Google window. Allow pop-ups and try again.';
        case 'unauthorized-domain':
          return 'This web address is not authorised for Google sign-in.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled yet.';
        case 'invalid-email':
          return 'This email address is not valid.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email or password is wrong. Please try again.';
        case 'email-already-in-use':
          return 'This email is already registered. Try logging in.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'too-many-requests':
          return 'Too many tries. Please wait a few minutes.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'requires-recent-login':
          return 'Please log in again, then try this action.';
        case 'account-exists-with-different-credential':
          return 'This email is used with another login method.';
        default:
          return e.message ?? 'Login failed. Please try again.';
      }
    }
    if (e is FirebaseException) {
      // Firestore problems after the login worked.
      switch (e.code) {
        case 'permission-denied':
          return 'Your account was made, but the database refused it. '
              'Deploy the Firestore rules, then tap Try again.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Server is not reachable. Please try again.';
        case 'not-found':
          return 'The database is not created yet. Create it in Firebase, then try again.';
      }
    }
    final text = e.toString().toLowerCase();
    if (text.contains('socketexception') || text.contains('network')) {
      return 'No internet connection. Please check your network.';
    }
    if (text.contains('unavailable')) {
      return 'Server is not reachable. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}
