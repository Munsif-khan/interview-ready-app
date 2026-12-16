import 'model_utils.dart';

/// bookmarks/{uid}/questions/{qid}
class BookmarkQuestion {
  final String id;
  final String question;
  final String answer;
  final String tip;
  final String category;
  final DateTime? savedAt;

  const BookmarkQuestion({
    required this.id,
    required this.question,
    this.answer = '',
    this.tip = '',
    this.category = '',
    this.savedAt,
  });

  Map<String, dynamic> toMap() => {
        'question': question,
        'answer': answer,
        'tip': tip,
        'category': category,
        'savedAt': toTs(savedAt),
      };

  factory BookmarkQuestion.fromMap(Map<String, dynamic> m, String id) =>
      BookmarkQuestion(
        id: id,
        question: (m['question'] ?? '').toString(),
        answer: (m['answer'] ?? '').toString(),
        tip: (m['tip'] ?? '').toString(),
        category: (m['category'] ?? '').toString(),
        savedAt: toDate(m['savedAt']),
      );

  BookmarkQuestion copyWith({
    String? question,
    String? answer,
    String? tip,
    String? category,
    DateTime? savedAt,
  }) =>
      BookmarkQuestion(
        id: id,
        question: question ?? this.question,
        answer: answer ?? this.answer,
        tip: tip ?? this.tip,
        category: category ?? this.category,
        savedAt: savedAt ?? this.savedAt,
      );
}
