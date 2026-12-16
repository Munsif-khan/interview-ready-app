import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/ielts_content.dart';
import '../../services/tts_service.dart';
import '../../utils/constants.dart';
import '../../utils/ielts_scoring.dart';
import '../../utils/section_style.dart';
import '../../utils/theme.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_button.dart';
import 'ielts_common.dart';

/// Listening and Reading practice test with timer, automatic marking, estimated band
/// and a review of every question. Pops with an [IeltsResult] when the user finishes.
class IeltsQuizScreen extends StatefulWidget {
  final IeltsQuizTest test;
  final bool general; // General Training scoring table for Reading
  final bool save; // false inside a full mock (the mock saves one combined result)

  const IeltsQuizScreen({
    super.key,
    required this.test,
    this.general = false,
    this.save = true,
  });

  @override
  State<IeltsQuizScreen> createState() => _IeltsQuizScreenState();
}

class _IeltsQuizScreenState extends State<IeltsQuizScreen> {
  final TtsService _tts = TtsService();
  late final List<TextEditingController> _text;
  final Map<int, String> _picked = {};
  final Stopwatch _watch = Stopwatch()..start();
  Timer? _timer;
  late int _left;
  bool _submitted = false;
  bool _playing = false;
  int _plays = 0;
  int _correct = 0;
  double _band = 0;

  bool get _isListening => widget.test.skill == 'listening';

  @override
  void initState() {
    super.initState();
    _text = List.generate(widget.test.questions.length, (_) => TextEditingController());
    _left = widget.test.minutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      if (_left <= 1) {
        _submit(auto: true);
      } else {
        setState(() => _left--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tts.dispose();
    for (final c in _text) {
      c.dispose();
    }
    super.dispose();
  }

  String _answerOf(int i) {
    final q = widget.test.questions[i];
    return q.kind == QKind.text ? _text[i].text : (_picked[i] ?? '');
  }

  bool _isRight(int i) => answerMatches(_answerOf(i), widget.test.questions[i].answers);

  Future<void> _play() async {
    if (_playing) return;
    setState(() {
      _playing = true;
      _plays++;
    });
    await _tts.setRate(0.42);
    await _tts.speak(widget.test.body);
    if (mounted) setState(() => _playing = false);
  }

  Future<void> _stop() async {
    await _tts.stop();
    if (mounted) setState(() => _playing = false);
  }

  void _submit({bool auto = false}) {
    if (_submitted) return;
    _tts.stop();
    _timer?.cancel();
    _watch.stop();
    var correct = 0;
    for (var i = 0; i < widget.test.questions.length; i++) {
      if (_isRight(i)) correct++;
    }
    setState(() {
      _correct = correct;
      _band = rawToBand(
        skill: widget.test.skill,
        correct: correct,
        total: widget.test.questions.length,
        general: widget.general,
      );
      _submitted = true;
      _playing = false;
    });
    if (auto) showAppSnack(context, 'Time is up. Your answers were submitted.');
  }

  Future<void> _finish() async {
    final result = IeltsResult(
      mode: widget.test.skill,
      band: _band,
      parts: {'correct': _correct.toDouble(), 'total': widget.test.questions.length.toDouble()},
      feedback: '${widget.test.title}: $_correct of ${widget.test.questions.length} correct.',
      durationSec: _watch.elapsed.inSeconds,
    );
    if (widget.save) {
      await saveIeltsResult(context, result,
          testType: widget.general ? 'general' : 'academic');
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  Future<bool> _confirmLeave() async {
    if (_submitted) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave this test?'),
        content: const Text('Your answers will not be saved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Leave')),
        ],
      ),
    );
    return leave == true;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;
    return PopScope(
      canPop: _submitted,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmLeave();
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.title),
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
            if (_submitted) ..._resultHeader(),
            if (_isListening) _audioCard() else _passageCard(),
            const SizedBox(height: 14),
            for (var i = 0; i < t.questions.length; i++) ...[
              _questionCard(i),
              const SizedBox(height: 10),
            ],
            if (!_submitted)
              GradientButton(
                label: 'Submit answers',
                icon: Icons.check_circle_outline,
                onPressed: () => _submit(),
              )
            else
              GradientButton(
                label: widget.save ? 'Save result and finish' : 'Continue',
                icon: Icons.arrow_forward,
                onPressed: _finish,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _resultHeader() => [
        BandCard(
          band: _band,
          caption: '$_correct of ${widget.test.questions.length} correct. '
              'Scaled to a 40-question paper. This is a practice estimate.',
        ),
        const SizedBox(height: 14),
      ];

  Widget _audioCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.headphones, color: SectionStyle.ielts),
              const SizedBox(width: 8),
              Text('Recording', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Press play and listen carefully. In the real test you hear it once; here you can replay to practise.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SectionStyle.ielts,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  onPressed: _submitted ? null : (_playing ? _stop : _play),
                  icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                  label: Text(_playing ? 'Stop' : (_plays == 0 ? 'Play recording' : 'Play again')),
                ),
              ),
            ],
          ),
          if (_submitted) ...[
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Show transcript'),
              children: [Text(widget.test.body, style: Theme.of(context).textTheme.bodyMedium)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _passageCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.test.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(widget.test.subtitle, style: Theme.of(context).textTheme.bodySmall),
          const Divider(height: 24),
          Text(widget.test.body,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55)),
        ],
      ),
    );
  }

  Widget _questionCard(int i) {
    final q = widget.test.questions[i];
    final right = _submitted && _isRight(i);
    final wrong = _submitted && !right;
    return AppCard(
      borderColor: _submitted ? (right ? AppColors.success : AppColors.danger) : null,
      borderWidth: _submitted ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${i + 1}.  ',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: SectionStyle.ielts, fontSize: 15)),
              Expanded(
                child: Text(q.text,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.headingColor,
                        height: 1.35)),
              ),
              if (_submitted)
                Icon(right ? Icons.check_circle : Icons.cancel,
                    color: right ? AppColors.success : AppColors.danger, size: 22),
            ],
          ),
          const SizedBox(height: 10),
          if (q.kind == QKind.text)
            TextField(
              controller: _text[i],
              enabled: !_submitted,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'Type your answer'),
            )
          else
            for (final c in q.choices) _option(i, c),
          if (wrong || (_submitted && q.explain.isNotEmpty)) ...[
            const SizedBox(height: 8),
            if (wrong)
              Text('Correct answer: ${q.answers.first}',
                  style: const TextStyle(
                      color: AppColors.success, fontWeight: FontWeight.w600)),
            if (q.explain.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(q.explain, style: Theme.of(context).textTheme.bodySmall),
              ),
          ],
        ],
      ),
    );
  }

  Widget _option(int i, String label) {
    final selected = _picked[i] == label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _submitted ? null : () => setState(() => _picked[i] = label),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? SectionStyle.ielts.o(0.12) : context.appCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? SectionStyle.ielts : context.appBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 20, color: selected ? SectionStyle.ielts : AppColors.hint),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: TextStyle(color: context.headingColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
