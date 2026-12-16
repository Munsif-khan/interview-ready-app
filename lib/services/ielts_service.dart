import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ielts_profile.dart';

/// Reads and saves the IELTS goal (test type, target band, level, exam date).
/// Firestore path: ielts_profiles/{uid}. The keys written here are the ones the
/// Firestore rules already allow.
class IeltsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<IeltsProfile?> getProfile(String uid) async {
    final snap = await _db.collection('ielts_profiles').doc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return IeltsProfile.fromMap(data);
  }

  Future<void> saveProfile(String uid, IeltsProfile p) {
    return _db.collection('ielts_profiles').doc(uid).set({
      ...p.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
