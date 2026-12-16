import 'package:flutter/material.dart';

import '../../data/ielts_content.dart';
import '../../utils/ielts_scoring.dart';
import '../../utils/section_style.dart';
import 'ielts_common.dart';
import 'ielts_quiz_screen.dart';
import 'ielts_speaking_screen.dart';
import 'ielts_writing_screen.dart';

Future<IeltsResult?> _push(BuildContext context, Widget screen) {
  return Navigator.of(context)
      .push<IeltsResult>(MaterialPageRoute<IeltsResult>(builder: (_) => screen));
}

/// Mini mock exam: one Listening test, one Reading test, one Writing Task 2 and one
/// Speaking Part 2, one after another. Saves a single "full mock" result at the end.
/// Returns true when the whole mock was completed.
Future<bool> runFullMock(BuildContext context, {required bool general}) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Mini mock test'),
      content: const Text(
        'You will do four parts in a row:\n\n'
        '1. Listening (about 10 min)\n'
        '2. Reading (about 15 min)\n'
        '3. Writing Task 2 (40 min)\n'
        '4. Speaking Part 2 (3 min)\n\n'
        'Find a quiet place. Your four band scores and an overall band are saved at the end.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 44), backgroundColor: SectionStyle.ielts),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Start'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;

  final listeningTest = IeltsContent.listening.first;
  final readingTest = IeltsContent.reading
      .firstWhere((t) => t.track == (general ? 'general' : 'academic'));
  final writingTask = IeltsContent.writing.firstWhere((t) => t.part == 2);
  final speakingSet = IeltsContent.speaking.firstWhere((s) => s.part == 2);

  final started = DateTime.now();
  final l = await _push(
      context, IeltsQuizScreen(test: listeningTest, general: general, save: false));
  if (l == null || !context.mounted) return false;
  final r = await _push(
      context, IeltsQuizScreen(test: readingTest, general: general, save: false));
  if (r == null || !context.mounted) return false;
  final w = await _push(context, IeltsWritingScreen(task: writingTask, save: false));
  if (w == null || !context.mounted) return false;
  final s = await _push(context, IeltsSpeakingScreen(set: speakingSet, save: false));
  if (s == null || !context.mounted) return false;

  final overall = roundBand((l.band + r.band + w.band + s.band) / 4);
  final result = IeltsResult(
    mode: 'full_mock',
    band: overall,
    parts: {
      'listening': l.band,
      'reading': r.band,
      'writing': w.band,
      'speaking': s.band,
    },
    feedback: 'Mini mock test',
    durationSec: DateTime.now().difference(started).inSeconds,
  );
  await saveIeltsResult(context, result, testType: general ? 'general' : 'academic');
  if (!context.mounted) return true;

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Mock test finished'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in {
            'Listening': l.band,
            'Reading': r.band,
            'Writing': w.band,
            'Speaking': s.band,
          }.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(e.key), Text(bandText(e.value))],
              ),
            ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Overall band', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(bandText(overall),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Practice estimate based on short tests.',
              style: TextStyle(fontSize: 12)),
        ],
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Done'),
        ),
      ],
    ),
  );
  return true;
}
