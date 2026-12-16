import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/interview_profile.dart';
import '../models/prep_plan.dart';
import '../models/user_model.dart';
import '../models/user_profile_details.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';

enum AuthStatus { initializing, unauthenticated, loadingData, ready, error }

/// Holds the login state, the user document and the interview profile.
/// Screens read it with context.watch<AuthProvider>().
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._db) {
    _sub = _auth.authChanges.listen(_onAuthChanged);
  }

  final AuthService _auth;
  final FirestoreService _db;
  StreamSubscription<User?>? _sub;

  AuthStatus status = AuthStatus.initializing;
  User? firebaseUser;
  UserModel? userModel;
  InterviewProfile? profile;

  /// Optional personal details (phone, city, education, skills...).
  UserProfileDetails details = UserProfileDetails.empty;
  final ProfileService _profileService = ProfileService();
  String? errorMessage;

  /// Why the verification email could not be sent (null = sent / not tried).
  String? verificationError;

  // Values typed on the login screen, used when the user document is created.
  String? _pendingName;
  String? _pendingReferral;
  String _pendingAccountType = 'job';

  bool get isLoggedIn => firebaseUser != null;

  /// True when this account was registered as an IELTS-only account.
  bool get isIelts => userModel?.isIelts ?? false;

  /// True when the account has both products (Job Interview + IELTS).
  bool get isBoth => userModel?.isBoth ?? false;

  /// Access to the Job Interview product / the IELTS product.
  bool get hasJob => userModel?.hasJob ?? true;
  bool get hasIelts => userModel?.hasIelts ?? false;

  /// Email + password users must click the verification link Firebase emails them.
  /// Google users are already verified. Accounts that were verified earlier
  /// (users/{uid}.emailVerified == true) stay verified.
  bool get needsEmailVerification {
    final u = firebaseUser;
    if (u == null || userModel == null) return false;
    final usesPassword = u.providerData.any((p) => p.providerId == 'password');
    return usesPassword && !(u.emailVerified || userModel!.emailVerified);
  }

  /// Sends the Firebase verification link again. Returns an error text or null.
  /// It is never retried automatically (avoids the too-many-requests block).
  Future<String?> resendVerificationEmail() async {
    try {
      await _auth.sendEmailVerification();
      verificationError = null;
      notifyListeners();
      return null;
    } catch (e) {
      final msg = AuthService.friendlyError(e);
      verificationError = msg;
      notifyListeners();
      return msg;
    }
  }

  /// Checks with Firebase if the link was clicked. Returns an error text or null;
  /// when verified, [needsEmailVerification] becomes false and AuthGate moves on.
  Future<String?> checkEmailVerified() async {
    try {
      final ok = await _auth.reloadAndCheckVerified();
      if (!ok) return 'Your email is not verified yet. Open the link in your email first.';
      firebaseUser = _auth.currentUser;
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  String get uid => firebaseUser?.uid ?? '';

  FirestoreService get db => _db;

  // ---------------- Auth state ----------------
  Future<void> _onAuthChanged(User? user) async {
    firebaseUser = user;
    if (user == null) {
      userModel = null;
      profile = null;
      details = UserProfileDetails.empty;
      errorMessage = null;
      verificationError = null;
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    await _bootstrap(user);
  }

  Future<void> _bootstrap(User user) async {
    status = AuthStatus.loadingData;
    errorMessage = null;
    notifyListeners();
    // A saved login is trusted only if Firebase's server still accepts it.
    // If not (account removed/disabled, password changed), go back to Login.
    if (!await _auth.sessionStillValid()) {
      await _auth.signOut(); // authChanges(null) then shows the Login screen
      return;
    }
    try {
      final model = await _db.ensureUser(
        user: user,
        name: _pendingName,
        referralInput: _pendingReferral,
        accountType: _pendingAccountType,
        country: PlatformDispatcher.instance.locale.countryCode ?? '',
      );
      _pendingName = null;
      _pendingReferral = null;
      _pendingAccountType = 'job';
      userModel = model;
      profile = await _safeInterviewProfile(user.uid, model);
      try {
        details = await _db.getUserProfileDetails(user.uid);
      } catch (_) {
        details = UserProfileDetails.empty;
      }
      status = AuthStatus.ready;
      _syncNotifications();
    } catch (e) {
      errorMessage = AuthService.friendlyError(e);
      status = AuthStatus.error;
    }
    notifyListeners();
  }

  /// IELTS-only accounts are not allowed to read the job profile (Firestore rules),
  /// so it is only requested for accounts that have the Job product.
  Future<InterviewProfile?> _safeInterviewProfile(String uid, UserModel model) async {
    if (!model.hasJob) return null;
    try {
      return await _db.getInterviewProfile(uid);
    } catch (_) {
      return null;
    }
  }

  /// Used by the "Try again" button on the error screen.
  Future<void> retry() async {
    final user = firebaseUser;
    if (user != null) await _bootstrap(user);
  }

  /// Reloads the user document (credits, plan) from Firestore.
  Future<void> refreshUser() async {
    if (firebaseUser == null) return;
    try {
      userModel = await _db.getUser(firebaseUser!.uid) ?? userModel;
      notifyListeners();
    } catch (_) {
      // Keep the old value when offline.
    }
  }

  // ---------------- Login actions (each returns an error text or null) ----------------
  Future<String?> signInWithGoogle({String? referral, String accountType = 'job'}) async {
    _pendingReferral = referral;
    _pendingAccountType = accountType;
    try {
      await _auth.signInWithGoogle();
      return null;
    } on AuthCancelled {
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  Future<String?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    String? referral,
    String accountType = 'job',
  }) async {
    _pendingName = name;
    _pendingReferral = referral;
    _pendingAccountType = accountType;
    try {
      await _auth.signUpWithEmail(name: name, email: email, password: password);
      verificationError = _auth.verificationSendError;
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmail(email: email, password: password);
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  // Last time a reset email was requested, per address (stops repeated emails).
  final Map<String, DateTime> _lastReset = {};

  Future<String?> sendPasswordReset(String email) async {
    final key = email.trim().toLowerCase();
    final last = _lastReset[key];
    if (last != null && DateTime.now().difference(last) < const Duration(seconds: 60)) {
      return 'A reset link was just sent. Please wait a minute before asking again.';
    }
    try {
      await _auth.sendPasswordReset(email);
      _lastReset[key] = DateTime.now();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<String?> deleteAccount() async {
    try {
      await _auth.deleteAccount();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  // ---------------- Account type (onboarding) ----------------
  /// Saves the Job / IELTS choice. Used by the one-time onboarding screen and by
  /// the "Preparing for" switch on the Profile page. Returns an error text or null.
  Future<String?> chooseAccountType(String type) async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    final t = UserModel.normalizeType(type);
    // After the first choice the only allowed change is an upgrade to 'both'.
    // Firestore rules enforce the same, this is just a friendly early message.
    if (userModel?.accountTypeSet == true && t != 'both') {
      return 'Your preparation type is already set. You can upgrade to Both in Settings.';
    }
    try {
      await _db.updateUser(user.uid, {'accountType': t, 'accountTypeSet': true});
      userModel = userModel?.copyWith(accountType: t, accountTypeSet: true);
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  /// Job-only or IELTS-only account -> Both. The UI must ask for confirmation first.
  /// Firestore rules only allow this one transition after the first choice.
  Future<String?> upgradeToBoth() async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    if (userModel?.isBoth == true) return null;
    try {
      await _db.updateUser(user.uid, {'accountType': 'both', 'accountTypeSet': true});
      userModel = userModel?.copyWith(accountType: 'both', accountTypeSet: true);
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  // ---------------- Personal profile (photo + details) ----------------
  /// Saves name and optional details. Returns an error text or null.
  Future<String?> saveProfileDetails({
    required String name,
    required UserProfileDetails newDetails,
  }) async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    try {
      await _db.saveUserProfileDetails(user.uid, newDetails);
      details = newDetails;
      final cleanName = name.trim();
      if (cleanName.isNotEmpty && cleanName != userModel?.name) {
        await _db.updateUser(user.uid, {'name': cleanName});
        userModel = userModel?.copyWith(name: cleanName);
      }
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  /// Uploads a new profile picture and saves its URL. Returns an error text or null.
  Future<String?> uploadProfilePhoto(Uint8List bytes, String extension) async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    if (!ProfileService.isSupported(extension)) {
      return 'Please choose a JPG, PNG, WEBP or GIF picture.';
    }
    if (bytes.length > ProfileService.maxBytes) {
      return 'That picture is too large. Please choose one under 5 MB.';
    }
    try {
      final url = await _profileService.uploadAvatar(
        uid: user.uid,
        bytes: bytes,
        extension: extension,
      );
      await _db.updateUser(user.uid, {'photoUrl': url});
      userModel = userModel?.copyWith(photoUrl: url);
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  /// Removes the profile picture.
  Future<String?> removeProfilePhoto() async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    try {
      await _db.updateUser(user.uid, {'photoUrl': ''});
      userModel = userModel?.copyWith(photoUrl: '');
      notifyListeners();
      _profileService.deleteAllAvatars(user.uid);
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  /// Marks the one-time "Complete your profile" step as seen (saved or skipped).
  Future<void> completeProfileSetup() async {
    final user = firebaseUser;
    if (user == null) return;
    userModel = userModel?.copyWith(profileSetupDone: true);
    notifyListeners();
    try {
      await _db.updateUser(user.uid, {'profileSetupDone': true});
    } catch (_) {}
  }

  // ---------------- Interview profile ----------------
  /// Saves the interview setup, rebuilds the preparation plan and refreshes state.
  /// Notification scheduling is added in Phase 6.
  Future<String?> saveInterviewProfile(InterviewProfile p) async {
    final user = firebaseUser;
    if (user == null) return 'Please log in again.';
    try {
      await _db.saveInterviewProfile(user.uid, p);
      final plan = PrepPlan.generate(
        uid: user.uid,
        interviewDate: p.interviewDate,
        job: p.jobCategory,
        interviewType: p.interviewType,
      );
      await _db.savePrepPlan(plan);

      if ((userModel?.name ?? '').isEmpty) {
        await _db.updateUser(user.uid, {'name': p.name});
        userModel = userModel?.copyWith(name: p.name);
      }
      profile = p;
      _syncNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  /// Schedules local reminders and subscribes to push topics. Never throws.
  void _syncNotifications() {
    final p = profile;
    final u = firebaseUser;
    if (u == null) return;
    final enabled = userModel?.notificationsOn ?? true;
    () async {
      try {
        if (p != null) {
          await NotificationService.instance.scheduleForProfile(p, enabled: enabled);
        }
        await NotificationService.instance.initFcm(
          uid: u.uid,
          db: _db,
          jobCategory: p?.jobCategory,
          enabled: enabled,
        );
      } catch (_) {}
    }();
  }

  /// Turns reminders and push messages on or off (Settings).
  Future<void> setNotifications(bool on) async {
    final u = firebaseUser;
    if (u == null) return;
    userModel = userModel?.copyWith(notificationsOn: on);
    notifyListeners();
    try {
      await _db.updateUser(u.uid, {'notificationsOn': on});
    } catch (_) {}
    _syncNotifications();
  }

  /// Saves the chosen language on the user document.
  Future<void> saveLanguage(String code) async {
    final u = firebaseUser;
    if (u == null) return;
    try {
      await _db.updateUser(u.uid, {'language': code});
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
