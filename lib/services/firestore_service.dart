import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/bookmark_question.dart';
import '../models/cv_data.dart';
import '../models/cv_review.dart';
import '../models/ielts_session.dart';
import '../models/interview_profile.dart';
import '../models/interview_session.dart';
import '../models/job_application.dart';
import '../models/job_post.dart';
import '../models/prep_plan.dart';
import '../models/referral_record.dart';
import '../models/user_model.dart';
import '../models/user_profile_details.dart';
import '../utils/text_utils.dart';

/// Firestore access for users, interview profile and the prep plan.
/// (Sessions, bookmarks, jobs, etc. are added in later phases.)
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _db.collection('users').doc(uid);

  // ---------------- Users ----------------
  Future<UserModel?> getUser(String uid) async {
    final snap = await _userRef(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return UserModel.fromMap(data, uid);
  }

  Stream<UserModel?> userStream(String uid) {
    return _userRef(uid).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return UserModel.fromMap(data, uid);
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> fields) =>
      _userRef(uid).update(fields);

  Future<bool> referralCodeExists(String code) async {
    final snap =
        await _db.collection('referral_codes').doc(code.trim().toUpperCase()).get();
    return snap.exists;
  }

  /// Creates users/{uid} the first time someone logs in.
  /// Gives 1 starter credit and a unique 6-character referral code.
  /// If the user typed a valid referral code it is saved in `referredBy`.
  /// The reward itself is granted later by the referralReward Cloud Function.
  Future<UserModel> ensureUser({
    required User user,
    String? name,
    String? referralInput,
    required String country,
    String language = 'en',
    String accountType = 'job',
  }) async {
    final existing = await getUser(user.uid);
    if (existing != null) return existing;

    String? referredBy;
    final input = referralInput?.trim().toUpperCase();
    if (input != null && input.length == 6) {
      try {
        if (await referralCodeExists(input)) referredBy = input;
      } catch (_) {
        // Referral is optional - never block sign up because of it.
      }
    }

    final random = Random.secure();
    for (int attempt = 0; attempt < 8; attempt++) {
      final code = List.generate(
        6,
        (_) => _codeChars[random.nextInt(_codeChars.length)],
      ).join();
      final codeRef = _db.collection('referral_codes').doc(code);

      final model = UserModel(
        uid: user.uid,
        name: (name != null && name.trim().isNotEmpty)
            ? name.trim()
            : (user.displayName ?? ''),
        email: user.email ?? '',
        plan: 'free',
        credits: 1, // starter credit
        referralCode: code,
        referredBy: referredBy,
        country: country,
        language: language,
        notificationsOn: true,
        accountType: UserModel.normalizeType(accountType),
        // New accounts pick Job Interview / IELTS on a one-time screen after sign-up.
        accountTypeSet: false,
        // New accounts see a one-time, skippable "Complete your profile" step.
        profileSetupDone: false,
      );

      try {
        await _db.runTransaction((tx) async {
          final taken = await tx.get(codeRef);
          if (taken.exists) throw StateError('code-taken');
          tx.set(codeRef, {
            'uid': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          tx.set(_userRef(user.uid), {
            ...model.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });
        });
        return model.copyWith(createdAt: DateTime.now());
      } on StateError {
        continue; // code already used by someone else - try another one
      }
    }
    throw Exception('Could not create your profile. Please try again.');
  }

  // ---------------- Personal details (user_profiles/{uid}) ----------------
  Future<UserProfileDetails> getUserProfileDetails(String uid) async {
    final snap = await _db.collection('user_profiles').doc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return UserProfileDetails.empty;
    return UserProfileDetails.fromMap(data);
  }

  /// merge: true keeps any field this version of the app does not know about.
  Future<void> saveUserProfileDetails(String uid, UserProfileDetails d) {
    return _db.collection('user_profiles').doc(uid).set({
      ...d.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------- Interview profile ----------------
  Future<InterviewProfile?> getInterviewProfile(String uid) async {
    final snap = await _db.collection('interviews_profile').doc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return InterviewProfile.fromMap(data);
  }

  Future<void> saveInterviewProfile(String uid, InterviewProfile profile) {
    return _db.collection('interviews_profile').doc(uid).set({
      ...profile.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------- Prep plan ----------------
  Future<PrepPlan?> getPrepPlan(String uid) async {
    final snap = await _db.collection('prep_plans').doc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return PrepPlan.fromMap(data, uid);
  }

  Future<void> savePrepPlan(PrepPlan plan) =>
      _db.collection('prep_plans').doc(plan.uid).set(plan.toMap());

  // ---------------- Interview sessions ----------------
  /// Saves a finished interview and returns the new document id.
  Future<String> saveInterviewSession(InterviewSession s) async {
    final ref = _db.collection('interview_sessions').doc();
    // Offline writes stay queued by Firestore; do not make the user wait for them.
    await ref
        .set({...s.toMap(), 'timestamp': FieldValue.serverTimestamp()})
        .timeout(const Duration(seconds: 6), onTimeout: () {});
    return ref.id;
  }

  Future<List<InterviewSession>> getInterviewSessions(String uid, {int limit = 60}) async {
    final snap = await _db
        .collection('interview_sessions')
        .where('uid', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => InterviewSession.fromMap(d.data(), d.id)).toList();
  }

  /// How many interviews the user started today (server writes usage/{uid_date}).
  Future<int> getTodayInterviewCount(String uid) async {
    final snap = await _db.collection('usage').doc('${uid}_${dayKey()}').get();
    final v = snap.data()?['interviews'];
    return v is num ? v.toInt() : 0;
  }

  // ---------------- IELTS sessions ----------------
  Future<String> saveIeltsSession(IeltsSession s) async {
    final ref = _db.collection('ielts_sessions').doc();
    await ref
        .set({...s.toMap(), 'timestamp': FieldValue.serverTimestamp()})
        .timeout(const Duration(seconds: 6), onTimeout: () {});
    return ref.id;
  }

  Future<List<IeltsSession>> getIeltsSessions(String uid, {int limit = 60}) async {
    final snap = await _db
        .collection('ielts_sessions')
        .where('uid', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => IeltsSession.fromMap(d.data(), d.id)).toList();
  }

  /// How many practices the user already did for one IELTS mode (free limit check).
  Future<int> countIeltsPractices(String uid, String mode) async {
    final snap = await _db
        .collection('ielts_sessions')
        .where('uid', isEqualTo: uid)
        .where('mode', isEqualTo: mode)
        .limit(5)
        .get();
    return snap.docs.length;
  }

  // ---------------- Bookmarks ----------------
  CollectionReference<Map<String, dynamic>> _bookmarks(String uid) =>
      _db.collection('bookmarks').doc(uid).collection('questions');

  Future<List<BookmarkQuestion>> getBookmarks(String uid) async {
    final snap = await _bookmarks(uid).orderBy('savedAt', descending: true).get();
    return snap.docs.map((d) => BookmarkQuestion.fromMap(d.data(), d.id)).toList();
  }

  Future<void> addBookmark(String uid, BookmarkQuestion b) => _bookmarks(uid)
      .doc(b.id)
      .set({...b.toMap(), 'savedAt': FieldValue.serverTimestamp()});

  Future<void> removeBookmark(String uid, String qid) => _bookmarks(uid).doc(qid).delete();

  // ---------------- CV ----------------
  Future<CvData?> getCv(String uid) async {
    final snap = await _db.collection('cv_data').doc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return CvData.fromMap(data, uid);
  }

  Future<void> saveCv(CvData cv) =>
      _db.collection('cv_data').doc(cv.uid).set(cv.toMap());

  // ---------------- Jobs ----------------
  Future<List<JobPost>> getJobs({int limit = 100}) async {
    final snap = await _db
        .collection('jobs')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    final now = DateTime.now();
    return snap.docs
        .map((d) => JobPost.fromMap(d.data(), d.id))
        .where((j) => j.expiresAt == null || j.expiresAt!.isAfter(now))
        .toList();
  }

  Future<void> addJobApplication(JobApplication a) => _db
      .collection('job_applications')
      .add({...a.toMap(), 'timestamp': FieldValue.serverTimestamp()});

  /// Saved (bookmarked) jobs are kept as a list inside users/{uid}.
  Future<List<String>> getSavedJobIds(String uid) async {
    final snap = await _userRef(uid).get();
    final v = snap.data()?['savedJobs'];
    return v is List ? v.map((e) => e.toString()).toList() : <String>[];
  }

  Future<void> setSavedJobs(String uid, List<String> ids) =>
      _userRef(uid).update({'savedJobs': ids});

  // ---------------- Expert CV review ----------------
  Stream<List<CvReview>> reviewsStream(String uid) {
    return _db
        .collection('cv_reviews')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => CvReview.fromMap(d.data(), d.id)).toList());
  }

  /// The user may only change the star rating of a finished review.
  Future<void> rateReview(String reviewId, int rating) =>
      _db.collection('cv_reviews').doc(reviewId).update({'rating': rating});

  // ---------------- Ad rewards (written by Cloud Function) ----------------
  Future<int> getTodayAdCount(String uid) async {
    final snap = await _db.collection('ad_rewards').doc('${uid}_${dayKey()}').get();
    final v = snap.data()?['count'];
    return v is num ? v.toInt() : 0;
  }

  // ---------------- Referrals ----------------
  Future<List<ReferralRecord>> getMyReferrals(String uid) async {
    final snap = await _db
        .collection('referrals')
        .where('referrerUid', isEqualTo: uid)
        .limit(100)
        .get();
    return snap.docs.map((d) => ReferralRecord.fromMap(d.data(), d.id)).toList();
  }
}
