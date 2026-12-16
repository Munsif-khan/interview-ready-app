import 'package:intl/intl.dart';

/// Filler words we count in a spoken answer.
final RegExp _fillerRegex = RegExp(
  r"\b(um+|uh+|er+m?|you know|actually|basically|like)\b",
  caseSensitive: false,
);

int countFillers(String text) => _fillerRegex.allMatches(text).length;

int wordCount(String text) {
  final t = text.trim();
  if (t.isEmpty) return 0;
  return t.split(RegExp(r'\s+')).length;
}

/// yyyy-MM-dd (used as part of ad_rewards document ids).
String dayKey([DateTime? d]) => DateFormat('yyyy-MM-dd').format(d ?? DateTime.now());

String fmtDate(DateTime d) => DateFormat('d MMM yyyy').format(d);
String fmtShortDate(DateTime d) => DateFormat('d MMM').format(d);

/// "HH:mm" -> "10:00 AM"
String fmtTime24(String hhmm) {
  final p = hhmm.split(':');
  final h = int.tryParse(p.first) ?? 9;
  final m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, h, m));
}

String fmtDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String scoreText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

String firstLetter(String name) =>
    name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();
