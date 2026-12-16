import 'dart:math' as math;

/// Result handed back by every IELTS practice screen.
class IeltsResult {
  final String mode; // listening | reading | writing | speaking
  final double band;
  final Map<String, double> parts; // criteria or detail scores
  final String feedback;
  final int durationSec;

  const IeltsResult({
    required this.mode,
    required this.band,
    this.parts = const {},
    this.feedback = '',
    this.durationSec = 0,
  });
}

/// Rounds like IELTS does for averages: to the nearest half band (6.25 -> 6.5, 6.75 -> 7.0).
double roundBand(double v) => (v * 2).round() / 2;

double clampBand(double v, [double lo = 0, double hi = 9]) =>
    v < lo ? lo : (v > hi ? hi : v);

String bandText(double b) => b == b.roundToDouble() ? b.toStringAsFixed(1) : b.toString();

// (minimum raw score out of 40, band) - highest first. Approximate public conversions.
const List<List<num>> _listeningTable = [
  [39, 9.0], [37, 8.5], [35, 8.0], [32, 7.5], [30, 7.0], [26, 6.5], [23, 6.0],
  [18, 5.5], [16, 5.0], [13, 4.5], [10, 4.0], [8, 3.5], [6, 3.0], [4, 2.5],
];
const List<List<num>> _academicReadingTable = [
  [39, 9.0], [37, 8.5], [35, 8.0], [33, 7.5], [30, 7.0], [27, 6.5], [23, 6.0],
  [19, 5.5], [15, 5.0], [13, 4.5], [10, 4.0], [8, 3.5], [6, 3.0], [4, 2.5],
];
const List<List<num>> _generalReadingTable = [
  [40, 9.0], [39, 8.5], [37, 8.0], [36, 7.5], [34, 7.0], [32, 6.5], [30, 6.0],
  [27, 5.5], [23, 5.0], [19, 4.5], [15, 4.0], [12, 3.5], [9, 3.0], [6, 2.5],
];

/// Converts a score on a short practice test to an estimated band by scaling it to 40.
double rawToBand({
  required String skill,
  required int correct,
  required int total,
  bool general = false,
}) {
  if (total <= 0) return 0;
  final scaled = (correct / total * 40).round();
  final table = skill == 'listening'
      ? _listeningTable
      : (general ? _generalReadingTable : _academicReadingTable);
  for (final row in table) {
    if (scaled >= row[0]) return row[1].toDouble();
  }
  return 2.0;
}

