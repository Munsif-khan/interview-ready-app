import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/interview_provider.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/permission_helper.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';
import '../widgets/interview_widgets.dart';
import '../widgets/mic_wave.dart';
import 'choose_mode_screen.dart';

/// Voice interview: AI reads the question, the user speaks, the transcript is shown.
/// Filler words (um, uh, like, you know, actually, basically) are counted.
class VoiceInterviewScreen extends StatefulWidget {
  const VoiceInterviewScreen({super.key});

  @override
  State<VoiceInterviewScreen> createState() => _VoiceInterviewScreenState();
}

class _VoiceInterviewScreenState extends State<VoiceInterviewScreen> {
  final TtsService _tts = TtsService();
  final SttService _stt = SttService();
  final ValueNotifier<double> _level = ValueNotifier<double>(0);
  final TextEditingController _typed = TextEditingController();

  bool _recording = false;
  bool _typing = false; // fallback when speech recognition is not available
  String _transcript = '';
  String? _message;

  @override
  void initState() {
    super.initState();
    _tts.speaking.addListener(_onSpeakingChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakQuestion());
  }

  @override
  void dispose() {
    _tts.speaking.removeListener(_onSpeakingChanged);
    _tts.dispose();
    _stt.dispose();
    _level.dispose();
    _typed.dispose();
    super.dispose();
  }

  void _onSpeakingChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _speakQuestion() async {
    final q = context.read<InterviewProvider>().current;
    if (q == null || _recording) return;
    await _tts.speak(q.question);
  }

  Future<void> _leave() async {
    final ok = await confirmLeaveInterview(context);
    if (!ok || !mounted) return;
    await _stt.cancel();
    await _tts.stop();
    if (!mounted) return;
    context.read<InterviewProvider>().reset();
    Navigator.of(context).pop();
  }

  Future<void> _toggleMic() async {
    if (_recording) {
      await _stopRecording();
      return;
    }
    if (_tts.speaking.value) await _tts.stop(); // microphone and speaker never run together
    if (!mounted) return;
    final allowed = await PermissionHelper.ensureMicrophone(context);
    if (!allowed) {
      if (mounted) {
        setState(() {
          _typing = true;
          _message = 'Microphone is off, so please type your answer.';
        });
      }
      return;
    }
    setState(() {
      _message = null;
      _transcript = '';
      _recording = true;
    });
    final started = await _stt.listen(
      onText: (t) {
        if (mounted) setState(() => _transcript = t);
      },
      onLevel: (l) => _level.value = l,
      noSpeechFor: const Duration(seconds: 10),
      onNoSpeech: () async {
        if (!mounted || !_recording) return;
        await _stopRecording();
        if (mounted) {
          setState(() => _message = 'We could not hear you. Tap the mic and try again.');
        }
      },
      onError: (e) {
        if (!mounted) return;
        final err = e.toLowerCase();
        if (err.contains('permission') || err.contains('not-allowed') || err.contains('audio')) {
          _stt.cancel();
          setState(() {
            _recording = false;
            _typing = true;
            _message = 'The microphone is not available, so please type your answer.';
          });
        } else if (err.contains('network')) {
          setState(() => _message =
              'Speech recognition needs internet on some phones. Check your connection.');
        }
      },
    );
    if (!started && mounted) {
      setState(() {
        _recording = false;
        _typing = true;
        _message =
            'Speech recognition is not available on this phone. Please type your answer.';
      });
    }
  }

  Future<void> _stopRecording() async {
    await _stt.stop();
    _level.value = 0;
    if (mounted) setState(() => _recording = false);
  }

  Future<void> _reRecord() async {
    await _stopRecording();
    if (mounted) {
      setState(() {
        _transcript = '';
        _typed.clear();
        _message = null;
      });
    }
  }

  String get _answerText => (_typing ? _typed.text : _transcript).trim();

  Future<void> _advance(String text) async {
    final prov = context.read<InterviewProvider>();
    await _stt.cancel();
    await _tts.stop();
    prov.saveAnswer(text);
    if (!mounted) return;
    if (prov.next()) {
      setState(() {
        _transcript = '';
        _typed.clear();
        _message = null;
        _recording = false;
      });
      _speakQuestion();
    } else {
      Navigator.of(context).pushReplacement(AppRoute.fade(const InterviewFinishScreen()));
    }
  }

  void _submit() {
    if (_answerText.isEmpty) {
      showAppSnack(context, 'Please speak your answer first, or tap Skip.', error: true);
      return;
    }
    _advance(_answerText);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InterviewProvider>();
    final q = prov.current;
    final profile = prov.profile;
    if (q == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final speaking = _tts.speaking.value;
    final status = speaking
        ? context.tr('AI is speaking...')
        : (_recording ? context.tr('Listening...') : 'Waiting for you');
    final statusColor =
        speaking ? AppColors.primary : (_recording ? AppColors.secondary : AppColors.success);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              InterviewTopBar(
                title: '${profile.jobCategory} - ${profile.interviewType}',
                current: prov.index + 1,
                total: prov.total,
                onBack: _leave,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    if (prov.offlineSet)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warning.o(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Offline: these are your last saved questions. AI checking needs internet at the end.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    AiInterviewerCard(status: status, statusColor: statusColor, speaking: speaking),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: KeyedSubtree(
                        key: ValueKey(prov.index),
                        child: FadeSlideIn(
                          child: QuestionBlock(number: prov.index + 1, text: q.question),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (!_typing) ...[
                      Center(
                        child: PulsingMic(
                          active: _recording,
                          onTap: speaking ? null : _toggleMic,
                          color: speaking ? AppColors.hint : AppColors.secondary,
                        ),
                      ),
                      Center(
                        child: Text(
                          _recording ? 'Listening... Tap to Stop' : context.tr('Tap to Speak'),
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: context.subColor),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LiveWaveform(level: _level, active: _recording),
                    ] else
                      TextField(
                        controller: _typed,
                        maxLines: 6,
                        minLines: 4,
                        maxLength: 500,
                        onChanged: (_) => setState(() {}),
                        decoration:
                            const InputDecoration(hintText: 'Type your answer here...'),
                      ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info, color: AppColors.warning, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(_message!,
                                  style: const TextStyle(
                                      color: AppColors.warning, fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                    if (!_typing && (_transcript.isNotEmpty || _recording)) ...[
                      const SizedBox(height: 12),
                      AppCard(
                        color: context.violetHighlight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('You said:',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: context.subColor)),
                            const SizedBox(height: 6),
                            Text(
                              _transcript.isEmpty ? '...' : _transcript,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            if (_transcript.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text('Filler words: ${countFillers(_transcript)}',
                                  style: const TextStyle(
                                      fontSize: 12.5, color: AppColors.warning)),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _reRecord,
                            child: Text(context.tr('Re-record')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GradientButton(
                            label: context.tr('Submit'),
                            gradient: AppColors.violetGradient,
                            onPressed: _submit,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: () => setState(() {
                          _typing = !_typing;
                          _message = null;
                        }),
                        child: Text(_typing ? 'Use my voice instead' : 'Type my answer instead'),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: context.appCard,
                  border: Border(top: BorderSide(color: context.appBorder)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton.icon(
                      onPressed: () => _advance(''),
                      icon: const Icon(Icons.skip_next),
                      label: Text(context.tr('Skip')),
                    ),
                    TextButton.icon(
                      onPressed: _recording ? null : () => _tts.speak(q.question),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Repeat'),
                    ),
                    TextButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(context.tr('Next')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
