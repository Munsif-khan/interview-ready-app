import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/ielts_content.dart';
import '../../services/ai_feedback_service.dart';
import '../../services/stt_service.dart';
import '../../utils/constants.dart';
import '../../utils/ielts_scoring.dart';
import '../../utils/permission_helper.dart';
import '../../utils/section_style.dart';
import '../../utils/theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_button.dart';
import 'ielts_common.dart';

enum _Phase { prep, speak, done }

/// Speaking practice for Part 1, 2 and 3. The answer is spoken (speech-to-text fills the
/// box) or typed. Part 2 has a one minute preparation timer and a two minute answer timer.
class IeltsSpeakingScreen extends StatefulWidget {
  final SpeakingSet set;
  final bool save;

  const IeltsSpeakingScreen({super.key, required this.set, this.save = true});

  @override
  State<IeltsSpeakingScreen> createState() => _IeltsSpeakingScreenState();
}

class _IeltsSpeakingScreenState extends State<IeltsSpeakingScreen> {
  final SttService _stt = SttService();
  final TextEditingController _controller = TextEditingController();
  final Stopwatch _watch = Stopwatch();
  Timer? _timer;
  _Phase _phase = _Phase.speak;
  int _prepLeft = 60;
  int _speakSec = 0;
  String _prefix = '';
  bool _spoke = false;
  SpeakingResult? _result;
  String? _ai;
  bool _aiLoading = false;
  bool _aiTried = false;

  bool get _isPart2 => widget.set.part == 2;
  int get _maxSeconds => _isPart2 ? 120 : 240;
  int get _targetWords {
    switch (widget.set.part) {
      case 1:
        return 30 * widget.set.questions.length;
      case 2:
        return 200;
      default:
        return 50 * widget.set.questions.length;
    }
  }

