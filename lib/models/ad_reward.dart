import 'model_utils.dart';

/// ad_rewards/{uid_date}  e.g. "abc123_2026-12-11"
class AdReward {
  final String id;
  final int count;
  final String date; // yyyy-MM-dd

  const AdReward({this.id = '', this.count = 0, required this.date});

  Map<String, dynamic> toMap() => {'count': count, 'date': date};

  factory AdReward.fromMap(Map<String, dynamic> m, String id) => AdReward(
        id: id,
        count: toInt(m['count']),
        date: (m['date'] ?? '').toString(),
      );

  AdReward copyWith({int? count, String? date}) =>
      AdReward(id: id, count: count ?? this.count, date: date ?? this.date);
}
