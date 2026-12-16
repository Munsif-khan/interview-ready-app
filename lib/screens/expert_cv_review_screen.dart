import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cv_review.dart';
import '../providers/auth_provider.dart';
import '../services/ai_feedback_service.dart';
import '../utils/constants.dart';
import '../utils/cv_analyzer.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_button.dart';
import 'cv_maker_screen.dart';

/// Expert CV Review.
/// Tab 1 - Instant CV check: free, built-in checklist and score (works on the Spark plan).
/// Tab 2 - Expert reviews: human reviews done after a paid purchase (needs the paid
///         backend, so on the free plan this tab explains that and lists any past reviews).
class ExpertCvReviewScreen extends StatelessWidget {
  const ExpertCvReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Expert CV Review'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Instant check'),
              Tab(text: 'Expert reviews'),
            ],
          ),
        ),
        body: const TabBarView(children: [_InstantCheck(), _ExpertReviews()]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Instant check
class _InstantCheck extends StatefulWidget {
  const _InstantCheck();

  @override
  State<_InstantCheck> createState() => _InstantCheckState();
}

class _InstantCheckState extends State<_InstantCheck>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _text = TextEditingController();
  CvAnalysis? _analysis;
  bool _loadingCv = false;
  String? _ai;
  bool _aiLoading = false;
  bool _aiTried = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _useMyCv() async {
    final auth = context.read<AuthProvider>();
    setState(() => _loadingCv = true);
    try {
      final cv = await auth.db.getCv(auth.uid).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (cv == null) {
        showAppSnack(context, 'You have not saved a CV yet. Build one in My CV first.',
            error: true);
      } else {
        _text.text = cvToText(cv);
        _check();
      }
    } catch (_) {
      if (mounted) showAppSnack(context, 'Could not load your CV. Check your internet.', error: true);
    }
    if (mounted) setState(() => _loadingCv = false);
  }

  void _check() {
    if (RegExp(r"[A-Za-z']+").allMatches(_text.text).length < 40) {
      showAppSnack(context, 'Paste or load your CV first (at least 40 words).', error: true);
      return;
    }
    setState(() {
      _analysis = analyzeCv(_text.text);
      _ai = null;
      _aiTried = false;
    });
  }

  Future<void> _askAi() async {
    setState(() {
      _aiLoading = true;
      _aiTried = true;
    });
    final r = await AiFeedbackService.cvFeedback(_text.text);
    if (!mounted) return;
    setState(() {
      _ai = r;
      _aiLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final a = _analysis;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Check your CV in seconds', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'Load the CV you built in the app, or paste any CV text. You get a score and a list of fixes.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadingCv ? null : _useMyCv,
                icon: _loadingCv
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.description_outlined),
                label: const Text('Use my saved CV'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _text,
                minLines: 6,
                maxLines: 14,
                decoration: const InputDecoration(hintText: 'Or paste your CV text here...'),
              ),
              const SizedBox(height: 12),
              GradientButton(label: 'Check my CV', icon: Icons.fact_check, onPressed: _check),
            ],
          ),
        ),
        if (a != null) ...[
          const SizedBox(height: 14),
          _scoreCard(a),
          const SizedBox(height: 14),
          _checksCard(a),
          const SizedBox(height: 14),
          _aiCard(),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CvMakerScreen())),
            icon: const Icon(Icons.edit_document),
            label: const Text('Improve it in My CV'),
          ),
        ],
      ],
    );
  }

  Widget _scoreCard(CvAnalysis a) {
    final color = a.score >= 80
        ? AppColors.success
        : (a.score >= 60 ? AppColors.warning : AppColors.danger);
    return AppCard(
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: a.score / 100,
                    strokeWidth: 9,
                    backgroundColor: context.appBorder,
                    color: color,
                  ),
                ),
                Text('${a.score}',
                    style: TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold, color: context.headingColor)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.level,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 4),
                Text('${a.words} words. Automatic checklist score out of 100.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _checksCard(CvAnalysis a) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Checklist', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final c in a.checks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    c.ok ? Icons.check_circle : (c.points > 0 ? Icons.error_outline : Icons.cancel),
                    size: 20,
                    color: c.ok
                        ? AppColors.success
                        : (c.points > 0 ? AppColors.warning : AppColors.danger),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${c.label}  (${c.points}/${c.max})',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: context.headingColor)),
                        if (!c.ok)
                          Text(c.advice, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _aiCard() {
    return AppCard(
      leftAccent: AppColors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.secondary, size: 20),
              const SizedBox(width: 8),
              Text('AI recruiter feedback (beta)',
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
                  : 'Get specific fixes and a rewritten summary. Uses the free Gemini tier through Firebase.',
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

// -------------------------------------------------------------- Expert reviews
class _ExpertReviews extends StatelessWidget {
  const _ExpertReviews();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        AppCard(
          color: context.violetHighlight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.workspace_premium, color: AppColors.secondary),
                  const SizedBox(width: 8),
                  Text('Review by a human expert',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'A career expert reads your CV and sends written notes, a score and an improved version. '
                'This paid service is not open on the free plan yet. Use the Instant check tab meanwhile; '
                'it is free and works right now.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Your reviews', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (auth.uid.isEmpty)
          const Text('Sign in to see your reviews.')
        else
          StreamBuilder<List<CvReview>>(
            stream: auth.db.reviewsStream(auth.uid),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text('Your reviews could not be loaded right now.',
                    style: Theme.of(context).textTheme.bodySmall);
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return AppCard(
                  child: Column(
                    children: [
                      const Icon(Icons.inbox_outlined, size: 40, color: AppColors.hint),
                      const SizedBox(height: 8),
                      Text('No expert reviews yet',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final r in list) _ReviewTile(review: r),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final CvReview review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final done = review.status == 'done';
    final statusColor = done ? AppColors.success : AppColors.warning;
    final label = done ? 'Finished' : (review.status == 'in_review' ? 'In review' : 'Paid');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(review.planType == 'express' ? 'Express review' : 'Standard review',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.o(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: statusColor, fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              ],
            ),
            if (done) ...[
              const SizedBox(height: 8),
              Text('Score: ${review.score}/100',
                  style: TextStyle(fontWeight: FontWeight.bold, color: context.headingColor)),
              if (review.expertNotes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(review.expertNotes),
              ],
              const SizedBox(height: 8),
              if (review.rating == 0)
                Row(
                  children: [
                    const Text('Rate this review: '),
                    for (var i = 1; i <= 5; i++)
                      InkWell(
                        onTap: () async {
                          try {
                            await context.read<AuthProvider>().db.rateReview(review.id, i);
                            if (context.mounted) showAppSnack(context, 'Thank you for rating.');
                          } catch (_) {
                            if (context.mounted) {
                              showAppSnack(context, 'Could not save your rating.', error: true);
                            }
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(Icons.star_border, color: AppColors.warning),
                        ),
                      ),
                  ],
                )
              else
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(i <= review.rating ? Icons.star : Icons.star_border,
                          color: AppColors.warning, size: 20),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
