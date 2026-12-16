import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/interview_provider.dart';
import '../screens/result_screen.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import 'app_card.dart';
import 'state_views.dart';

/// Top bar of every interview screen: back arrow, "[Job] - [Type]", "Q 3/10",
/// red timer and a blue progress bar.
class InterviewTopBar extends StatefulWidget {
  final String title;
  final int current; // 1-based
  final int total;
  final VoidCallback onBack;

  const InterviewTopBar({
    super.key,
    required this.title,
    required this.current,
    required this.total,
    required this.onBack,
  });

  @override
  State<InterviewTopBar> createState() => _InterviewTopBarState();
}

class _InterviewTopBarState extends State<InterviewTopBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = context.read<InterviewProvider>().elapsedSec;
    final progress = widget.total == 0 ? 0.0 : widget.current / widget.total;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 0),
          child: Row(
            children: [
              IconButton(icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: context.headingColor)),
                    Text('Q ${widget.current}/${widget.total}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.timer, color: AppColors.danger, size: 18),
              const SizedBox(width: 4),
              Text(fmtDuration(elapsed),
                  style: const TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 400),
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 5,
                color: AppColors.primary,
                backgroundColor: context.appBorder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "AI Interviewer" card with a status dot.
class AiInterviewerCard extends StatelessWidget {
  final String status;
  final Color statusColor;
  final bool speaking;

  const AiInterviewerCard({
    super.key,
    required this.status,
    this.statusColor = AppColors.success,
    this.speaking = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const Icon(Icons.mic, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('AI Interviewer'),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (speaking) const _SpeakIcon(),
        ],
      ),
    );
  }
}

class _SpeakIcon extends StatefulWidget {
  const _SpeakIcon();

  @override
  State<_SpeakIcon> createState() => _SpeakIconState();
}

class _SpeakIconState extends State<_SpeakIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Icon(
        _c.value < 0.5 ? Icons.volume_down : Icons.volume_up,
        color: AppColors.primary,
        size: 26,
      ),
    );
  }
}

/// "Q3: question" in bold 20 with a small hint under it.
class QuestionBlock extends StatelessWidget {
  final int number;
  final String text;
  final String hint;

  const QuestionBlock({
    super.key,
    required this.number,
    required this.text,
    this.hint = 'Speak in 1-2 minutes, be confident',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Q$number: $text',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 20, height: 1.3, color: context.headingColor)),
        const SizedBox(height: 6),
        Text(hint, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Asks before leaving a running interview.
Future<bool> confirmLeaveInterview(BuildContext context) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Leave this interview?'),
      content: const Text('Your answers will be lost and this interview will still count.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Leave', style: TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  return r == true;
}

/// Shown after the last question: "AI is checking your answers..." then the Result.
class InterviewFinishView extends StatefulWidget {
  const InterviewFinishView({super.key});

  @override
  State<InterviewFinishView> createState() => _InterviewFinishViewState();
}

class _InterviewFinishViewState extends State<InterviewFinishView> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final prov = context.read<InterviewProvider>();
    setState(() => _failed = false);
    final ok = await prov.finish();
    if (!mounted) return;
    if (ok && prov.session != null) {
      Navigator.of(context).pushReplacement(
        AppRoute.fade(ResultScreen(session: prov.session!, report: prov.report, fresh: true)),
      );
    } else {
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_failed) {
      return const LoadingView(message: 'Checking your answers...');
    }
    final prov = context.read<InterviewProvider>();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ErrorView(
          message: '${prov.error ?? 'Could not check your answers.'}\nYour answers are safe. Try again when you are online.',
          onRetry: _run,
        ),
        TextButton(
          onPressed: () {
            prov.reset();
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
          child: const Text('Go Home'),
        ),
      ],
    );
  }
}
