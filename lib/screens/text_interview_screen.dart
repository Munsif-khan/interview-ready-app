import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/interview_provider.dart';
import '../services/tts_service.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';
import '../widgets/interview_widgets.dart';
import 'choose_mode_screen.dart';

/// Text interview: read the question, type the answer, AI checks it at the end.
class TextInterviewScreen extends StatefulWidget {
  const TextInterviewScreen({super.key});

  @override
  State<TextInterviewScreen> createState() => _TextInterviewScreenState();
}

class _TextInterviewScreenState extends State<TextInterviewScreen> {
  final TextEditingController _controller = TextEditingController();
  final TtsService _tts = TtsService();

  @override
  void initState() {
    super.initState();
    final prov = context.read<InterviewProvider>();
    if (prov.index < prov.answers.length) _controller.text = prov.answers[prov.index];
  }

  @override
  void dispose() {
    _controller.dispose();
    _tts.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final ok = await confirmLeaveInterview(context);
    if (!ok || !mounted) return;
    context.read<InterviewProvider>().reset();
    Navigator.of(context).pop();
  }

  /// Saves [text] and moves to the next question, or to the final check.
  void _advance(String text) {
    final prov = context.read<InterviewProvider>();
    prov.saveAnswer(text);
    _tts.stop();
    if (prov.next()) {
      setState(() => _controller.text = prov.answers[prov.index]);
    } else {
      Navigator.of(context).pushReplacement(AppRoute.fade(const InterviewFinishScreen()));
    }
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      showAppSnack(context, 'Please type your answer, or tap Skip.', error: true);
      return;
    }
    _advance(text);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InterviewProvider>();
    final q = prov.current;
    final profile = prov.profile;

    if (q == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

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
                    AiInterviewerCard(status: 'Your turn to answer'),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: KeyedSubtree(
                        key: ValueKey(prov.index),
                        child: FadeSlideIn(
                          child: QuestionBlock(
                            number: prov.index + 1,
                            text: q.question,
                            hint: q.tip.isNotEmpty
                                ? q.tip
                                : 'Answer in 3 to 5 clear sentences, be confident',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _controller,
                      maxLines: 7,
                      minLines: 5,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'Type your answer here...'),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: context.tr('Submit Answer'),
                      icon: Icons.send,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _advance(''),
                      child: Text(context.tr('Skip')),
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
                      onPressed: () => _tts.speak(q.question),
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
