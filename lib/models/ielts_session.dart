import 'model_utils.dart';

/// ielts_sessions/{id}
class IeltsSession {
  final String id;
  final String uid;
  final String testType; // academic | general
  final String mode; // listening | reading | writing | speaking | full_mock
  final Map<String, double> moduleScores; // listening, reading, writing, speaking
  final double overallBand;
  final int durationSec;
  final String feedback;
  final DateTime? timestamp;

  const IeltsSession({
    this.id = '',
    required this.uid,
    this.testType = 'academic',
    required this.mode,
    this.moduleScores = const {},
    this.overallBand = 0,
    this.durationSec = 0,
    this.feedback = '',
    this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'testType': testType,
        'mode': mode,
        'moduleScores': moduleScores,
        'overallBand': overallBand,
        'durationSec': durationSec,
        'feedback': feedback,
        'timestamp': toTs(timestamp),
      };

  factory IeltsSession.fromMap(Map<String, dynamic> m, String id) => IeltsSession(
        id: id,
        uid: (m['uid'] ?? '').toString(),
        testType: (m['testType'] ?? 'academic').toString(),
        mode: (m['mode'] ?? 'listening').toString(),
        moduleScores: doubleMap(m['moduleScores']),
        overallBand: toDouble(m['overallBand']),
        durationSec: toInt(m['durationSec']),
        feedback: (m['feedback'] ?? '').toString(),
        timestamp: toDate(m['timestamp']),
      );

  IeltsSession copyWith({
    String? id,
    String? testType,
    String? mode,
    Map<String, double>? moduleScores,
    double? overallBand,
    int? durationSec,
    String? feedback,
    DateTime? timestamp,
  }) =>
      IeltsSession(
        id: id ?? this.id,
        uid: uid,
        testType: testType ?? this.testType,
        mode: mode ?? this.mode,
        moduleScores: moduleScores ?? this.moduleScores,
        overallBand: overallBand ?? this.overallBand,
        durationSec: durationSec ?? this.durationSec,
        feedback: feedback ?? this.feedback,
        timestamp: timestamp ?? this.timestamp,
      );
}
