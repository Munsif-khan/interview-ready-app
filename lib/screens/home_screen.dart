import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/interview_profile.dart';
import '../models/interview_session.dart';
import '../models/job_post.dart';
import '../models/prep_plan.dart';
import '../providers/auth_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_helpers.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/shell_nav.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../widgets/app_card.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/credits_badge.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/score_counter.dart';
import '../widgets/state_views.dart';
import 'cv_maker_screen.dart';
import 'expert_cv_review_screen.dart';
import 'jobs_screen.dart';
import 'prep_plan_screen.dart';
import 'questions_bank_screen.dart';
import 'referral_screen.dart';

/// Home: next interview, today's plan, IELTS, score, quick actions and earning cards.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  PrepPlan? _plan;
  List<InterviewSession> _sessions = [];
  List<JobPost> _jobs = [];
  int _pendingReminders = 0;

  @override
  void initState() {
    super.initState();
    dataVersion.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    dataVersion.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.uid.isEmpty) return;
    final profile = auth.profile;
    setState(() {
      _error = null;
      if (_plan == null && _sessions.isEmpty) _loading = true;
    });
    try {
      final results = await Future.wait<dynamic>([
        auth.db.getPrepPlan(auth.uid),
        auth.db.getInterviewSessions(auth.uid, limit: 10),
      ]);
      List<JobPost> jobs = [];
      try {
        final all = await auth.db.getJobs(limit: 60);
        final country = (auth.userModel?.country ?? '').toLowerCase();
        final cat = (profile?.jobCategory ?? '').toLowerCase();
        jobs = all.where((j) {
          final catOk = cat.isEmpty || j.category.toLowerCase() == cat;
          final countryOk = country.isEmpty ||
              j.country.isEmpty ||
              j.country.toLowerCase() == country ||
              (j.country.length > 2 && j.country.toLowerCase().startsWith(country));
          return catOk && countryOk;
        }).take(5).toList();
      } catch (_) {
        // The job strip is optional; ignore errors.
      }
      int pending = 0;
      try {
        pending = (await NotificationService.instance.pending()).length;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _plan = results[0] as PrepPlan?;
        _sessions = results[1] as List<InterviewSession>;
        _jobs = jobs;
        _pendingReminders = pending;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your home screen. Please check your internet and try again.';
      });
    }
  }

  void _openBell() async {
    List<dynamic> pending = [];
    try {
      pending = await NotificationService.instance.pending();
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.appBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reminders', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 10),
              if (pending.isEmpty)
                const Text('No reminders are scheduled. Turn on notifications in Settings.')
              else
                for (final p in pending)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleIcon(
                        icon: Icons.notifications_active, color: AppColors.orange, size: 38),
                    title: Text(p.title ?? 'Reminder'),
                    subtitle: Text(p.body ?? ''),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final name = (profile?.name.isNotEmpty ?? false)
        ? profile!.name.split(' ').first
        : (auth.userModel?.name.split(' ').first ?? '');

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _buildBody(auth, profile, name),
              ),
            ),
            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AuthProvider auth, InterviewProfile? profile, String name) {
    if (_loading) return const _Scrollable(child: LoadingView(message: 'Loading...'));
    if (_error != null) {
      return _Scrollable(child: ErrorView(message: _error!, onRetry: _load));
    }
    if (profile == null) {
      return _Scrollable(
        child: EmptyView(
          icon: Icons.assignment_ind,
          title: 'Set up your interview',
          message: 'Tell us about your interview so AI can ask only related questions.',
          actionLabel: 'Go to My Interview',
          onAction: () => goToTab(context, 4),
        ),
      );
    }

    final days = profile.daysLeft;
    final sub = days > 0
        ? context.tr('Your interview is in {n} days', {'n': '$days'})
        : (days == 0
            ? context.tr('Your interview is today')
            : 'Your interview date has passed. Update it in My Interview.');

    final children = <Widget>[
      _header(auth, name, sub),
      const SizedBox(height: 14),
      _nextInterviewCard(profile),
      const SizedBox(height: 14),
      _todayCard(),
      const SizedBox(height: 12),
      // IELTS card only for accounts that have IELTS (IELTS or Both), never for Job-only.
      if (auth.hasIelts) ...[
        _ieltsCard(),
        const SizedBox(height: 12),
      ],
      _scoreCard(),
      const SizedBox(height: 16),
      Text(context.tr('Quick Actions'), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      _quickActions(),
      const SizedBox(height: 16),
      _earnCard(
        icon: Icons.card_giftcard,
        color: AppColors.orange,
        title: context.tr('Invite Friends, Get Free Interviews'),
        subtitle: 'You and your friend both get 1 free interview.',
        onTap: () => Navigator.of(context).push(AppRoute.fade(const ReferralScreen())),
      ),
      const SizedBox(height: 12),
      _jobsStrip(),
      const SizedBox(height: 12),
      _earnCard(
        icon: Icons.rate_review,
        color: AppColors.secondary,
        title: context.tr('Get Your CV Reviewed by an Expert'),
        subtitle: 'Written feedback, score and a better summary.',
        onTap: () => Navigator.of(context).push(AppRoute.fade(const ExpertCvReviewScreen())),
      ),
      const SizedBox(height: 16),
    ];

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: children.length,
      itemBuilder: (context, i) => FadeSlideIn(
        delay: Duration(milliseconds: 60 * (i > 8 ? 8 : i)),
        child: children[i],
      ),
    );
  }

  Widget _header(AuthProvider auth, String name, String sub) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Hello, {name}', {'name': name}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const CreditsBadge(),
        const SizedBox(width: 6),
        IconButton(
          onPressed: _openBell,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.notifications, color: context.accent, size: 28),
              if (_pendingReminders > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                        color: AppColors.danger, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => shellTab.value = 4,
          child: CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.primary,
            child: Text(firstLetter(name),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _nextInterviewCard(InterviewProfile p) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.o(0.25), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Next Interview'),
                    style: TextStyle(color: Colors.white.o(0.85), fontSize: 13)),
                const SizedBox(height: 4),
                Text('${p.company} - ${p.jobCategory}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('${fmtDate(p.interviewDate)}  |  ${fmtTime24(p.interviewTime)}',
                    style: TextStyle(color: Colors.white.o(0.9), fontSize: 13)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(110, 38),
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    onPressed: () =>
                        Navigator.of(context).push(AppRoute.fade(const PrepPlanScreen())),
                    child: Text(context.tr('View Plan')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: Colors.white.o(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.calendar_month, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _todayCard() {
    final today = _plan?.today;
    return AppCard(
      child: Row(
        children: [
          const CircleIcon(icon: Icons.checklist, color: AppColors.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr("Today's Plan"),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Text(
                  today == null
                      ? 'No task for today. You can still practise any time.'
                      : today.task,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 38,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(84, 38),
                backgroundColor: AppColors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () => shellTab.value = 1,
              child: Text(context.tr('Start Now')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ieltsCard() {
    return AppCard(
      child: Row(
        children: [
          const CircleIcon(icon: Icons.mic, color: AppColors.success),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('IELTS 4-Module Prep & 1-Day Mock',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Text('Listening, Reading, Writing, Speaking',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 38,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(84, 38),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () => shellTab.value = 2,
              child: Text(context.tr('Open IELTS')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreCard() {
    final last = _sessions.isNotEmpty ? _sessions.first : null;
    final prev = _sessions.length > 1 ? _sessions[1] : null;
    final delta = (last != null && prev != null) ? last.overall - prev.overall : null;

    String message;
    if (last == null) {
      message = 'No interviews yet. Start your first practice today!';
    } else if (delta == null) {
      message = 'Great start! Practice again to see your improvement.';
    } else if (delta > 0) {
      message = 'Well done! You are improving. Keep going!';
    } else if (delta < 0) {
      message = 'Do not worry. Practice again and your score will go up.';
    } else {
      message = 'Your score is steady. Try a harder mode next.';
    }

    return AppCard(
      onTap: () => shellTab.value = 3,
      child: Row(
        children: [
          const CircleIcon(icon: Icons.show_chart, color: AppColors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('My Score'),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Text(message, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          if (last != null) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${shortScore(last.overall)}/10',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: scoreColor(last.overall))),
                if (delta != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        delta >= 0 ? Icons.trending_up : Icons.trending_down,
                        size: 16,
                        color: delta >= 0 ? AppColors.success : AppColors.danger,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: delta >= 0 ? AppColors.success : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _quickActions() {
    Widget tile(IconData icon, Color color, String title, String sub, VoidCallback onTap) {
      return Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          onTap: onTap,
          child: Column(
            children: [
              CircleIcon(icon: icon, color: color, size: 42),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: context.headingColor)),
              Text(sub,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.hint)),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        tile(Icons.description, AppColors.primary, context.tr('Make CV'), 'CV Maker',
            () => Navigator.of(context).push(AppRoute.fade(const CvMakerScreen()))),
        const SizedBox(width: 10),
        tile(Icons.quiz, AppColors.secondary, 'Questions Bank', '100 Qs',
            () => Navigator.of(context).push(AppRoute.fade(const QuestionsBankScreen()))),
        const SizedBox(width: 10),
        tile(Icons.history, AppColors.success, 'History', context.tr('View History'),
            () => shellTab.value = 3),
      ],
    );
  }

  Widget _earnCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      color: context.orangeHighlight.withAlpha(context.isDark ? 255 : 140),
      child: Row(
        children: [
          CircleIcon(icon: icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.hint),
        ],
      ),
    );
  }

  Widget _jobsStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.tr('Top Jobs For You'),
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(AppRoute.fade(const JobsScreen())),
              child: const Text('See all'),
            ),
          ],
        ),
        if (_jobs.isEmpty)
          AppCard(
            onTap: () => Navigator.of(context).push(AppRoute.fade(const JobsScreen())),
            child: Row(
              children: [
                const CircleIcon(icon: Icons.work, color: AppColors.info),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('No matching jobs yet. Open the job board to browse all jobs.',
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _jobs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final j = _jobs[i];
                return SizedBox(
                  width: 230,
                  child: AppCard(
                    onTap: () =>
                        Navigator.of(context).push(AppRoute.fade(const JobsScreen())),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(j.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: context.headingColor)),
                            ),
                            if (j.isSponsored)
                              const Icon(Icons.star, color: AppColors.orange, size: 16),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(j.company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium),
                        const Spacer(),
                        Text('${j.city}${j.city.isNotEmpty && j.salary.isNotEmpty ? ' | ' : ''}${j.salary}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Lets a state view (loading, error, empty) be pulled to refresh.
class _Scrollable extends StatelessWidget {
  final Widget child;
  const _Scrollable({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(height: c.maxHeight, child: child),
      ),
    );
  }
}
