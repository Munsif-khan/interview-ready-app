import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Uploads and removes profile pictures in Firebase Storage.
/// Path: avatars/{uid}/profile_<timestamp>.<ext>  (see storage.rules: images only, < 5 MB).
class ProfileService {
  static const int maxBytes = 5 * 1024 * 1024 - 1024; // a little under the 5 MB rule

  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const Map<String, String> _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'heic': 'image/heic',
  };

  static bool isSupported(String ext) => _types.containsKey(ext.toLowerCase());

  /// Uploads [bytes] and returns the public download URL.
  Future<String> uploadAvatar({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase();
    final contentType = _types[ext] ?? 'image/jpeg';
    final ref = _storage
        .ref()
        .child('avatars')
        .child(uid)
        .child('profile_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  /// Deletes every picture in avatars/{uid}. Never throws (a missing file is fine).
  Future<void> deleteAllAvatars(String uid) async {
    try {
      final list = await _storage.ref().child('avatars').child(uid).listAll();
      for (final item in list.items) {
        try {
          await item.delete();
        } catch (_) {}
      }
    } catch (_) {
      // Listing is not allowed by the rules for some accounts - old pictures just stay.
    }
  }
}
