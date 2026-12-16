import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/section_style.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_logo.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';

/// One-time step shown right after a NEW account is verified
/// (users/{uid}.accountTypeSet == false): "What would you like to prepare for?".
/// The choice is saved in Firestore by [AuthProvider.chooseAccountType]; the
/// Firestore rules allow it only once (afterwards only an upgrade to Both).
class AccountTypeScreen extends StatefulWidget {
  const AccountTypeScreen({super.key});

  @override
  State<AccountTypeScreen> createState() => _AccountTypeScreenState();
}

class _AccountTypeScreenState extends State<AccountTypeScreen> {
  /// null until the user makes an explicit choice (nothing is pre-selected).
  String? _type;
  bool _busy = false;

  Future<void> _continue() async {
    final type = _type;
    if (_busy || type == null) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().chooseAccountType(type);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) showAppSnack(context, err, error: true);
    // On success AuthGate moves on automatically to the chosen dashboard.
  }

  @override
  Widget build(BuildContext context) {
    final name = (context.watch<AuthProvider>().userModel?.name ?? '').trim();
    final first = name.isEmpty ? '' : name.split(' ').first;

    final job = _TypeCard(
      selected: _type == 'job',
      icon: Icons.work_rounded,
      color: AppColors.primary,
      title: 'Job Interview Preparation',
      subtitle: 'Practice HR and technical interviews for your dream job.',
      points: const [
        'Mock interviews (text, voice, live)',
        'Personal preparation plan until your interview date',
        'CV maker, question bank and job board',
      ],
      onTap: _busy ? null : () => setState(() => _type = 'job'),
    );
    final ielts = _TypeCard(
      selected: _type == 'ielts',
      icon: Icons.school_rounded,
      color: SectionStyle.ielts,
      title: 'IELTS Preparation',
      subtitle: 'Improve your English and reach your target band score.',
      points: const [
        'Reading and listening tests with band estimates',
        'Writing and speaking practice with timers',
        'Progress tracking toward your target band',
      ],
      onTap: _busy ? null : () => setState(() => _type = 'ielts'),
    );
    final both = _TypeCard(
      selected: _type == 'both',
      icon: Icons.layers_rounded,
      color: AppColors.orange,
      title: 'Both',
      subtitle: 'Job Interview and IELTS together in one app, with one tab for each.',
      points: const [
        'Full Job Interview dashboard',
        'Full IELTS dashboard',
        'Progress and history kept separate',
      ],
      onTap: _busy ? null : () => setState(() => _type = 'both'),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: FadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogoWidget(size: 64, showWordmark: false)),
                    const SizedBox(height: 18),
                    Text(
                      first.isEmpty ? 'Welcome!' : 'Welcome, $first!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'What would you like to prepare for?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your dashboard is built around this choice.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 22),
                    LayoutBuilder(builder: (context, c) {
                      // Three across on desktop, stacked on phones and small tablets.
                      if (c.maxWidth >= 860) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: job),
                              const SizedBox(width: 14),
                              Expanded(child: ielts),
                              const SizedBox(width: 14),
                              Expanded(child: both),
                            ],
                          ),
                        );
                      }
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(children: [
                            job,
                            const SizedBox(height: 14),
                            ielts,
                            const SizedBox(height: 14),
                            both,
                          ]),
                        ),
                      );
                    }),
                    const SizedBox(height: 22),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: GradientButton(
                          label: 'Continue',
                          icon: Icons.arrow_forward_rounded,
                          loading: _busy,
                          onPressed: _type == null ? null : _continue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final List<String> points;
  final VoidCallback? onTap;

  const _TypeCard({
    required this.selected,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.points,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = selected ? color : context.appBorder;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? color.o(context.isDark ? 0.16 : 0.06) : context.appCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: selected ? 2 : 1),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.o(0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: color, size: 26),
                      ),
                      const Spacer(),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                          key: ValueKey(selected),
                          color: selected ? color : AppColors.hint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: context.headingColor)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 10),
                  for (final p in points)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_rounded, size: 16, color: color),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(p, style: Theme.of(context).textTheme.bodySmall),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
