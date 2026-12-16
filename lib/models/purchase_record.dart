import 'model_utils.dart';

/// purchases/{id} - written only by Cloud Functions.
class PurchaseRecord {
  final String id;
  final String uid;
  final String productId;
  final String type; // subscription | credits | cv_review
  final String receipt;
  final bool verified;
  final DateTime? timestamp;

  const PurchaseRecord({
    this.id = '',
    required this.uid,
    required this.productId,
    required this.type,
    this.receipt = '',
    this.verified = false,
    this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'productId': productId,
        'type': type,
        'receipt': receipt,
        'verified': verified,
        'timestamp': toTs(timestamp),
      };

  factory PurchaseRecord.fromMap(Map<String, dynamic> m, String id) =>
      PurchaseRecord(
        id: id,
        uid: (m['uid'] ?? '').toString(),
        productId: (m['productId'] ?? '').toString(),
        type: (m['type'] ?? '').toString(),
        receipt: (m['receipt'] ?? '').toString(),
        verified: m['verified'] == true,
        timestamp: toDate(m['timestamp']),
      );

  PurchaseRecord copyWith({String? receipt, bool? verified, DateTime? timestamp}) =>
      PurchaseRecord(
        id: id,
        uid: uid,
        productId: productId,
        type: type,
        receipt: receipt ?? this.receipt,
        verified: verified ?? this.verified,
        timestamp: timestamp ?? this.timestamp,
      );
}
