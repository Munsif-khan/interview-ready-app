import 'package:flutter/material.dart';

import '../models/interview_session.dart';
import '../utils/app_helpers.dart';
import '../utils/constants.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../widgets/app_card.dart';
import '../widgets/fade_slide_in.dart';

/// Full details of one saved interview: scores, every question and answer, feedback.
class SessionDetailScreen extends StatelessWidget {
  final InterviewSession session;
  const SessionDetailScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final s = session;
    final style = ModeStyle.of(s.mode);
    final date = s.timestamp == null ? '' : fmtDate(s.timestamp!);

    return Scaffold(
      appBar: AppBar(title: const Text('Interview Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            FadeSlideIn(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.job} - ${s.company}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17)),
                          const SizedBox(height: 4),
                          Text(
                            '${style.label}  |  $date  |  ${fmtDuration(s.durationSec)}',
                            style: TextStyle(color: Colors.white.o(0.85), fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Text('${scoreText(s.overall)}/10',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 26)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: Row(
                children: [
                  _chip(context, 'Confidence', s.scores['confidence'] ?? 0),
                  const SizedBox(width: 8),
                  _chip(context, 'Fluency', s.scores['fluency'] ?? 0),
                  const SizedBox(width: 8),
                  _chip(context, 'Knowledge', s.scores['knowledge'] ?? 0),
                ],
              ),
            ),
            if (s.mode != 'text')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Filler words counted: ${s.fillerCount}',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            const SizedBox(height: 16),
            Text('Questions and Answers', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (s.questions.isEmpty)
              Text('No questions were saved for this interview.',
                  style: Theme.of(context).textTheme.bodyMedium),
            for (int i = 0; i < s.questions.length; i++)
              FadeSlideIn(
                delay: Duration(milliseconds: 50 * (i > 8 ? 8 : i)),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Q${i + 1}: ${s.questions[i]}',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: context.headingColor)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.violetHighlight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            (i < s.answers.length && s.answers[i].trim().isNotEmpty)
                                ? s.answers[i]
                                : 'Skipped',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            AppCard(
              leftAccent: AppColors.danger,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Mistakes To Fix',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 6),
                  if (s.mistakes.isEmpty)
                    Text('No mistakes were saved.',
                        style: Theme.of(context).textTheme.bodyMedium),
                  for (final m in s.mistakes)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text('- $m', style: Theme.of(context).textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              leftAccent: AppColors.success,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Better Answer',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 6),
                  if (s.betterAnswers.isEmpty)
                    Text('No model answer was saved.',
                        style: Theme.of(context).textTheme.bodyMedium),
                  for (final b in s.betterAnswers)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(b, style: Theme.of(context).textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String label, double v) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Text(scoreText(v),
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 20, color: scoreColor(v))),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