/// Lower-case, no spaces at the ends, no pound sign, no final full stop.
String normalizeAnswer(String s) {
  var t = s.toLowerCase().trim().replaceAll('£', '');
  while (t.endsWith('.')) {
    t = t.substring(0, t.length - 1);
  }
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool answerMatches(String given, List<String> accepted) {
  final g = normalizeAnswer(given);
  if (g.isEmpty) return false;
  for (final a in accepted) {
    if (normalizeAnswer(a) == g) return true;
  }
  return false;
}

List<String> _words(String text) => RegExp(r"[A-Za-z']+")
    .allMatches(text.toLowerCase())
    .map((m) => m.group(0)!)
    .toList();

const Set<String> _stop = {
  'the', 'a', 'an', 'and', 'or', 'but', 'of', 'to', 'in', 'on', 'at', 'for', 'with', 'is',
  'are', 'was', 'were', 'be', 'been', 'it', 'this', 'that', 'as', 'by', 'from', 'i', 'you',
  'they', 'we', 'he', 'she', 'have', 'has', 'had', 'not', 'can', 'will', 'would', 'so',
  'my', 'your', 'their', 'our', 'his', 'her', 'its', 'if', 'than', 'then', 'there', 'also',
  'more', 'very', 'do', 'does', 'did', 'people',
};

const List<String> _linkers = [
  'however', 'moreover', 'furthermore', 'therefore', 'in addition', 'for example',
  'for instance', 'on the other hand', 'in contrast', 'as a result', 'consequently',
  'although', 'whereas', 'while', 'in conclusion', 'to conclude', 'firstly', 'secondly',
  'finally', 'overall', 'nevertheless', 'despite', 'because', 'such as', 'in particular',
  'on the whole', 'in summary', 'as well as',
];

const List<String> _complex = [
  'although', 'while', 'whereas', 'because', 'which', 'who', 'whose', 'if', 'unless',
  'since', 'despite', 'when', 'where', 'whether', 'so that', 'even though',
];

double _ttr(List<String> w) => w.isEmpty ? 0 : w.toSet().length / w.length;

int _linkerCount(String lower) {
  var n = 0;
  for (final l in _linkers) {
    if (lower.contains(l)) n++;
  }
  return n;
}

int _complexCount(List<String> w, String lower) {
  var n = 0;
  for (final c in _complex) {
    if (c.contains(' ')) {
      if (lower.contains(c)) n++;
    } else {
      n += w.where((x) => x == c).length;
    }
  }
  return n;
}

double _repeatRatio(List<String> w) {
  final counts = <String, int>{};
  for (final x in w) {
    if (x.length < 4 || _stop.contains(x)) continue;
    counts[x] = (counts[x] ?? 0) + 1;
  }
  if (counts.isEmpty || w.isEmpty) return 0;
  return counts.values.reduce(math.max) / w.length;
}

class WritingResult {
  final int words;
  final int sentences;
  final int paragraphs;
  final int linkers;
  final double ta; // Task Achievement / Response
  final double cc;
  final double lr;
  final double gra;
  final double overall;
  final List<String> good;
  final List<String> improve;

  const WritingResult({
    required this.words,
    required this.sentences,
    required this.paragraphs,
    required this.linkers,
    required this.ta,
    required this.cc,
    required this.lr,
    required this.gra,
    required this.overall,
    required this.good,
    required this.improve,
  });
}

/// A practice ESTIMATE from counts and patterns only. It cannot judge ideas or
/// grammar accuracy the way an examiner does, so it never goes above band 7.
WritingResult analyzeWriting(String text, {required int minWords, required bool isLetter}) {
  final lower = text.toLowerCase();
  final w = _words(text);
  final words = w.length;
  final paragraphs = text.split(RegExp(r'\n+')).where((p) => p.trim().isNotEmpty).length;
  final sentences =
      math.max(1, RegExp(r'[^.!?]+[.!?]').allMatches(text).length);
  final linkers = _linkerCount(lower);
  final ttr = _ttr(w);
  final longRatio = words == 0 ? 0.0 : w.where((x) => x.length >= 7).length / words;
  final complexRatio = _complexCount(w, lower) / sentences;
  final avgLen = words / sentences;
  final contractions = RegExp(r"n't\b|'m\b|'ve\b|'ll\b").allMatches(lower).length;
  final repeat = _repeatRatio(w);

  final ratio = minWords == 0 ? 1.0 : words / minWords;
  double ta;
  if (ratio >= 1.0) {
    ta = 6.0;
  } else if (ratio >= 0.85) {
    ta = 5.5;
  } else if (ratio >= 0.7) {
    ta = 5.0;
  } else if (ratio >= 0.5) {
    ta = 4.5;
  } else {
    ta = 4.0;
  }
  if (ratio >= 1.0 && paragraphs >= (isLetter ? 3 : 4)) ta += 0.5;
  if (ratio >= 1.1 && ratio <= 1.8) ta += 0.5;
  if (ratio > 2.2) ta -= 0.5;

  double cc = 5.0 + math.min(1.5, linkers * 0.25);
  if (paragraphs >= 3) cc += 0.5;
  if (paragraphs < 2) cc = math.min(cc, 5.0);

  double lr = 4.5 + (ttr - 0.4).clamp(0.0, 0.3) * 8;
  if (longRatio >= 0.12) lr += 0.5;
  if (repeat > 0.05) lr -= 0.5;

  double gra = 5.0;
  if (avgLen >= 12 && avgLen <= 25) gra += 0.5;
  gra += math.min(1.0, complexRatio * 1.5);
  if (contractions > 0 && !isLetter) gra -= 0.5;
  if (avgLen > 35) gra -= 0.5;

  ta = clampBand(roundBand(ta), 3.5, 7.0);
  cc = clampBand(roundBand(cc), 3.5, 7.0);
  lr = clampBand(roundBand(lr), 3.5, 7.0);
  gra = clampBand(roundBand(gra), 3.5, 7.0);
  final overall = clampBand(roundBand((ta + cc + lr + gra) / 4), 3.5, 7.0);

  final good = <String>[];
  final improve = <String>[];
  if (ratio >= 1.0) {
    good.add('You reached the minimum length ($words words).');
  } else {
    improve.add('Too short: $words words. Aim for at least $minWords.');
  }
  if (paragraphs >= 3) {
    good.add('Clear paragraphs ($paragraphs).');
  } else {
    improve.add('Use separate paragraphs for the introduction, main ideas and conclusion.');
  }
  if (linkers >= 4) {
    good.add('Good range of linking words ($linkers different ones).');
  } else {
    improve.add('Add more linking words such as however, for example, as a result.');
  }
  if (ttr >= 0.55) {
    good.add('Good variety of vocabulary.');
  } else {
    improve.add('Repeat fewer words. Use synonyms and more precise vocabulary.');
  }
  if (repeat > 0.05) {
    improve.add('One word is used very often. Replace some repeats.');
  }
  if (complexRatio >= 0.4) {
    good.add('You use complex sentences.');
  } else {
    improve.add('Try more complex sentences with because, although, which, if.');
  }
  if (contractions > 0 && !isLetter) {
    improve.add('Avoid contractions (don\'t, it\'s) in formal essays.');
  }
  if (avgLen > 30) improve.add('Some sentences are very long. Split them for clarity.');

  return WritingResult(
    words: words,
    sentences: sentences,
    paragraphs: paragraphs,
    linkers: linkers,
    ta: ta,
    cc: cc,
    lr: lr,
    gra: gra,
    overall: overall,
    good: good,
    improve: improve,
  );
}

class SpeakingResult {
  final int words;
  final double wpm;
  final int fillers;
  final double fc;
  final double lr;
  final double gra;
  final double overall;
  final List<String> good;
  final List<String> improve;

  const SpeakingResult({
    required this.words,
    required this.wpm,
    required this.fillers,
    required this.fc,
    required this.lr,
    required this.gra,
    required this.overall,
    required this.good,
    required this.improve,
  });
}

const List<String> _fillerWords = ['um', 'uh', 'er', 'erm', 'hmm', 'like', 'you know', 'i mean'];

/// Practice estimate from a transcript. Pronunciation cannot be measured from text,
/// so it is not included. [spoke] is false when the answer was typed, not spoken.
SpeakingResult analyzeSpeaking(
  String text, {
  required int seconds,
  required int targetWords,
  required bool spoke,
}) {
  final lower = text.toLowerCase();
  final w = _words(text);
  final words = w.length;
  final minutes = seconds <= 0 ? 1.0 : seconds / 60.0;
  final wpm = spoke ? words / minutes : 0.0;

  var fillers = 0;
  for (final f in _fillerWords) {
    if (f.contains(' ')) {
      fillers += RegExp(RegExp.escape(f)).allMatches(lower).length;
    } else {
      fillers += w.where((x) => x == f).length;
    }
  }
  final fillerRate = words == 0 ? 0.0 : fillers * 100 / words;
  final ratio = targetWords == 0 ? 1.0 : words / targetWords;
  final linkers = _linkerCount(lower) +
      ['so', 'actually', 'because', 'but', 'also'].where((x) => w.contains(x)).length;
  final ttr = _ttr(w);
  final sentences = math.max(1, RegExp(r'[.!?]').allMatches(text).length);
  final complexRatio = _complexCount(w, lower) / math.max(sentences, words / 15);

  double fc = 4.5;
  if (ratio >= 0.9) {
    fc += 1.0;
  } else if (ratio >= 0.6) {
    fc += 0.5;
  }
  if (spoke) {
    if (wpm >= 100 && wpm <= 170) {
      fc += 1.0;
    } else if ((wpm >= 80 && wpm < 100) || (wpm > 170 && wpm <= 200)) {
      fc += 0.5;
    } else if (wpm < 60) {
      fc -= 0.5;
    }
  }
  if (fillerRate > 8) {
    fc -= 1.0;
  } else if (fillerRate > 4) {
    fc -= 0.5;
  }
  fc += math.min(0.5, linkers * 0.1);

  double lr = 4.5 + (ttr - 0.3).clamp(0.0, 0.3) * 8;
  if (_repeatRatio(w) > 0.06) lr -= 0.5;
  double gra = 5.0 + math.min(1.0, complexRatio * 2);
  if (ratio < 0.5) gra -= 0.5;

  fc = clampBand(roundBand(fc), 3.5, 7.0);
  lr = clampBand(roundBand(lr), 3.5, 7.0);
  gra = clampBand(roundBand(gra), 3.5, 7.0);
  final overall = clampBand(roundBand((fc + lr + gra) / 3), 3.5, 7.0);

  final good = <String>[];
  final improve = <String>[];
  if (ratio >= 0.9) {
    good.add('You gave a full answer ($words words).');
  } else {
    improve.add('Your answer was short ($words words). Add reasons and examples.');
  }
  if (spoke) {
    if (wpm >= 100 && wpm <= 170) {
      good.add('Good speaking speed (${wpm.round()} words per minute).');
    } else if (wpm > 0 && wpm < 100) {
      improve.add('Speak a little more smoothly. Your speed was ${wpm.round()} words per minute.');
    } else if (wpm > 170) {
      improve.add('Slow down slightly so every word is clear.');
    }
  }
  if (fillerRate <= 4) {
    good.add('Very few filler words.');
  } else {
    improve.add('Reduce fillers like "um" and "like" ($fillers used).');
  }
  if (linkers >= 3) {
    good.add('You connect ideas well.');
  } else {
    improve.add('Link ideas with because, so, however, for example.');
  }
  if (ttr < 0.45) improve.add('Use a wider range of words and avoid repeating the same ones.');

  return SpeakingResult(
    words: words,
    wpm: wpm,
    fillers: fillers,
    fc: fc,
    lr: lr,
    gra: gra,
    overall: overall,
    good: good,
    improve: improve,
  );
}
