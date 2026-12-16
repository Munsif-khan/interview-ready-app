import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/interview_provider.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/permission_helper.dart';
import '../utils/theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/interview_widgets.dart';
import '../widgets/mic_wave.dart';
import 'choose_mode_screen.dart';
import 'text_interview_screen.dart';

class _Msg {
  final String text;
  final bool ai;
  const _Msg(this.text, this.ai);
}

enum _Phase { starting, speaking, listening, thinking, noSpeech, micDenied }

/// Real Conversation: hands-free loop.
/// AI speaks (microphone is OFF) -> microphone turns on -> user speaks ->
/// 2 seconds of silence (or the "Done Speaking" button) -> AI replies -> next question.
class RealConversationScreen extends StatefulWidget {
  const RealConversationScreen({super.key});

  @override
  State<RealConversationScreen> createState() => _RealConversationScreenState();
}

class _RealConversationScreenState extends State<RealConversationScreen> {
  final TtsService _tts = TtsService();
  final SttService _stt = SttService();
  final ValueNotifier<double> _level = ValueNotifier<double>(0);
  final ScrollController _scroll = ScrollController();
  final List<_Msg> _msgs = [];

  _Phase _phase = _Phase.starting;
  String _live = '';
  String _hint = '';
  int _run = 0; // every new step gets a new number, so old callbacks can be ignored
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  @override
  void dispose() {
    _alive = false;
    _run++;
    _stt.dispose();
    _tts.dispose();
    _level.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _valid(int token) => _alive && mounted && token == _run;

  void _setPhase(_Phase p) {
    if (mounted) setState(() => _phase = p);
  }

  void _addMsg(String text, bool ai) {
    if (!mounted) return;
    setState(() => _msgs.add(_Msg(text, ai)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _begin() async {
    final allowed = await PermissionHelper.ensureMicrophone(context);
    if (!mounted) return;
    if (!allowed) {
      _setPhase(_Phase.micDenied);
      return;
    }
    _askQuestion();
  }

  /// AI speaks the current question, then the microphone starts.
  Future<void> _askQuestion({bool addBubble = true}) async {
    final prov = context.read<InterviewProvider>();
    final q = prov.current;
    if (q == null) return;
    final token = ++_run;
    if (addBubble) _addMsg('Q${prov.index + 1}: ${q.question}', true);
    _setPhase(_Phase.speaking);
    await _tts.speak(q.question);
    if (!_valid(token)) return;
    await _listen(token);
  }

  Future<void> _listen(int token) async {
    if (!_valid(token)) return;
    setState(() {
      _live = '';
      _hint = '';
      _phase = _Phase.listening;
    });
    final started = await _stt.listen(
      silenceFor: const Duration(seconds: 2),
      noSpeechFor: const Duration(seconds: 12),
      onText: (t) {
        if (_valid(token) && mounted) setState(() => _live = t);
      },
      onLevel: (l) => _level.value = l,
      onSilence: () => _finishAnswer(token),
      onNoSpeech: () async {
        if (!_valid(token) || _phase != _Phase.listening) return;
        await _stt.stop();
        if (_valid(token)) {
          setState(() {
            _hint = 'I could not hear you.';
            _phase = _Phase.noSpeech;
          });
        }
      },
      onError: (e) {
        if (!_valid(token)) return;
        final err = e.toLowerCase();
        if (err.contains('permission')) {
          _setPhase(_Phase.micDenied);
        } else if (err.contains('network')) {
          if (mounted) {
            setState(() => _hint =
                'Network problem. Speech recognition may need internet on your phone.');
          }
        }
      },
    );
    if (!started && _valid(token)) {
      setState(() {
        _hint = 'Speech recognition is not available on this phone.';
        _phase = _Phase.noSpeech;
      });
    }
  }

  /// Called by silence detection or by the "Done Speaking" button.
  Future<void> _finishAnswer(int token) async {
    if (!_valid(token) || _phase != _Phase.listening) return;
    await _stt.stop();
    _level.value = 0;
    if (!_valid(token)) return;

    final text = _live.trim();
    if (text.isEmpty) {
      setState(() {
        _hint = 'I could not hear you.';
        _phase = _Phase.noSpeech;
      });
      return;
    }

    final prov = context.read<InterviewProvider>();
    _addMsg(text, false);
    prov.saveAnswer(text);
    setState(() {
      _live = '';
      _phase = _Phase.thinking;
    });

    final reply = await prov.aiComment(text);
    if (!_valid(token)) return;

    if (prov.isLast) {
      _addMsg('$reply Thank you. That was the last question.', true);
      _setPhase(_Phase.speaking);
      await _tts.speak('$reply Thank you. That was the last question.');
      if (!_valid(token)) return;
      _goFinish();
      return;
    }

    _addMsg(reply, true);
    _setPhase(_Phase.speaking);
    await _tts.speak(reply);
    if (!_valid(token)) return;
    prov.next();
    _askQuestion();
  }

  void _goFinish() {
    Navigator.of(context).pushReplacement(AppRoute.fade(const InterviewFinishScreen()));
  }

  Future<void> _skip() async {
    final token = ++_run;
    await _stt.cancel();
    await _tts.stop();
    _level.value = 0;
    if (!_valid(token)) return;
    final prov = context.read<InterviewProvider>();
    prov.saveAnswer('');
    _addMsg('(Question skipped)', false);
    if (prov.isLast) {
      _goFinish();
    } else {
      prov.next();
      _askQuestion();
    }
  }

  /// Continue the same interview by typing (no microphone needed).
  Future<void> _typeInstead() async {
    _run++;
    await _stt.cancel();
    await _tts.stop();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(AppRoute.fade(const TextInterviewScreen()));
  }

  Future<void> _leave() async {
    final ok = await confirmLeaveInterview(context);
    if (!ok || !mounted) return;
    _run++;
    await _stt.cancel();
    await _tts.stop();
    if (!mounted) return;
    context.read<InterviewProvider>().reset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InterviewProvider>();
    final profile = prov.profile;
    if (prov.current == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [AppColors.secondary.o(0.06), Colors.transparent],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                InterviewTopBar(
                  title: '${profile.jobCategory} - Real Conversation',
                  current: prov.index + 1,
                  total: prov.total,
                  onBack: _leave,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AiInterviewerCard(
                    status: _statusText(context),
                    statusColor: _statusColor(),
                    speaking: _phase == _Phase.speaking,
                  ),
                ),
                if (prov.offlineSet)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      'Offline: using your last saved questions.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: _msgs.length + (_live.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _msgs.length) {
                        return _bubble(_Msg(_live, false), faded: true);
                      }
                      return _bubble(_msgs[i]);
                    },
                  ),
                ),
                _controls(context),
                TextButton.icon(
                  onPressed: _typeInstead,
                  icon: const Icon(Icons.keyboard),
                  label: const Text('Type my answers instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusText(BuildContext context) {
    switch (_phase) {
      case _Phase.speaking:
        return context.tr('AI is speaking...');
      case _Phase.listening:
        return context.tr('Listening...');
      case _Phase.thinking:
        return context.tr('Thinking...');
      case _Phase.noSpeech:
        return 'No speech detected';
      case _Phase.micDenied:
        return 'Microphone is off';
      case _Phase.starting:
        return 'Getting ready...';
    }
  }

  Color _statusColor() {
    switch (_phase) {
      case _Phase.speaking:
        return AppColors.primary;
      case _Phase.listening:
        return AppColors.secondary;
      case _Phase.thinking:
        return AppColors.warning;
      case _Phase.noSpeech:
      case _Phase.micDenied:
        return AppColors.danger;
      case _Phase.starting:
        return AppColors.hint;
    }
  }

  Widget _bubble(_Msg m, {bool faded = false}) {
    final ai = m.ai;
    final maxW = MediaQuery.of(context).size.width * 0.78;
    return Align(
      alignment: ai ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 300),
        builder: (context, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 10), child: child),
        ),
        child: Container(
          constraints: BoxConstraints(maxWidth: maxW),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ai
                ? (context.isDark ? AppColors.darkBlueHi : const Color(0xFFDBEAFE))
                : AppColors.secondary.o(faded ? 0.6 : 1),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(ai ? 4 : 16),
              bottomRight: Radius.circular(ai ? 16 : 4),
            ),
          ),
          child: Text(
            m.text,
            style: TextStyle(
              fontSize: 15,
              height: 1.35,
              color: ai ? context.headingColor : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    final token = _run;
    Widget body;
    switch (_phase) {
      case _Phase.listening:
        body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LiveWaveform(level: _level, active: true, height: 40),
            const SizedBox(height: 8),
            Row(
              children: [
                const PulsingMic(active: true, size: 44),
                const SizedBox(width: 6),
                Expanded(
                  child: GradientButton(
                    label: context.tr('Done Speaking'),
                    icon: Icons.check,
                    gradient: AppColors.violetGradient,
                    onPressed: () => _finishAnswer(token),
                  ),
                ),
              ],
            ),
          ],
        );
        break;
      case _Phase.noSpeech:
        body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hint.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_hint, style: const TextStyle(color: AppColors.warning)),
              ),
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    label: 'Try Again',
                    icon: Icons.mic,
                    gradient: AppColors.violetGradient,
                    onPressed: () => _listen(++_run),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(onPressed: _skip, child: Text(context.tr('Skip'))),
                ),
              ],
            ),
          ],
        );
        break;
      case _Phase.micDenied:
        body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'The microphone is needed for Real Conversation. Please allow it to continue.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            GradientButton(
              label: context.tr('Allow'),
              icon: Icons.mic,
              gradient: AppColors.orangeGradient,
              onPressed: _begin,
            ),
          ],
        );
        break;
      case _Phase.speaking:
        body = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SpeakingIndicator(size: 28),
            const SizedBox(width: 8),
            Text(context.tr('AI is speaking...'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 12),
            TextButton(onPressed: _skip, child: Text(context.tr('Skip'))),
          ],
        );
        break;
      case _Phase.thinking:
        body = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
                width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)),
            const SizedBox(width: 10),
            Text(context.tr('Thinking...'), style: Theme.of(context).textTheme.titleMedium),
          ],
        );
        break;
      case _Phase.starting:
        body = const SizedBox(height: 24);
        break;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: context.appCard,
        border: Border(top: BorderSide(color: context.appBorder)),
      ),
      child: body,
    );
  }
}
