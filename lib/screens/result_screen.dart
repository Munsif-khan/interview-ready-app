import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../models/ai_question.dart';
import '../models/interview_session.dart';
import '../providers/auth_provider.dart';
import '../providers/interview_provider.dart';
import '../services/ads_service.dart';
import '../utils/app_helpers.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/shell_nav.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../widgets/app_card.dart';
import '../widgets/charts.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';
import '../widgets/score_counter.dart';
import 'paywall_screen.dart';
import 'session_detail_screen.dart';

/// Result of one interview: animated score, skills, mistakes, better answer and graphs.
/// [report] is null when the screen is opened from History (only saved data is shown).
class ResultScreen extends StatefulWidget {
  final InterviewSession session;
  final InterviewReport? report;
  final bool fresh;

  const ResultScreen({super.key, required this.session, this.report, this.fresh = false});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _loadingHistory = true;
  String? _historyError;
  List<InterviewSession> _all = []; // newest first

  InterviewSession get s => widget.session;
  InterviewReport? get r => widget.report;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.fresh) {
        bumpData();
        final premium = context.read<AuthProvider>().userModel?.isPremium ?? false;
        if (!premium) context.read<AdsService>().showInterstitialAfterResult();
      }
      _loadHistory();
    });
  }

  Future<void> _loadHistory() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });
    try {
      final list = await auth.db.getInterviewSessions(auth.uid, limit: 30);
      final merged = [...list];
      if (s.id.isEmpty || !merged.any((e) => e.id == s.id)) merged.insert(0, s);
      merged.sort((a, b) => (b.timestamp ?? DateTime.now())
          .compareTo(a.timestamp ?? DateTime.now()));
      if (!mounted) return;
      setState(() {
        _all = merged;
        _loadingHistory = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _all = [s];
        _historyError = 'Could not load your progress graph. Check your internet.';
        _loadingHistory = false;
      });
    }
  }

  String get _encouragement {
    final text = r?.encouragement ?? '';
    if (text.isNotEmpty) return text;
    final o = s.overall;
    if (o >= 8) return 'Excellent work! You are ready to impress.';
    if (o >= 6) return 'Good job! A little more practice and you will shine.';
    if (o >= 4) return 'Nice try! Keep practising every day.';
    return 'Every expert started here. Practise again and you will improve.';
  }

  String _advance(String key, double score) {
    final fromReport = key == 'confidence'
        ? r?.confidenceAdvice
        : key == 'fluency'
            ? r?.fluencyAdvice
            : r?.knowledgeAdvice;
    if (fromReport != null && fromReport.isNotEmpty) return fromReport;
    if (score >= 7) return 'Strong. Keep this level.';
    if (score >= 5) return 'Good. A little more practice will help.';
    return 'Needs work. Practise this area again.';
  }

  void _share() {
    Share.share(
      'I scored ${scoreText(s.overall)}/10 in my ${s.job} interview practice at ${s.company} '
      'with Interview Ready! Speak. Practice. Get Hired.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<AuthProvider>().userModel?.isPremium ?? false;
    final overall = s.overall;

    return PopScope(
      canPop: !widget.fresh,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<InterviewProvider>().reset();
          goToTab(context, 0);
        }
      },
      child: Scaffold(
        appBar: widget.fresh
            ? null
            : AppBar(title: Text('${s.job} - ${ModeStyle.of(s.mode).label}')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              FadeSlideIn(child: _scoreCard(overall)),
              const SizedBox(height: 14),
              FadeSlideIn(delay: const Duration(milliseconds: 80), child: _skillCards()),
              const SizedBox(height: 14),
              FadeSlideIn(delay: const Duration(milliseconds: 160), child: _mistakesCard()),
              const SizedBox(height: 14),
              FadeSlideIn(delay: const Duration(milliseconds: 220), child: _betterCard()),
              if (!premium) ...[
                const SizedBox(height: 14),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 260),
                  child: AppCard(
                    color: context.violetHighlight,
                    onTap: () =>
                        Navigator.of(context).push(AppRoute.fade(const PaywallScreen())),
                    child: Row(
                      children: [
                        const CircleIcon(
                            icon: Icons.workspace_premium, color: AppColors.secondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Unlock detailed feedback with Premium',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, color: context.headingColor)),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.hint),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(context.tr('Your Progress Graph'),
                  style: Theme.of(context).textTheme.titleLarge),
              Text('See how you are improving', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              _progressSection(),
              const SizedBox(height: 20),
              Text(context.tr('Recent Interviews'),
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              _recentList(),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => goToTab(context, 3),
                child: Text(context.tr('View Full History')),
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: context.tr('Practice Again'),
                icon: Icons.replay,
                gradient: AppColors.orangeGradient,
                onPressed: () {
                  context.read<InterviewProvider>().reset();
                  goToTab(context, 1);
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  context.read<InterviewProvider>().reset();
                  goToTab(context, 0);
                },
                child: Text(context.tr('Go Home')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Score ----------------
  Widget _scoreCard(double overall) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.o(0.25), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Text(context.tr('Your Score'),
              style: TextStyle(color: Colors.white.o(0.85), fontSize: 15)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              AnimatedScoreText(
                value: overall,
                style: const TextStyle(
                    color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
              ),
              const Text(' / 10',
                  style: TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          StarRow(score10: overall),
          const SizedBox(height: 10),
          Text(_encouragement,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.o(0.92), fontSize: 14, height: 1.35)),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(160, 44),
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
              ),
              onPressed: _share,
              icon: const Icon(Icons.share, size: 20),
              label: Text(context.tr('Share Score')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillCards() {
    final conf = s.scores['confidence'] ?? 0;
    final flu = s.scores['fluency'] ?? 0;
    final know = s.scores['knowledge'] ?? 0;
    return Column(
      children: [
        _skill(context.tr('Confidence'), Icons.star, AppColors.success, conf,
            _advance('confidence', conf)),
        const SizedBox(height: 10),
        _skill(context.tr('English / Fluency'), Icons.language, AppColors.warning, flu,
            _advance('fluency', flu)),
        const SizedBox(height: 10),
        _skill(context.tr('Knowledge'), Icons.lightbulb, AppColors.primary, know,
            _advance('knowledge', know)),
      ],
    );
  }

  Widget _skill(String title, IconData icon, Color color, double score, String advice) {
    return AppCard(
      child: Row(
        children: [
          CircleIcon(icon: icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: context.headingColor)),
                    ),
                    AnimatedScoreText(
                      value: score,
                      suffix: '/10',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16, color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: (score / 10).clamp(0.0, 1.0)),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      color: color,
                      backgroundColor: context.appBorder,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(advice, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Mistakes and better answer ----------------
  Widget _mistakesCard() {
    final lines = <Widget>[];
    if (s.mode != 'text') {
      lines.add(_bullet(
        s.fillerCount == 0
            ? 'No filler words found. Great!'
            : 'Filler words used: ${s.fillerCount} (um, uh, like, you know...). Pause quietly instead.',
      ));
    }
    if (r != null) {
      for (final m in r!.mistakes) {
        lines.add(_bullet(m));
      }
      for (final f in r!.grammarFixes) {
        lines.add(_fix(f));
      }
    } else {
      for (final m in s.mistakes) {
        lines.add(_bullet(m));
      }
    }
    if (lines.isEmpty) lines.add(_bullet('No big mistakes found. Keep practising!'));

    return AppCard(
      leftAccent: AppColors.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
              const SizedBox(width: 8),
              Text(context.tr('Mistakes To Fix'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: context.headingColor)),
            ],
          ),
          const SizedBox(height: 8),
          ...lines,
        ],
      ),
    );
  }

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Icon(Icons.circle, size: 6, color: AppColors.hint),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      );

  Widget _fix(GrammarFix f) => Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.isDark ? AppColors.darkBg : AppColors.lightBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Before: ${f.before}',
                style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
            const SizedBox(height: 3),
            Text('After: ${f.after}',
                style: const TextStyle(color: AppColors.success, fontSize: 13.5)),
          ],
        ),
      );

  Widget _betterCard() {
    final answer = (r?.betterAnswer.isNotEmpty ?? false)
        ? r!.betterAnswer
        : (s.betterAnswers.isNotEmpty ? s.betterAnswers.first : '');
    final question = r?.betterQuestion ?? '';
    return AppCard(
      leftAccent: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 8),
              Text(context.tr('Better Answer'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: context.headingColor)),
            ],
          ),
          const SizedBox(height: 8),
          if (question.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(question,
                  style: TextStyle(fontWeight: FontWeight.w600, color: context.subColor)),
            ),
          Text(
            answer.isEmpty ? 'A model answer is not available for this interview.' : answer,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }

  // ---------------- Graphs ----------------
  Widget _progressSection() {
    if (_loadingHistory) {
      return const SizedBox(
          height: 160, child: Center(child: CircularProgressIndicator()));
    }
    final chrono = _all.reversed.toList();
    final values = chrono.map((e) => e.overall).toList();
    final labels =
        chrono.map((e) => fmtShortDate(e.timestamp ?? DateTime.now())).toList();

    final others = _all.where((e) => e.id.isEmpty || e.id != s.id).toList();
    double avg(String k) => others.isEmpty
        ? 0
        : others.map((e) => e.scores[k] ?? 0).reduce((a, b) => a + b) / others.length;

    final double? delta = others.isEmpty ? null : s.overall - others.first.overall;

    return Column(
      children: [
        if (_historyError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(_historyError!,
                      style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
                ),
                TextButton(onPressed: _loadHistory, child: Text(context.tr('Try Again'))),
              ],
            ),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    (delta ?? 0) >= 0 ? Icons.trending_up : Icons.trending_down,
                    color: (delta ?? 0) >= 0 ? AppColors.success : AppColors.danger,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      delta == null
                          ? 'This is your first score. Practise again to see your progress.'
                          : (delta >= 0
                              ? 'Up ${delta.toStringAsFixed(1)} points since your last interview'
                              : 'Down ${(-delta).toStringAsFixed(1)} points since your last interview'),
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          color: context.subColor),
                    ),
                  ),
                ],
              ),
              ProgressLineChart(values: values, labels: labels, height: 220),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Today vs Your Previous Average',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: context.headingColor)),
              const SizedBox(height: 10),
              CompareBarChart(
                labels: const ['Confidence', 'English', 'Knowledge'],
                today: [
                  s.scores['confidence'] ?? 0,
                  s.scores['fluency'] ?? 0,
                  s.scores['knowledge'] ?? 0,
                ],
                previous: [avg('confidence'), avg('fluency'), avg('knowledge')],
              ),
              if (others.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Finish more interviews to compare with your average.',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recentList() {
    if (_loadingHistory) return const SizedBox.shrink();
    final recent = _all.take(5).toList();
    if (recent.isEmpty) {
      return Text('No interviews yet.', style: Theme.of(context).textTheme.bodyMedium);
    }
    return Column(
      children: [
        for (int i = 0; i < recent.length; i++)
          FadeSlideIn(
            delay: Duration(milliseconds: 70 * i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _recentRow(recent[i], i + 1 < _all.length ? _all[i + 1] : null),
            ),
          ),
      ],
    );
  }

  Widget _recentRow(InterviewSession e, InterviewSession? before) {
    final style = ModeStyle.of(e.mode);
    final improved = before != null && e.overall > before.overall;
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(AppRoute.fade(SessionDetailScreen(session: e))),
      child: Row(
        children: [
          CircleIcon(icon: style.icon, color: style.color, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.job,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: context.headingColor)),
                Text('${fmtShortDate(e.timestamp ?? DateTime.now())}  |  ${style.label}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (improved)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.o(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Improved',
                  style: TextStyle(
                      color: AppColors.success, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          Text(scoreText(e.overall),
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 17, color: scoreColor(e.overall))),
          const Icon(Icons.chevron_right, color: AppColors.hint),
        ],
      ),
    );
  }
}
