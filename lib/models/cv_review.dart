import 'model_utils.dart';

/// cv_reviews/{id}
class CvReview {
  final String id;
  final String uid;
  final String cvUrl;
  final String planType; // standard | express
  final String status; // paid | in_review | done
  final String expertNotes;
  final int score; // 0-100
  final int rating; // 1-5 given by the user, 0 = not rated
  final double price;
  final DateTime? createdAt;
  final DateTime? completedAt;

  const CvReview({
    this.id = '',
    required this.uid,
    required this.cvUrl,
    this.planType = 'standard',
    this.status = 'paid',
    this.expertNotes = '',
    this.score = 0,
    this.rating = 0,
    this.price = 0,
    this.createdAt,
    this.completedAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'cvUrl': cvUrl,
        'planType': planType,
        'status': status,
        'expertNotes': expertNotes,
        'score': score,
        'rating': rating,
        'price': price,
        'createdAt': toTs(createdAt),
        'completedAt': toTs(completedAt),
      };

  factory CvReview.fromMap(Map<String, dynamic> m, String id) => CvReview(
        id: id,
        uid: (m['uid'] ?? '').toString(),
        cvUrl: (m['cvUrl'] ?? '').toString(),
        planType: (m['planType'] ?? 'standard').toString(),
        status: (m['status'] ?? 'paid').toString(),
        expertNotes: (m['expertNotes'] ?? '').toString(),
        score: toInt(m['score']),
        rating: toInt(m['rating']),
        price: toDouble(m['price']),
        createdAt: toDate(m['createdAt']),
        completedAt: toDate(m['completedAt']),
      );

  CvReview copyWith({
    String? cvUrl,
    String? planType,
    String? status,
    String? expertNotes,
    int? score,
    int? rating,
    double? price,
    DateTime? createdAt,
    DateTime? completedAt,
  }) =>
      CvReview(
        id: id,
        uid: uid,
        cvUrl: cvUrl ?? this.cvUrl,
        planType: planType ?? this.planType,
        status: status ?? this.status,
        expertNotes: expertNotes ?? this.expertNotes,
        score: score ?? this.score,
        rating: rating ?? this.rating,
        price: price ?? this.price,
        createdAt: createdAt ?? this.createdAt,
        completedAt: completedAt ?? this.completedAt,
      );
}
