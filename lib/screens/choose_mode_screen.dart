import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/auth_provider.dart';
import '../providers/interview_provider.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../utils/app_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';
import '../widgets/interview_widgets.dart';
import '../widgets/limit_sheet.dart';
import '../widgets/state_views.dart';
import 'real_conversation_screen.dart';
import 'text_interview_screen.dart';
import 'voice_interview_screen.dart';

/// "Choose How You Want To Practice" - text, voice or real conversation.
class ChooseModeScreen extends StatefulWidget {
  const ChooseModeScreen({super.key});

  @override
  State<ChooseModeScreen> createState() => _ChooseModeScreenState();
}

class _ChooseModeScreenState extends State<ChooseModeScreen> {
  bool _starting = false;

  Future<void> _start(String mode) async {
    if (_starting) return;
    final auth = context.read<AuthProvider>();
    final prov = context.read<InterviewProvider>();
    final profile = auth.profile;
    final user = auth.userModel;
    if (profile == null || user == null) {
      showAppSnack(context, 'Please set up your interview first.', error: true);
      return;
    }

    // The microphone is requested only when the user taps to speak, never here.

    // Free interview used? offer ad / credit / premium.
    final check = await prov.checkCanStart(user);
    if (!mounted) return;
    if (check == StartCheck.blocked) {
      final ok = await showOutOfInterviewsSheet(context);
      if (!ok || !mounted) return;
      await auth.refreshUser();
      if (!mounted) return;
    }

    setState(() => _starting = true);
    final started = await prov.start(uid: auth.uid, profile: profile, mode: mode);
    if (!mounted) return;
    setState(() => _starting = false);

    if (!started) {
      if (prov.errorCode == 'limit') {
        final ok = await showOutOfInterviewsSheet(context);
        if (ok && mounted) {
          await auth.refreshUser();
          if (mounted) _start(mode);
        }
      } else {
        showAppSnack(context, prov.error ?? 'Could not start. Please try again.', error: true);
      }
      return;
    }

    await auth.refreshUser();
    if (!mounted) return;
    if (prov.offlineSet) {
      showAppSnack(context, 'You are offline. Using your last saved questions.');
    }
    final Widget page = mode == 'voice'
        ? const VoiceInterviewScreen()
        : (mode == 'real' ? const RealConversationScreen() : const TextInterviewScreen());
    Navigator.of(context).push(AppRoute.fade(page));
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    final typeLabel = AppConstants.interviewTypes[profile?.interviewType] ?? '';

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: profile == null
                ? EmptyView(
                    icon: Icons.assignment_ind,
                    title: 'No interview saved',
                    message: 'Save your interview details in Profile first.',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      FadeSlideIn(
                        child: Text(context.tr('Choose How You Want To Practice'),
                            style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      const SizedBox(height: 8),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info, color: AppColors.info, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'All questions based on: ${profile.jobCategory} - ${profile.company} - $typeLabel',
                                style: const TextStyle(
                                    color: AppColors.info,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 120),
                        child: _ModeCard(
                          icon: Icons.keyboard,
                          color: const Color(0xFF2563EB),
                          title: 'Text Interview',
                          body:
                              'Type your answers. No microphone needed. Best for beginners.',
                          meta: '10 Questions - 15 min - Easy',
                          button: context.tr('Start Text'),
                          gradient: AppColors.blueGradient,
                          onTap: () => _start('text'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 180),
                        child: _ModeCard(
                          icon: Icons.mic,
                          color: AppColors.secondary,
                          title: 'Voice Interview',
                          body:
                              'Speak your answers, or switch to typing at any time. Filler words like ummm are counted.',
                          meta: '10 Questions - 15 min - Medium',
                          button: context.tr('Start Voice'),
                          gradient: AppColors.violetGradient,
                          onTap: () => _start('voice'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 240),
                        child: _ModeCard(
                          icon: Icons.chat,
                          color: AppColors.orange,
                          title: 'Real Conversation',
                          body:
                              'The app reads each question aloud, you speak your answer, then it moves to the next one.',
                          meta: '10 Questions - 20 min - Real',
                          button: context.tr('Start Live'),
                          gradient: AppColors.orangeGradient,
                          highlighted: true,
                          onTap: () => _start('real'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 300),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.blueHighlight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lightbulb, color: AppColors.info),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tip: Start with Text, then Voice, then Real Conversation for best result.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (_starting)
            Positioned.fill(
              child: Container(
                color: Colors.black.o(0.45),
                child: const Center(
                  child: Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16))),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Preparing your questions...'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String meta;
  final String button;
  final Gradient gradient;
  final bool highlighted;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.meta,
    required this.button,
    required this.gradient,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppCard(
          borderColor: highlighted ? AppColors.orange : null,
          borderWidth: highlighted ? 2 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleIcon(icon: icon, color: color, size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: context.headingColor)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(body, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(meta,
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13, color: color)),
              const SizedBox(height: 12),
              GradientButton(label: button, gradient: gradient, onPressed: onTap),
            ],
          ),
        ),
        if (highlighted)
          Positioned(
            top: -10,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: AppColors.orangeGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(context.tr('Most Real'),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
      ],
    );
  }
}

/// Page shown after the last question: "AI is checking your answers..." then Result.
class InterviewFinishScreen extends StatelessWidget {
  const InterviewFinishScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: Scaffold(body: SafeArea(child: InterviewFinishView())),
    );
  }
}
