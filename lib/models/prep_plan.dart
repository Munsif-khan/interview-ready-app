import 'model_utils.dart';

/// One day of the preparation plan.
class PrepDay {
  final DateTime date; // local date at midnight
  final String task;
  final bool done;

  const PrepDay({required this.date, required this.task, this.done = false});

  Map<String, dynamic> toMap() => {
        'date': toTs(date),
        'task': task,
        'done': done,
      };

  factory PrepDay.fromMap(Map<String, dynamic> m) => PrepDay(
        date: toDate(m['date']) ?? DateTime.now(),
        task: (m['task'] ?? '').toString(),
        done: m['done'] == true,
      );

  PrepDay copyWith({DateTime? date, String? task, bool? done}) => PrepDay(
        date: date ?? this.date,
        task: task ?? this.task,
        done: done ?? this.done,
      );
}

/// prep_plans/{uid}
class PrepPlan {
  final String uid;
  final List<PrepDay> days;

  const PrepPlan({required this.uid, this.days = const []});

  double get progress =>
      days.isEmpty ? 0 : days.where((d) => d.done).length / days.length;

  /// Today's task, or null if today is not part of the plan.
  PrepDay? get today {
    final t = dateOnlyUtc(DateTime.now());
    for (final d in days) {
      if (dateOnlyUtc(d.date) == t) return d;
    }
    return null;
  }

  Map<String, dynamic> toMap() => {
        'days': days.map((d) => d.toMap()).toList(),
      };

  factory PrepPlan.fromMap(Map<String, dynamic> m, String uid) => PrepPlan(
        uid: uid,
        days: (m['days'] is List)
            ? (m['days'] as List)
                .whereType<Map>()
                .map((e) => PrepDay.fromMap(Map<String, dynamic>.from(e)))
                .toList()
            : <PrepDay>[],
      );

  PrepPlan copyWith({List<PrepDay>? days}) =>
      PrepPlan(uid: uid, days: days ?? this.days);

  /// Builds the plan automatically from the interview date.
  /// 3 days before = HR, 2 days before = Technical, 1 day before = full mock,
  /// interview day = "Good Luck". Earlier days alternate text and voice practice.
  static PrepPlan generate({
    required String uid,
    required DateTime interviewDate,
    required String job,
    required String interviewType,
    DateTime? now,
  }) {
    final today = dateOnlyUtc(now ?? DateTime.now());
    final target = dateOnlyUtc(interviewDate);
    final total = target.difference(today).inDays;
    if (total < 0) return PrepPlan(uid: uid, days: const []);

    // Show at most 14 days before the interview.
    final start = total > 14 ? target.subtract(const Duration(days: 14)) : today;
    final count = target.difference(start).inDays;
    final days = <PrepDay>[];

    for (int i = 0; i <= count; i++) {
      final day = start.add(Duration(days: i));
      final left = target.difference(day).inDays;
      final String task;
      if (left == 0) {
        task = 'Interview Day - Good Luck!';
      } else if (left == 1) {
        task = 'Full mock interview: Real Conversation for $job';
      } else if (left == 2) {
        task = interviewType == 'HR'
            ? 'HR practice: situation and behaviour questions'
            : 'Technical practice: $job skills questions';
      } else if (left == 3) {
        task = interviewType == 'Technical'
            ? 'Technical practice: basic $job questions'
            : 'HR practice: common HR questions';
      } else {
        task = i.isEven
            ? 'Text interview: $job basics'
            : 'Voice interview: speak your answers';
      }
      days.add(PrepDay(date: DateTime(day.year, day.month, day.day), task: task));
    }
    return PrepPlan(uid: uid, days: days);
  }
}
