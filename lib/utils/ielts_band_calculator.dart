/// IELTS band helpers. All results are practice estimates, not official scores.
class IeltsBandCalculator {
  IeltsBandCalculator._();

  // Each row: minimum raw score (out of 40) -> band.
  static const List<List<num>> _listening = [
    [39, 9.0], [37, 8.5], [35, 8.0], [32, 7.5], [30, 7.0], [26, 6.5], [23, 6.0],
    [18, 5.5], [16, 5.0], [13, 4.5], [10, 4.0], [8, 3.5], [6, 3.0], [4, 2.5], [2, 2.0], [1, 1.0],
  ];
  static const List<List<num>> _academicReading = [
    [39, 9.0], [37, 8.5], [35, 8.0], [33, 7.5], [30, 7.0], [27, 6.5], [23, 6.0],
    [19, 5.5], [15, 5.0], [13, 4.5], [10, 4.0], [8, 3.5], [6, 3.0], [4, 2.5], [2, 2.0], [1, 1.0],
  ];
  static const List<List<num>> _generalReading = [
    [40, 9.0], [39, 8.5], [37, 8.0], [36, 7.5], [34, 7.0], [32, 6.5], [30, 6.0],
    [27, 5.5], [23, 5.0], [19, 4.5], [15, 4.0], [12, 3.5], [9, 3.0], [6, 2.5], [3, 2.0], [1, 1.0],
  ];

  static double _lookup(List<List<num>> table, int raw) {
    for (final row in table) {
      if (raw >= row[0]) return row[1].toDouble();
    }
    return 0.0;
  }

  /// Scales any score to "out of 40" first (so shorter sample tests still work).
  static int scaleTo40(int correct, int total) {
    if (total <= 0) return 0;
    if (total == 40) return correct;
    return (correct / total * 40).round().clamp(0, 40);
  }

  static double listeningBand(int correct, {int total = 40}) =>
      _lookup(_listening, scaleTo40(correct, total));

  static double readingBand(int correct, {int total = 40, bool academic = true}) =>
      _lookup(academic ? _academicReading : _generalReading, scaleTo40(correct, total));

  /// Task 2 counts double: (task1 + 2 x task2) / 3, rounded to the nearest 0.5.
  static double writingBand(double task1, double task2) =>
      roundHalf((task1 + 2 * task2) / 3);

  /// IELTS rounding: .25 goes up to .5, .75 goes up to the next whole band.
  static double roundHalf(double v) => (v * 2).round() / 2;

  static double overall(Iterable<double> modules) {
    final list = modules.where((e) => e > 0).toList();
    if (list.isEmpty) return 0;
    return roundHalf(list.reduce((a, b) => a + b) / list.length);
  }

  static String label(double band) {
    if (band >= 8.5) return 'Expert';
    if (band >= 7.5) return 'Very good';
    if (band >= 6.5) return 'Good';
    if (band >= 5.5) return 'Competent';
    if (band >= 4.5) return 'Modest';
    if (band >= 3.5) return 'Limited';
    return 'Keep practising';
  }

  static String format(double band) =>
      band == band.roundToDouble() ? band.toStringAsFixed(1) : band.toString();
}