  @override
  void initState() {
    super.initState();
    if (_isPart2) {
      _phase = _Phase.prep;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _phase != _Phase.prep) return;
        if (_prepLeft <= 1) {
          _startSpeaking();
        } else {
          setState(() => _prepLeft--);
        }
      });
    } else {
      _startSpeaking();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stt.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _startSpeaking() {
    _timer?.cancel();
    _watch
      ..reset()
      ..start();
    setState(() {
      _phase = _Phase.speak;
      _speakSec = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _Phase.speak) return;
      if (_speakSec + 1 >= _maxSeconds) {
        setState(() => _speakSec = _maxSeconds);
        _finishSpeaking();
      } else {
        setState(() => _speakSec++);
      }
    });
  }

  Future<void> _toggleMic() async {
    if (_stt.isListening) {
      await _stt.stop();
      return;
    }
    final ok = await PermissionHelper.ensureMicrophone(context);
    if (!ok || !mounted) return;
    _prefix = _controller.text.trim();
    final started = await _stt.listen(
      onText: (t) {
        if (!mounted) return;
        setState(() {
          _spoke = true;
          _controller.text = _prefix.isEmpty ? t : '$_prefix $t';
          _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
        });
      },
      onLevel: (_) {},
      onError: (_) {},
    );
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Speech recognition is not available here. Please type your answer.'),
      ));
    }
  }

  Future<void> _finishSpeaking() async {
    if (_phase == _Phase.done) return;
    _timer?.cancel();
    await _stt.stop();
    _watch.stop();
    final text = _controller.text.trim();
    if (RegExp(r"[A-Za-z']+").allMatches(text).length < 8) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Say or type a longer answer first (at least 8 words).')),
      );
      // Let the user continue answering.
      _startSpeakingKeepTime();
      return;
    }
    if (!mounted) return;
    setState(() {
      _result = analyzeSpeaking(
        text,
        seconds: _speakSec == 0 ? _watch.elapsed.inSeconds : _speakSec,
        targetWords: _targetWords,
        spoke: _spoke,
      );
      _phase = _Phase.done;
    });
  }

  void _startSpeakingKeepTime() {
    _watch.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _Phase.speak) return;
      if (_speakSec + 1 >= _maxSeconds) {
        setState(() => _speakSec = _maxSeconds);
        _finishSpeaking();
      } else {
        setState(() => _speakSec++);
      }
    });
  }

  Future<void> _askAi() async {
    setState(() {
      _aiLoading = true;
      _aiTried = true;
    });
    final set = widget.set;
    final task = set.part == 2
        ? 'Part 2 cue card: ${set.cue} ${set.bullets.join('; ')}'
        : 'Part ${set.part} questions: ${set.questions.join(' | ')}';
    final text = await AiFeedbackService.ieltsFeedback(
      skill: 'Speaking Part ${set.part}',
      task: task,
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
      mode: 'speaking',
      band: r.overall,
      parts: {'Fluency': r.fc, 'Vocabulary': r.lr, 'Grammar': r.gra},
      feedback: 'Part ${widget.set.part}: ${widget.set.topic}, ${r.words} words.',
      durationSec: _watch.elapsed.inSeconds,
    );
    if (widget.save) {
      await saveIeltsResult(context, result, testType: 'academic');
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.set;
    return Scaffold(
      appBar: AppBar(title: Text('Speaking Part ${s.part}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (_phase == _Phase.done && _result != null) ..._resultWidgets(_result!),
          _promptCard(),
          const SizedBox(height: 12),
          if (_phase == _Phase.prep) _prepCard(),
          if (_phase == _Phase.speak) _speakCard(),
          if (_phase == _Phase.done) ...[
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
    );
  }

  Widget _promptCard() {
    final s = widget.set;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.topic, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_isPart2) ...[
            Text(s.cue,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: context.headingColor,
                    height: 1.4)),
            const SizedBox(height: 8),
            const Text('You should say:'),
            const SizedBox(height: 4),
            for (final b in s.bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(b)),
                  ],
                ),
              ),
          ] else
            for (var i = 0; i < s.questions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${i + 1}. ${s.questions[i]}',
                    style: TextStyle(color: context.headingColor, height: 1.4)),
              ),
        ],
      ),
    );
  }

  Widget _prepCard() {
    return AppCard(
      child: Column(
        children: [
          Text('Preparation time', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          TimerChip(seconds: _prepLeft),
          const SizedBox(height: 10),
          Text('Make quick notes in your head or on paper. Then speak for 1 to 2 minutes.',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _startSpeaking, child: const Text('I am ready, start speaking')),
        ],
      ),
    );
  }

  Widget _speakCard() {
    final left = _maxSeconds - _speakSec;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_isPart2 ? 'Speak for up to 2 minutes' : 'Answer each question in turn',
                  style: Theme.of(context).textTheme.titleMedium),
              TimerChip(seconds: left),
            ],
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<bool>(
            valueListenable: _stt.listening,
            builder: (context, on, _) => Center(
              child: GestureDetector(
                onTap: _toggleMic,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: on ? AppColors.danger : SectionStyle.ielts,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (on ? AppColors.danger : SectionStyle.ielts).o(0.35),
                        blurRadius: on ? 22 : 10,
                      ),
                    ],
                  ),
                  child: Icon(on ? Icons.stop : Icons.mic, color: Colors.white, size: 36),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: _stt.listening,
            builder: (context, on, _) => Text(
              on ? 'Listening... tap to stop' : 'Tap the microphone and speak, or type below',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: 'Your words appear here. You can edit them.',
            ),
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Finish and get feedback',
            icon: Icons.check,
            onPressed: _finishSpeaking,
          ),
        ],
      ),
    );
  }

  List<Widget> _resultWidgets(SpeakingResult r) => [
        BandCard(
          band: r.overall,
          caption: 'Automatic practice estimate from your transcript (maximum 7.0). '
              'Pronunciation is not measured; ask a teacher for that.',
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Criteria', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              CriterionBar(label: 'Fluency & Coherence', band: r.fc),
              CriterionBar(label: 'Lexical Resource', band: r.lr),
              CriterionBar(label: 'Grammatical Range & Accuracy', band: r.gra),
              const SizedBox(height: 6),
              Text(
                _spoke
                    ? '${r.words} words, about ${r.wpm.round()} words per minute, ${r.fillers} filler words'
                    : '${r.words} words (typed answer: speed is not scored)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
        AppCard(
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
        ),
        const SizedBox(height: 12),
      ];
}
