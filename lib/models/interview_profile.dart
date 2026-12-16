import 'model_utils.dart';

/// interviews_profile/{uid} - everything in the app is personalised from this.
class InterviewProfile {
  final String name;
  final int age;
  final String education;
  final String jobCategory;
  final String company;
  final DateTime interviewDate; // date only (local midnight)
  final String interviewTime; // "HH:mm" (24h)
  final String interviewType; // HR | Technical | Both
  final String englishLevel; // Beginner | Intermediate | Advanced
  final DateTime? updatedAt;

  const InterviewProfile({
    required this.name,
    required this.age,
    required this.education,
    required this.jobCategory,
    required this.company,
    required this.interviewDate,
    required this.interviewTime,
    required this.interviewType,
    required this.englishLevel,
    this.updatedAt,
  });

  int get hour => int.tryParse(interviewTime.split(':').first) ?? 9;
  int get minute =>
      interviewTime.contains(':') ? int.tryParse(interviewTime.split(':')[1]) ?? 0 : 0;

  /// Exact date and time of the interview.
  DateTime get interviewDateTime => DateTime(
        interviewDate.year,
        interviewDate.month,
        interviewDate.day,
        hour,
        minute,
      );

  /// Whole days from today until the interview (0 = today, negative = passed).
  int get daysLeft =>
      dateOnlyUtc(interviewDate).difference(dateOnlyUtc(DateTime.now())).inDays;

  String get jobLabel => '$jobCategory - $company';

  Map<String, dynamic> toMap() => {
        'name': name,
        'age': age,
        'education': education,
        'jobCategory': jobCategory,
        'company': company,
        'interviewDate': toTs(interviewDate),
        'interviewTime': interviewTime,
        'interviewType': interviewType,
        'englishLevel': englishLevel,
        'updatedAt': toTs(updatedAt),
      };

  factory InterviewProfile.fromMap(Map<String, dynamic> m) => InterviewProfile(
        name: (m['name'] ?? '').toString(),
        age: toInt(m['age']),
        education: (m['education'] ?? '').toString(),
        jobCategory: (m['jobCategory'] ?? '').toString(),
        company: (m['company'] ?? '').toString(),
        interviewDate: toDate(m['interviewDate']) ?? DateTime.now(),
        interviewTime: (m['interviewTime'] ?? '09:00').toString(),
        interviewType: (m['interviewType'] ?? 'Both').toString(),
        englishLevel: (m['englishLevel'] ?? 'Intermediate').toString(),
        updatedAt: toDate(m['updatedAt']),
      );

  InterviewProfile copyWith({
    String? name,
    int? age,
    String? education,
    String? jobCategory,
    String? company,
    DateTime? interviewDate,
    String? interviewTime,
    String? interviewType,
    String? englishLevel,
    DateTime? updatedAt,
  }) =>
      InterviewProfile(
        name: name ?? this.name,
        age: age ?? this.age,
        education: education ?? this.education,
        jobCategory: jobCategory ?? this.jobCategory,
        company: company ?? this.company,
        interviewDate: interviewDate ?? this.interviewDate,
        interviewTime: interviewTime ?? this.interviewTime,
        interviewType: interviewType ?? this.interviewType,
        englishLevel: englishLevel ?? this.englishLevel,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
