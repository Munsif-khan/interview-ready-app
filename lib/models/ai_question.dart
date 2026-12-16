import 'model_utils.dart';

/// One interview question returned by the aiProxy Cloud Function.
class AiQuestion {
  final String question;
  final String tip;
  final String idealAnswerHint;

  const AiQuestion({
    required this.question,
    this.tip = '',
    this.idealAnswerHint = '',
  });

  Map<String, dynamic> toMap() => {
        'question': question,
        'tip': tip,
        'idealAnswerHint': idealAnswerHint,
      };

  factory AiQuestion.fromMap(Map<String, dynamic> m) => AiQuestion(
        question: (m['question'] ?? '').toString(),
        tip: (m['tip'] ?? '').toString(),
        idealAnswerHint: (m['idealAnswerHint'] ?? '').toString(),
      );

  AiQuestion copyWith({String? question, String? tip, String? idealAnswerHint}) =>
      AiQuestion(
        question: question ?? this.question,
        tip: tip ?? this.tip,
        idealAnswerHint: idealAnswerHint ?? this.idealAnswerHint,
      );
}

/// Result of "generate questions". [charged] tells how the interview was paid:
/// free | credit | premium.
class QuestionSet {
  final List<AiQuestion> questions;
  final String charged;
  final bool fromCache;

  const QuestionSet({
    required this.questions,
    this.charged = 'free',
    this.fromCache = false,
  });

  Map<String, dynamic> toMap() => {
        'questions': questions.map((q) => q.toMap()).toList(),
        'charged': charged,
      };

  factory QuestionSet.fromMap(Map<String, dynamic> m, {bool fromCache = false}) {
    final list = <AiQuestion>[];
    if (m['questions'] is List) {
      for (final q in (m['questions'] as List)) {
        if (q is Map) list.add(AiQuestion.fromMap(Map<String, dynamic>.from(q)));
      }
    }
    return QuestionSet(
      questions: list,
      charged: (m['charged'] ?? 'free').toString(),
      fromCache: fromCache,
    );
  }

  QuestionSet copyWith({List<AiQuestion>? questions, String? charged, bool? fromCache}) =>
      QuestionSet(
        questions: questions ?? this.questions,
        charged: charged ?? this.charged,
        fromCache: fromCache ?? this.fromCache,
      );
}

/// Before / after grammar fix shown on the Result screen.
class GrammarFix {
  final String before;
  final String after;
  const GrammarFix({required this.before, required this.after});

  Map<String, dynamic> toMap() => {'before': before, 'after': after};

  factory GrammarFix.fromMap(Map<String, dynamic> m) => GrammarFix(
        before: (m['before'] ?? '').toString(),
        after: (m['after'] ?? '').toString(),
      );

  GrammarFix copyWith({String? before, String? after}) =>
      GrammarFix(before: before ?? this.before, after: after ?? this.after);

  @override
  String toString() => 'Before: $before  ->  After: $after';
}

/// Final AI report of one interview (scores are 0 to 10).
class InterviewReport {
  final double confidence;
  final double fluency;
  final double knowledge;
  final double overall;
  final String confidenceAdvice;
  final String fluencyAdvice;
  final String knowledgeAdvice;
  final List<String> mistakes;
  final List<GrammarFix> grammarFixes;
  final String betterQuestion;
  final String betterAnswer;
  final String encouragement;

  const InterviewReport({
    this.confidence = 0,
    this.fluency = 0,
    this.knowledge = 0,
    this.overall = 0,
    this.confidenceAdvice = '',
    this.fluencyAdvice = '',
    this.knowledgeAdvice = '',
    this.mistakes = const [],
    this.grammarFixes = const [],
    this.betterQuestion = '',
    this.betterAnswer = '',
    this.encouragement = '',
  });

  Map<String, double> get scores => {
        'confidence': confidence,
        'fluency': fluency,
        'knowledge': knowledge,
        'overall': overall,
      };

  Map<String, dynamic> toMap() => {
        'confidence': confidence,
        'fluency': fluency,
        'knowledge': knowledge,
        'overall': overall,
        'confidenceAdvice': confidenceAdvice,
        'fluencyAdvice': fluencyAdvice,
        'knowledgeAdvice': knowledgeAdvice,
        'mistakes': mistakes,
        'grammarFixes': grammarFixes.map((e) => e.toMap()).toList(),
        'betterQuestion': betterQuestion,
        'betterAnswer': betterAnswer,
        'encouragement': encouragement,
      };

  factory InterviewReport.fromMap(Map<String, dynamic> m) {
    final scores = m['scores'] is Map ? Map<String, dynamic>.from(m['scores']) : m;
    double s(String k) => toDouble(scores[k]).clamp(0, 10).toDouble();
    final fixes = <GrammarFix>[];
    if (m['grammarFixes'] is List) {
      for (final f in (m['grammarFixes'] as List)) {
        if (f is Map) fixes.add(GrammarFix.fromMap(Map<String, dynamic>.from(f)));
      }
    }
    final better = m['betterAnswer'];
    String betterQ = (m['betterQuestion'] ?? '').toString();
    String betterA = '';
    if (better is Map) {
      betterQ = (better['question'] ?? betterQ).toString();
      betterA = (better['answer'] ?? '').toString();
    } else if (better != null) {
      betterA = better.toString();
    }
    // Server format: advice: {confidence, fluency, knowledge}
    final advice = m['advice'] is Map ? Map<String, dynamic>.from(m['advice']) : <String, dynamic>{};
    return InterviewReport(
      confidence: s('confidence'),
      fluency: s('fluency'),
      knowledge: s('knowledge'),
      overall: s('overall'),
      confidenceAdvice: (advice['confidence'] ?? m['confidenceAdvice'] ?? '').toString(),
      fluencyAdvice: (advice['fluency'] ?? m['fluencyAdvice'] ?? '').toString(),
      knowledgeAdvice: (advice['knowledge'] ?? m['knowledgeAdvice'] ?? '').toString(),
      mistakes: strList(m['mistakes']),
      grammarFixes: fixes,
      betterQuestion: betterQ,
      betterAnswer: betterA,
      encouragement: (m['encouragement'] ?? '').toString(),
    );
  }

  InterviewReport copyWith({
    double? confidence,
    double? fluency,
    double? knowledge,
    double? overall,
    String? confidenceAdvice,
    String? fluencyAdvice,
    String? knowledgeAdvice,
    List<String>? mistakes,
    List<GrammarFix>? grammarFixes,
    String? betterQuestion,
    String? betterAnswer,
    String? encouragement,
  }) =>
      InterviewReport(
        confidence: confidence ?? this.confidence,
        fluency: fluency ?? this.fluency,
        knowledge: knowledge ?? this.knowledge,
        overall: overall ?? this.overall,
        confidenceAdvice: confidenceAdvice ?? this.confidenceAdvice,
        fluencyAdvice: fluencyAdvice ?? this.fluencyAdvice,
        knowledgeAdvice: knowledgeAdvice ?? this.knowledgeAdvice,
        mistakes: mistakes ?? this.mistakes,
        grammarFixes: grammarFixes ?? this.grammarFixes,
        betterQuestion: betterQuestion ?? this.betterQuestion,
        betterAnswer: betterAnswer ?? this.betterAnswer,
        encouragement: encouragement ?? this.encouragement,
      );
}
