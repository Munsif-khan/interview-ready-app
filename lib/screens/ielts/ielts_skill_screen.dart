import 'package:flutter/material.dart';

import '../../data/ielts_content.dart';
import '../../utils/constants.dart';
import '../../utils/section_style.dart';
import '../../utils/theme.dart';
import '../../widgets/app_card.dart';
import 'ielts_common.dart';
import 'ielts_quiz_screen.dart';
import 'ielts_speaking_screen.dart';
import 'ielts_writing_screen.dart';

/// Names, icons and one-line descriptions of the four IELTS skills.
class IeltsSkillInfo {
  final String key;
  final String title;
  final IconData icon;
  final Color color;
  final String blurb;
  const IeltsSkillInfo(this.key, this.title, this.icon, this.color, this.blurb);
}

const List<IeltsSkillInfo> ieltsSkills = [
  IeltsSkillInfo('listening', 'Listening', Icons.headphones, Color(0xFF0EA5E9),
      '4 sections, 40 questions'),
  IeltsSkillInfo('reading', 'Reading', Icons.menu_book, Color(0xFF10B981),
      '3 passages, 60 minutes'),
  IeltsSkillInfo('writing', 'Writing', Icons.edit_note, Color(0xFFF97316),
      'Task 1 and Task 2'),
  IeltsSkillInfo('speaking', 'Speaking', Icons.record_voice_over, Color(0xFF7C3AED),
      '3 parts, 11-14 minutes'),
];

IeltsSkillInfo ieltsSkillByKey(String key) =>
    ieltsSkills.firstWhere((s) => s.key == key, orElse: () => ieltsSkills.first);

/// One skill: how the paper works, strategies, and a list of practice tests.
class IeltsSkillScreen extends StatelessWidget {
  final String skill;
  final bool general; // General Training track (otherwise Academic)
  final VoidCallback? onChanged; // called after a practice so the hub can refresh

  const IeltsSkillScreen({
    super.key,
    required this.skill,
    required this.general,
    this.onChanged,
  });

  bool _trackOk(String track) =>
      track == 'both' || track == (general ? 'general' : 'academic');

  Future<void> _open(BuildContext context, Widget screen) async {
    await Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final info = ieltsSkillByKey(skill);
    return Scaffold(
      appBar: AppBar(title: Text(info.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [info.color, info.color.o(0.7)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(info.icon, color: Colors.white, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(info.title,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      Text(general ? 'General Training' : 'Academic',
                          style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How the test works', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                IconLines(
                  lines: IeltsContent.facts[skill] ?? const [],
                  icon: Icons.info_outline,
                  color: SectionStyle.ielts,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text('Strategies and tips',
                    style: Theme.of(context).textTheme.titleMedium),
                children: [
                  IconLines(
                    lines: IeltsContent.tips[skill] ?? const [],
                    icon: Icons.lightbulb_outline,
                    color: AppColors.warning,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Practice tests', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ..._tests(context, info),
        ],
      ),
    );
  }

  List<Widget> _tests(BuildContext context, IeltsSkillInfo info) {
    final out = <Widget>[];
    Widget tile(String title, String subtitle, String trailing, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          onTap: onTap,
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: info.color.o(0.14),
                child: Icon(info.icon, color: info.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: context.headingColor)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Text(trailing, style: TextStyle(color: info.color, fontWeight: FontWeight.bold)),
              const Icon(Icons.chevron_right, color: AppColors.hint),
            ],
          ),
        ),
      );
    }

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        );

    switch (skill) {
      case 'listening':
        for (final t in IeltsContent.listening.where((t) => _trackOk(t.track))) {
          out.add(tile(t.title, t.subtitle, '${t.minutes} min',
              () => _open(context, IeltsQuizScreen(test: t, general: general))));
        }
        break;
      case 'reading':
        for (final t in IeltsContent.reading.where((t) => _trackOk(t.track))) {
          out.add(tile(t.title, t.subtitle, '${t.minutes} min',
              () => _open(context, IeltsQuizScreen(test: t, general: general))));
        }
        break;
      case 'writing':
        for (final part in [1, 2]) {
          final tasks = IeltsContent.writing
              .where((t) => t.part == part && _trackOk(t.track))
              .toList();
          if (tasks.isEmpty) continue;
          out.add(heading(part == 1
              ? (general ? 'Task 1: letters' : 'Task 1: describe data')
              : 'Task 2: essays'));
          for (final t in tasks) {
            out.add(tile(t.title, 'At least ${t.minWords} words', '${t.minutes} min',
                () => _open(context, IeltsWritingScreen(task: t))));
          }
        }
        break;
      default:
        const names = {1: 'Part 1: introduction', 2: 'Part 2: cue card', 3: 'Part 3: discussion'};
        for (final part in [1, 2, 3]) {
          out.add(heading(names[part]!));
          for (final s in IeltsContent.speaking.where((s) => s.part == part)) {
            out.add(tile(s.topic, part == 2 ? s.cue : '${s.questions.length} questions',
                part == 2 ? '2 min' : '',
                () => _open(context, IeltsSpeakingScreen(set: s))));
          }
        }
    }
    if (out.isEmpty) {
      out.add(const Text('No tests for this track yet.'));
    }
    return out;
  }
}
