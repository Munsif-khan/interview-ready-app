import 'model_utils.dart';

/// interview_sessions/{sessionId}
class InterviewSession {
  final String id;
  final String uid;
  final String job;
  final String company;
  final String mode; // text | voice | real
  final List<String> questions;
  final List<String> answers;
  final Map<String, double> scores; // confidence, fluency, knowledge, overall
  final List<String> mistakes;
  final List<String> betterAnswers;
  final int fillerCount;
  final int durationSec;
  final DateTime? timestamp;

  const InterviewSession({
    this.id = '',
    required this.uid,
    required this.job,
    required this.company,
    required this.mode,
    this.questions = const [],
    this.answers = const [],
    this.scores = const {},
    this.mistakes = const [],
    this.betterAnswers = const [],
    this.fillerCount = 0,
    this.durationSec = 0,
    this.timestamp,
  });

  double get overall => scores['overall'] ?? 0;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'job': job,
        'company': company,
        'mode': mode,
        'questions': questions,
        'answers': answers,
        'scores': scores,
        'mistakes': mistakes,
        'betterAnswers': betterAnswers,
        'fillerCount': fillerCount,
        'durationSec': durationSec,
        'timestamp': toTs(timestamp),
      };

  factory InterviewSession.fromMap(Map<String, dynamic> m, String id) =>
      InterviewSession(
        id: id,
        uid: (m['uid'] ?? '').toString(),
        job: (m['job'] ?? '').toString(),
        company: (m['company'] ?? '').toString(),
        mode: (m['mode'] ?? 'text').toString(),
        questions: strList(m['questions']),
        answers: strList(m['answers']),
        scores: doubleMap(m['scores']),
        mistakes: strList(m['mistakes']),
        betterAnswers: strList(m['betterAnswers']),
        fillerCount: toInt(m['fillerCount']),
        durationSec: toInt(m['durationSec']),
        timestamp: toDate(m['timestamp']),
      );

  InterviewSession copyWith({
    String? id,
    String? job,
    String? company,
    String? mode,
    List<String>? questions,
    List<String>? answers,
    Map<String, double>? scores,
    List<String>? mistakes,
    List<String>? betterAnswers,
    int? fillerCount,
    int? durationSec,
    DateTime? timestamp,
  }) =>
      InterviewSession(
        id: id ?? this.id,
        uid: uid,
        job: job ?? this.job,
        company: company ?? this.company,
        mode: mode ?? this.mode,
        questions: questions ?? this.questions,
        answers: answers ?? this.answers,
        scores: scores ?? this.scores,
        mistakes: mistakes ?? this.mistakes,
        betterAnswers: betterAnswers ?? this.betterAnswers,
        fillerCount: fillerCount ?? this.fillerCount,
        durationSec: durationSec ?? this.durationSec,
        timestamp: timestamp ?? this.timestamp,
      );
}
