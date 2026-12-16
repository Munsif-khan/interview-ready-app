import 'package:firebase_ai/firebase_ai.dart';

/// Optional AI examiner / CV reviewer through Firebase AI Logic (Gemini Developer API).
/// It has a free tier on the Spark plan and needs no API key in the app, but it must
/// be switched on once in the Firebase console (Build > AI Logic > Get started).
///
/// It NEVER throws: when AI is not enabled, offline or over its free limit it returns
/// null and the screens simply keep showing the built-in estimate.
class AiFeedbackService {
  AiFeedbackService._();

  /// Tried in this order. If Google retires a model name, edit this list.
  static const List<String> models = ['gemini-3.5-flash', 'gemini-2.5-flash'];

  static Future<String?> ask(String prompt) async {
    for (final name in models) {
      try {
        final model = FirebaseAI.googleAI().generativeModel(model: name);
        final response = await model
            .generateContent([Content.text(prompt)])
            .timeout(const Duration(seconds: 40));
        final text = response.text?.trim();
        if (text != null && text.isNotEmpty) return text;
      } catch (_) {
        // Try the next model name.
      }
    }
    return null;
  }

  /// IELTS Writing or Speaking feedback written like a short examiner report.
  static Future<String?> ieltsFeedback({
    required String skill,
    required String task,
    required String answer,
  }) {
    return ask(
      'You are a careful IELTS $skill examiner. Read the task and the candidate '
      'response. Give: 1) an estimated band for each official criterion with one '
      'sentence of reason each, 2) the three most important things to improve, '
      '3) one improved sentence taken from the response. Be honest and concise '
      '(under 220 words), plain text, no markdown tables.\n\n'
      'TASK:\n$task\n\nRESPONSE:\n$answer',
    );
  }

  /// CV feedback for a job seeker.
  static Future<String?> cvFeedback(String cvText) {
    return ask(
      'You are an experienced recruiter. Review this CV text. Give: the 3 strongest '
      'points, the 5 most important fixes (be specific), and a rewritten professional '
      'summary of at most 3 sentences. Plain text, under 250 words.\n\nCV:\n$cvText',
    );
  }
}
