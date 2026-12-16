import 'model_utils.dart';

/// referrals/{id} - written only by Cloud Functions.
class ReferralRecord {
  final String id;
  final String referrerUid;
  final String newUid;
  final String deviceHash;
  final bool rewarded;
  final DateTime? timestamp;

  const ReferralRecord({
    this.id = '',
    required this.referrerUid,
    required this.newUid,
    this.deviceHash = '',
    this.rewarded = false,
    this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'referrerUid': referrerUid,
        'newUid': newUid,
        'deviceHash': deviceHash,
        'rewarded': rewarded,
        'timestamp': toTs(timestamp),
      };

  factory ReferralRecord.fromMap(Map<String, dynamic> m, String id) =>
      ReferralRecord(
        id: id,
        referrerUid: (m['referrerUid'] ?? '').toString(),
        newUid: (m['newUid'] ?? '').toString(),
        deviceHash: (m['deviceHash'] ?? '').toString(),
        rewarded: m['rewarded'] == true,
        timestamp: toDate(m['timestamp']),
      );

  ReferralRecord copyWith({String? deviceHash, bool? rewarded, DateTime? timestamp}) =>
      ReferralRecord(
        id: id,
        referrerUid: referrerUid,
        newUid: newUid,
        deviceHash: deviceHash ?? this.deviceHash,
        rewarded: rewarded ?? this.rewarded,
        timestamp: timestamp ?? this.timestamp,
      );
}
