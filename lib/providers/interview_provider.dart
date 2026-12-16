import 'package:flutter/foundation.dart';

import '../models/ai_question.dart';
import '../models/interview_profile.dart';
import '../models/interview_session.dart';
import '../models/user_model.dart';
import '../services/ai_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';
import '../utils/text_utils.dart';

enum InterviewPhase { idle, loading, active, evaluating, done, error }

/// Result of the "can I start?" check on the Choose Mode screen.
enum StartCheck { free, credit, premium, blocked }

/// Holds one running interview: questions, answers, timer and the final report.
class InterviewProvider extends ChangeNotifier {
  InterviewProvider(this._ai, this._db);

  final AiService _ai;
  final FirestoreService _db;

  InterviewPhase phase = InterviewPhase.idle;
  String mode = 'text'; // text | voice | real
  String uid = '';
  InterviewProfile? profile;

  List<AiQuestion> questions = [];
  List<String> answers = [];
  int index = 0;
  int fillerCount = 0;
  String charged = 'free';
  bool offlineSet = false;

  String? error;
  String? errorCode;

  DateTime? _startedAt;
  InterviewReport? report;
  InterviewSession? session;

  AiService get ai => _ai;

  AiQuestion? get current => index < questions.length ? questions[index] : null;
  int get total => questions.length;
  bool get isLast => index >= questions.length - 1;
  bool get hasQuestions => questions.isNotEmpty;
  int get answeredCount => answers.where((a) => a.trim().isNotEmpty).length;

  int get elapsedSec =>
      _startedAt == null ? 0 : DateTime.now().difference(_startedAt!).inSeconds;

  // ---------------- Limits ----------------
  /// Premium = unlimited. Free = [AppConstants.freeInterviewsPerDay] per day,
  /// then credits. The server repeats this check and does the real deduction.
  Future<StartCheck> checkCanStart(UserModel user) async {
    if (user.isPremium) return StartCheck.premium;
    int used = 0;
    try {
      used = await _db.getTodayInterviewCount(user.uid);
    } catch (_) {
      return StartCheck.free; // offline: the server decides later
    }
    if (used < AppConstants.freeInterviewsPerDay) return StartCheck.free;
    if (user.credits > 0) return StartCheck.credit;
    return StartCheck.blocked;
  }

  // ---------------- Start ----------------
  /// Generates the questions (this is also the moment a free interview or
  /// 1 credit is used - done on the server).
  Future<bool> start({
    required String uid,
    required InterviewProfile profile,
    required String mode,
  }) async {
    this.uid = uid;
    this.profile = profile;
    this.mode = mode;
    _resetData();
    phase = InterviewPhase.loading;
    notifyListeners();

    QuestionSet? set;
    try {
      set = await _ai.generateQuestions(
        job: profile.jobCategory,
        company: profile.company,
        type: profile.interviewType,
        level: profile.englishLevel,
        mode: mode,
        count: AppConstants.questionsPerInterview,
      );
    } on AiException catch (e) {
      if (e.isOffline) {
        // Use the last questions saved on this phone for the same interview.
        set = await _ai.cachedSet(
          job: profile.jobCategory,
          company: profile.company,
          type: profile.interviewType,
          level: profile.englishLevel,
          mode: mode,
        );
        if (set != null) offlineSet = true;
      }
      if (set == null) {
        error = e.message;
        errorCode = e.code;
        phase = InterviewPhase.error;
        notifyListeners();
        return false;
      }
    }

    questions = set.questions.take(AppConstants.questionsPerInterview).toList();
    answers = List<String>.filled(questions.length, '');
    charged = set.charged;
    index = 0;
    _startedAt = DateTime.now();
    phase = InterviewPhase.active;
    notifyListeners();
    return true;
  }

  void _resetData() {
    questions = [];
    answers = [];
    index = 0;
    fillerCount = 0;
    charged = 'free';
    offlineSet = false;
    error = null;
    errorCode = null;
    report = null;
    session = null;
    _startedAt = null;
  }

  void reset() {
    _resetData();
    phase = InterviewPhase.idle;
    notifyListeners();
  }

  // ---------------- During the interview ----------------
  /// Saves the answer of the current question. Fillers are counted for spoken modes.
  void saveAnswer(String text) {
    if (index >= answers.length) return;
    final clean = text.trim();
    answers[index] = clean;
    if (mode != 'text') {
      fillerCount = 0;
      for (final a in answers) {
        fillerCount += countFillers(a);
      }
    }
    notifyListeners();
  }

  /// Moves to the next question. Returns false when it was the last one.
  bool next() {
    if (isLast) return false;
    index++;
    notifyListeners();
    return true;
  }

  bool previous() {
    if (index == 0) return false;
    index--;
    notifyListeners();
    return true;
  }

  /// Short AI comment for the Real Conversation mode. Never throws:
  /// on network trouble a simple comment is used so the talk can continue.
  Future<String> aiComment(String answer) async {
    final p = profile;
    final q = current;
    if (p == null || q == null) return 'Thank you.';
    if (answer.trim().isEmpty) return 'No problem, let us move to the next question.';
    try {
      final next = isLast ? '' : questions[index + 1].question;
      return await _ai.conversationTurn(
        job: p.jobCategory,
        company: p.company,
        type: p.interviewType,
        level: p.englishLevel,
        question: q.question,
        answer: answer,
        nextQuestion: next,
      );
    } catch (_) {
      const fallback = [
        'Thank you for your answer.',
        'Good, I understand.',
        'Thanks. That was clear.',
        'Okay, thank you for sharing that.',
      ];
      return fallback[index % fallback.length];
    }
  }

  // ---------------- Finish ----------------
  /// Asks the AI for the final report, then saves the session.
  /// Can be called again (Retry) after an error.
  Future<bool> finish() async {
    final p = profile;
    if (p == null) return false;
    phase = InterviewPhase.evaluating;
    error = null;
    errorCode = null;
    notifyListeners();

    final texts = questions.map((q) => q.question).toList();
    final duration = elapsedSec;
    try {
      final r = await _ai.finalReport(
        job: p.jobCategory,
        company: p.company,
        type: p.interviewType,
        level: p.englishLevel,
        mode: mode,
        questions: texts,
        answers: answers,
        fillerCount: fillerCount,
        durationSec: duration,
      );
      report = r;

      final draft = InterviewSession(
        uid: uid,
        job: p.jobCategory,
        company: p.company,
        mode: mode,
        questions: texts,
        answers: answers,
        scores: r.scores,
        mistakes: [
          ...r.mistakes,
          ...r.grammarFixes.map((f) => f.toString()),
        ],
        betterAnswers: [if (r.betterAnswer.isNotEmpty) r.betterAnswer],
        fillerCount: fillerCount,
        durationSec: duration,
      );
      String id = '';
      try {
        id = await _db.saveInterviewSession(draft);
      } catch (_) {
        // Saving can fail without internet; the result is still shown.
      }
      session = draft.copyWith(id: id, timestamp: DateTime.now());
      phase = InterviewPhase.done;
      notifyListeners();
      NotificationService.instance.markPracticedToday();
      return true;
    } on AiException catch (e) {
      error = e.message;
      errorCode = e.code;
      phase = InterviewPhase.error;
      notifyListeners();
      return false;
    }
  }
}
