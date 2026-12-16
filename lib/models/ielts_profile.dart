import 'model_utils.dart';

/// ielts_profiles/{uid} - test type, target band, level and exam date.
/// Every key here is allowed by firestore.rules (ielts_profiles).
class IeltsProfile {
  final String testType; // academic | general
  final double targetBand; // 0 = not chosen yet
  final String currentLevel; // Beginner | Intermediate | Advanced | ''
  final DateTime? examDate;

  const IeltsProfile({
    this.testType = 'academic',
    this.targetBand = 0,
    this.currentLevel = '',
    this.examDate,
  });

  static const IeltsProfile empty = IeltsProfile();

  bool get isAcademic => testType != 'general';

  /// Whole days until the exam (null when no date, negative when it has passed).
  int? get daysLeft {
    final d = examDate;
    if (d == null) return null;
    return dateOnlyUtc(d).difference(dateOnlyUtc(DateTime.now())).inDays;
  }

  Map<String, dynamic> toMap() => {
        'testType': testType,
        'targetBand': targetBand,
        'currentLevel': currentLevel,
        'examDate': examDate == null
            ? ''
            : '${examDate!.year.toString().padLeft(4, '0')}-'
                '${examDate!.month.toString().padLeft(2, '0')}-'
                '${examDate!.day.toString().padLeft(2, '0')}',
      };

  factory IeltsProfile.fromMap(Map<String, dynamic> m) => IeltsProfile(
        testType: (m['testType'] ?? 'academic').toString() == 'general' ? 'general' : 'academic',
        targetBand: toDouble(m['targetBand']),
        currentLevel: (m['currentLevel'] ?? '').toString(),
        examDate: toDate(m['examDate']),
      );

  IeltsProfile copyWith({
    String? testType,
    double? targetBand,
    String? currentLevel,
    DateTime? examDate,
    bool clearDate = false,
  }) =>
      IeltsProfile(
        testType: testType ?? this.testType,
        targetBand: targetBand ?? this.targetBand,
        currentLevel: currentLevel ?? this.currentLevel,
        examDate: clearDate ? null : (examDate ?? this.examDate),
      );
}
