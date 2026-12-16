import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../models/ai_question.dart';

/// Error from the question engine with a friendly message.
class AiException implements Exception {
  final String message;
  final String code;
  const AiException(this.message, {this.code = 'server'});

  bool get isOffline => code == 'offline';
  bool get isLimit => code == 'limit';

  @override
  String toString() => message;
}

/// Free, built-in interview engine. No server, no API key, no paid service.
/// Questions come from assets/data/questions_bank.json. Scores are simple
/// practice estimates (answers given, length, key words, filler words).
/// They are NOT artificial-intelligence grading.
class AiService {
  List<Map<String, dynamic>>? _bank;

  Future<List<Map<String, dynamic>>> _load() async {
    final cached = _bank;
    if (cached != null) return cached;
    try {
      final raw = await rootBundle.loadString('assets/data/questions_bank.json');
      return _bank = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      throw const AiException('Could not load the interview questions. Please restart the app.');
    }
  }

  Future<QuestionSet> generateQuestions({
    required String job,
    required String company,
    required String type,
    required String level,
    required String mode,
    int count = 10,
    List<String> previous = const [],
  }) async {
    final bank = await _load();
    bool typeOk(Map<String, dynamic> q) => type == 'Both' || q['type'] == type;
    List<Map<String, dynamic>> pick(String category) => bank
        .where((q) => q['category'] == category && typeOk(q) && !previous.contains(q['question']))
        .toList()
      ..shuffle(Random());

    // Questions for this job first, then general ones to reach [count].
    final chosen = [...pick(job), ...pick('General')];
    if (chosen.length < count) {
      chosen.addAll(bank.where((q) => q['category'] == 'General' && !chosen.contains(q)));
    }
    if (chosen.isEmpty) {
      throw const AiException('No questions are available for this choice.');
    }
    return QuestionSet(
      questions: chosen
          .take(count)
          .map((q) => AiQuestion(
                question: (q['question'] ?? '').toString(),
                tip: (q['tip'] ?? '').toString(),
                idealAnswerHint: (q['answer'] ?? '').toString(),
              ))
          .toList(),
    );
  }

  /// Kept for the provider's offline path. The bank is always available offline.
  Future<QuestionSet?> cachedSet({
    required String job,
    required String company,
    required String type,
    required String level,
    required String mode,
  }) async =>
      null;

  Future<String> conversationTurn({
    required String job,
    required String company,
    required String type,
    required String level,
    required String question,
    required String answer,
    String? nextQuestion,
  }) async {
    final words = _words(answer).length;
    if (words < 10) return 'Thank you. Next time, try to add a little more detail.';
    if (words < 30) return 'Good. An example would make that answer stronger.';
    return 'Thank you, that was a detailed answer.';
  }

  List<String> _words(String text) =>
      text.toLowerCase().split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toList();

  Future<InterviewReport> finalReport({
    required String job,
    required String company,
    required String type,
    required String level,
    required String mode,
    required List<String> questions,
    required List<String> answers,
    required int fillerCount,
    required int durationSec,
  }) async {
    final bank = await _load();
    final total = questions.isEmpty ? 1 : questions.length;
    var answered = 0;
    var lengthSum = 0.0;
    var keywordSum = 0.0;
    var totalWords = 0;
    var weakest = 0;
    var weakestLength = 1 << 30;
    String modelAnswer(String question) {
      for (final q in bank) {
        if (q['question'] == question) return (q['answer'] ?? '').toString();
      }
      return '';
    }

    final mistakes = <String>[];
    for (var i = 0; i < questions.length; i++) {
      final words = _words(i < answers.length ? answers[i] : '');
      totalWords += words.length;
      if (words.length < weakestLength) {
        weakestLength = words.length;
        weakest = i;
      }
      if (words.isEmpty) {
        mistakes.add('Question ${i + 1} was skipped.');
        continue;
      }
      answered++;
      lengthSum += (words.length / 40).clamp(0.0, 1.0);
      final keys = _words(modelAnswer(questions[i])).where((w) => w.length > 4).toSet();
      if (keys.isNotEmpty) {
        keywordSum += (words.toSet().intersection(keys).length / 5).clamp(0.0, 1.0);
      }
      if (words.length < 15) {
        mistakes.add('Question ${i + 1} has a very short answer. Aim for 3 to 5 sentences.');
      }
    }

    double round(double v) => double.parse(v.clamp(0.0, 10.0).toStringAsFixed(1));
    final confidence = round(10 * answered / total);
    final fillerPenalty = totalWords == 0 ? 0.0 : (fillerCount / totalWords) * 30;
    final fluency = round(answered == 0 ? 0 : 10 * lengthSum / total - fillerPenalty);
    final knowledge = round(10 * (lengthSum + keywordSum) / (2 * total));

    return InterviewReport(
      confidence: confidence,
      fluency: fluency,
      knowledge: knowledge,
      overall: round((confidence + fluency + knowledge) / 3),
      confidenceAdvice: 'Based on how many questions you answered ($answered of ${questions.length}).',
      fluencyAdvice: 'Estimated from answer length and filler words.',
      knowledgeAdvice: 'Estimated from answer length and key words. Grammar is not checked.',
      mistakes: mistakes.take(6).toList(),
      betterQuestion: questions.isEmpty ? '' : questions[weakest],
      betterAnswer: questions.isEmpty ? '' : modelAnswer(questions[weakest]),
      encouragement: 'Practice estimate, not AI grading. Compare your answers with the model answer.',
    );
  }
}
