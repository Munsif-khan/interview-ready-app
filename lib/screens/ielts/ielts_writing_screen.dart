import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/ielts_content.dart';
import '../../services/ai_feedback_service.dart';
import '../../utils/constants.dart';
import '../../utils/ielts_scoring.dart';
import '../../utils/section_style.dart';
import '../../utils/theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_button.dart';
import 'ielts_common.dart';

/// Writing practice: task, timer, live word count, then an estimated band for the four
/// official criteria and (when switched on in Firebase) optional AI examiner feedback.
class IeltsWritingScreen extends StatefulWidget {
  final WritingTask task;
  final bool save;

  const IeltsWritingScreen({super.key, required this.task, this.save = true});

  @override
  State<IeltsWritingScreen> createState() => _IeltsWritingScreenState();
}

class _IeltsWritingScreenState extends State<IeltsWritingScreen> {
  final TextEditingController _controller = TextEditingController();
  final Stopwatch _watch = Stopwatch()..start();
  Timer? _timer;
  late int _left;
  bool _submitted = false;
  WritingResult? _result;
  String? _ai;
  bool _aiLoading = false;
  bool _aiTried = false;

  @override
  void initState() {
    super.initState();
    _left = widget.task.minutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      if (_left > 0) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  int get _wordCount =>
      RegExp(r"[A-Za-z']+").allMatches(_controller.text).length;

  void _submit() {
    if (_wordCount < 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a little more first (at least 30 words).')),
      );
      return;
    }
    _timer?.cancel();
    _watch.stop();
    setState(() {
      _result = analyzeWriting(
        _controller.text,
        minWords: widget.task.minWords,
        isLetter: widget.task.isLetter,
      );
      _submitted = true;
    });
  }

  Future<void> _askAi() async {
    setState(() {
      _aiLoading = true;
      _aiTried = true;
    });
    final text = await AiFeedbackService.ieltsFeedback(
      skill: 'Writing Task ${widget.task.part}',
      task: '${widget.task.prompt}\n${widget.task.data}',
      answer: _controller.text,
    );
    if (!mounted) return;
    setState(() {
      _ai = text;
      _aiLoading = false;
    });
  }

  Future<void> _finish() async {
    final r = _result!;
    final result = IeltsResult(
      mode: 'writing',
      band: r.overall,
      parts: {
        'Task response': r.ta,
        'Coherence': r.cc,
        'Vocabulary': r.lr,
        'Grammar': r.gra,
      },
      feedback: '${widget.task.title}: ${r.words} words.',
      durationSec: _watch.elapsed.inSeconds,
    );
    if (widget.save) {
      await saveIeltsResult(context, result,
          testType: widget.task.track == 'general' ? 'general' : 'academic');
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    return PopScope(
      canPop: _submitted || _wordCount == 0,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Leave without submitting?'),
            content: const Text('Your writing will be lost.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Leave')),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Writing Task ${t.part}'),
          actions: [
            if (!_submitted)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(child: TimerChip(seconds: _left)),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            if (_submitted && _result != null) ..._resultWidgets(_result!),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(t.prompt,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
                  if (t.data.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.blueHighlight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Text(t.data,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text('Write at least ${t.minWords} words.',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!_submitted) ...[
              TextField(
                controller: _controller,
                minLines: 12,
                maxLines: 24,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Start writing here...'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _wordCount >= t.minWords ? Icons.check_circle : Icons.edit_note,
                    size: 18,
                    color: _wordCount >= t.minWords ? AppColors.success : AppColors.hint,
                  ),
                  const SizedBox(width: 6),
                  Text('$_wordCount words (minimum ${t.minWords})',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Tips for this task'),
                children: [
                  IconLines(
                      lines: t.tips,
                      icon: Icons.lightbulb_outline,
                      color: AppColors.warning),
                ],
              ),
              const SizedBox(height: 8),
              GradientButton(
                label: 'Submit for feedback',
                icon: Icons.send,
                onPressed: _submit,
              ),
            ] else ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your answer', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    SelectableText(_controller.text),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GradientButton(
                label: widget.save ? 'Save result and finish' : 'Continue',
                icon: Icons.arrow_forward,
                onPressed: _finish,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _resultWidgets(WritingResult r) => [
        BandCard(
          band: r.overall,
          caption: 'Automatic practice estimate (maximum 7.0). '
              'A teacher or the AI check below can judge ideas and grammar better.',
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Criteria', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              CriterionBar(label: 'Task Response / Achievement', band: r.ta),
              CriterionBar(label: 'Coherence & Cohesion', band: r.cc),
              CriterionBar(label: 'Lexical Resource', band: r.lr),
              CriterionBar(label: 'Grammatical Range & Accuracy', band: r.gra),
              const SizedBox(height: 6),
              Text('${r.words} words, ${r.sentences} sentences, ${r.paragraphs} paragraphs',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (r.good.isNotEmpty)
          AppCard(
            leftAccent: AppColors.success,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What you did well', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                IconLines(lines: r.good, icon: Icons.check_circle, color: AppColors.success),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (r.improve.isNotEmpty)
          AppCard(
            leftAccent: AppColors.orange,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How to improve', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                IconLines(lines: r.improve, icon: Icons.arrow_circle_up, color: AppColors.orange),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _aiCard(),
        const SizedBox(height: 12),
      ];

  Widget _aiCard() {
    return AppCard(
      leftAccent: SectionStyle.ielts,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: SectionStyle.ielts, size: 20),
              const SizedBox(width: 8),
              Text('AI examiner feedback (beta)',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          if (_ai != null)
            SelectableText(_ai!)
          else if (_aiLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            )
          else ...[
            Text(
              _aiTried
                  ? 'AI feedback is not available right now. In the Firebase console switch on Build > AI Logic (Gemini Developer API, free tier), then try again.'
                  : 'Get a detailed examiner-style report. Uses the free Gemini tier through Firebase.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _askAi,
              icon: const Icon(Icons.auto_awesome),
              label: Text(_aiTried ? 'Try again' : 'Get AI feedback'),
            ),
          ],
        ],
      ),
    );
  }
}
