import '../models/cv_data.dart';

class CvCheck {
  final String label;
  final bool ok;
  final int points; // points earned
  final int max;
  final String advice; // shown when the check is not fully passed

  const CvCheck(this.label, this.ok, this.points, this.max, this.advice);
}

class CvAnalysis {
  final int score; // 0 - 100
  final int words;
  final List<CvCheck> checks;

  const CvAnalysis(this.score, this.words, this.checks);

  String get level => score >= 80 ? 'Strong' : (score >= 60 ? 'Good start' : 'Needs work');
}

/// Turns the CV saved by the CV Maker into plain text so it can be checked.
String cvToText(CvData cv) {
  final b = StringBuffer();
  if (cv.name.isNotEmpty) b.writeln(cv.name);
  b.writeln([cv.email, cv.phone, cv.location].where((s) => s.isNotEmpty).join(' | '));
  if (cv.summary.isNotEmpty) {
    b.writeln('\nSummary\n${cv.summary}');
  }
  if (cv.experience.isNotEmpty) {
    b.writeln('\nExperience');
    for (final e in cv.experience) {
      b.writeln('${e['title'] ?? ''} ${e['company'] ?? ''} ${e['period'] ?? ''}');
      b.writeln(e['details'] ?? '');
    }
  }
  if (cv.education.isNotEmpty) {
    b.writeln('\nEducation');
    for (final e in cv.education) {
      b.writeln('${e['degree'] ?? ''} ${e['school'] ?? ''} ${e['year'] ?? ''}');
    }
  }
  if (cv.skills.isNotEmpty) {
    b.writeln('\nSkills\n${cv.skills.join(', ')}');
  }
  return b.toString().trim();
}

const List<String> _verbs = [
  'managed', 'led', 'created', 'developed', 'built', 'designed', 'improved', 'increased',
  'reduced', 'organised', 'organized', 'delivered', 'launched', 'trained', 'supported',
  'coordinated', 'achieved', 'implemented', 'handled', 'prepared', 'analysed', 'analyzed',
  'planned', 'taught', 'sold', 'maintained', 'resolved', 'negotiated', 'completed',
];

const List<String> _cliches = [
  'hard working', 'hard-working', 'team player', 'responsible for', 'references available',
  'references on request', 'go-getter', 'think outside the box', 'results-driven',
  'detail oriented', 'detail-oriented',
];

/// Free, built-in CV check. It follows common recruiter advice (contact details, clear
/// sections, achievements with numbers, action verbs, sensible length). It is an
/// automatic checklist, not a human expert's opinion.
CvAnalysis analyzeCv(String text) {
  final lower = text.toLowerCase();
  final words = RegExp(r"[A-Za-z']+").allMatches(text).length;
  final checks = <CvCheck>[];

  CvCheck make(String label, bool ok, int max, String advice, {int? partial}) {
    final pts = ok ? max : (partial ?? 0);
    return CvCheck(label, ok, pts, max, advice);
  }

  final hasEmail = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+').hasMatch(text);
  checks.add(make('Email address', hasEmail, 8, 'Add a professional email address at the top.'));
  final hasPhone = RegExp(r'\+?\d[\d\s\-]{8,}\d').hasMatch(text);
  checks.add(make('Phone number', hasPhone, 4, 'Add a phone number recruiters can call.'));
  final hasLink = lower.contains('linkedin') ||
      lower.contains('github') ||
      lower.contains('portfolio') ||
      lower.contains('http');
  checks.add(make('Profile or portfolio link', hasLink, 4,
      'Add a LinkedIn, GitHub or portfolio link if you have one.'));

  bool has(List<String> keys) => keys.any(lower.contains);
  checks.add(make('Professional summary', has(['summary', 'profile', 'objective']), 10,
      'Add a 2 to 3 line summary of who you are and what you offer.'));
  checks.add(make('Work experience', has(['experience', 'employment', 'work history']), 14,
      'List your work or internship experience, newest first.'));
  checks.add(make('Education', has(['education', 'degree', 'university', 'college', 'school']), 10,
      'Add your education with the year you finished.'));
  checks.add(make('Skills section', has(['skills', 'competenc']), 10,
      'Add a skills section that matches the jobs you apply for.'));

  final lengthOk = words >= 200 && words <= 700;
  checks.add(make('Good length (200 - 700 words)', lengthOk, 10,
      words < 200
          ? 'Your CV is short ($words words). Add more detail about what you did.'
          : 'Your CV is long ($words words). Keep it to one or two pages.',
      partial: (words >= 120 && words <= 900) ? 5 : 0));

  final verbCount = _verbs.where((v) => RegExp('\\b$v\\b').hasMatch(lower)).length;
  checks.add(make('Strong action verbs', verbCount >= 6, 10,
      'Start bullet points with verbs like led, built, improved, delivered.',
      partial: verbCount >= 3 ? 5 : 0));

  final numberCount = RegExp(
          r'\d+\s?%|[$£€]\s?\d+|\b\d{1,3}(?:,\d{3})+\b|\b\d+\+?\s(?:clients|customers|users|projects|members|people|staff|sales|orders|students|tickets)')
      .allMatches(lower)
      .length;
  checks.add(make('Achievements with numbers', numberCount >= 3, 10,
      'Show results with numbers, for example "served 40 customers a day" or "cut costs by 15%".',
      partial: numberCount >= 1 ? 5 : 0));

  final firstPerson = RegExp(r'\b(i|my|me)\b').allMatches(lower).length;
  checks.add(make('No "I" or "my" sentences', firstPerson <= 2, 5,
      'Write in short phrases without "I" or "my".'));

  final cliches = _cliches.where(lower.contains).toList();
  checks.add(make('Avoids empty phrases', cliches.isEmpty, 5,
      'Replace phrases like "${cliches.isEmpty ? '' : cliches.first}" with real examples.'));

  final score = checks.fold<int>(0, (a, c) => a + c.points).clamp(0, 100).toInt();
  return CvAnalysis(score, words, checks);
}
