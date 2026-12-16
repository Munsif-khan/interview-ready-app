import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/ielts_session.dart';
import '../models/interview_session.dart';
import '../providers/auth_provider.dart';
import '../services/pdf_report_service.dart';
import '../utils/app_helpers.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/ielts_band_calculator.dart';
import '../utils/shell_nav.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/charts.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/state_views.dart';
import 'session_detail_screen.dart';

class _Item {
  final String mode; // text | voice | real | ielts
  final String title;
  final String subtitle;
  final double score;
  final DateTime date;
  final InterviewSession? interview;
  final IeltsSession? ielts;
  const _Item({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.score,
    required this.date,
    this.interview,
    this.ielts,
  });
}

/// "My Progress": line chart of all scores, filter chips and the list of sessions.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  String? _error;
  List<InterviewSession> _interviews = [];
  List<IeltsSession> _ielts = [];
  String _filter = 'all';
  bool _exporting = false;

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
    setState(() {
      _error = null;
      if (_interviews.isEmpty && _ielts.isEmpty) _loading = true;
    });
    try {
      // Only load what this account is allowed to have. A Job-only account must not
      // see (or even request) IELTS sessions, and an IELTS-only account no interviews.
      final r = await Future.wait<dynamic>([
        auth.hasJob
            ? auth.db.getInterviewSessions(auth.uid, limit: 100)
            : Future.value(<InterviewSession>[]),
        auth.hasIelts
            ? auth.db.getIeltsSessions(auth.uid, limit: 100)
            : Future.value(<IeltsSession>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _interviews = r[0] as List<InterviewSession>;
        _ielts = r[1] as List<IeltsSession>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your history. Please check your internet and try again.';
      });
    }
  }

  List<_Item> get _items {
    final list = <_Item>[];
    for (final s in _interviews) {
      list.add(_Item(
        mode: s.mode,
        title: '${s.job} - ${s.company}',
        subtitle:
            '${fmtShortDate(s.timestamp ?? DateTime.now())}  |  ${s.questions.length} questions',
        score: s.overall,
        date: s.timestamp ?? DateTime.now(),
        interview: s,
      ));
    }
    for (final e in _ielts) {
      list.add(_Item(
        mode: 'ielts',
        title: e.mode == 'full_mock'
            ? 'IELTS Full Mock Test'
            : 'IELTS ${e.mode[0].toUpperCase()}${e.mode.substring(1)}',
        subtitle:
            '${fmtShortDate(e.timestamp ?? DateTime.now())}  |  ${e.testType == 'general' ? 'General' : 'Academic'}',
        score: e.overallBand,
        date: e.timestamp ?? DateTime.now(),
        ielts: e,
      ));
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    if (_filter == 'all') return list;
    return list.where((i) => i.mode == _filter).toList();
  }

  Future<void> _download() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final auth = context.read<AuthProvider>();
      final bytes = await PdfReportService.buildHistoryReport(
        userName: auth.profile?.name ?? auth.userModel?.name ?? '',
        interviews: _interviews,
        ielts: _ielts,
      );
      await PdfReportService.share(bytes);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Could not create the report. Please try again.', error: true);
    }
    if (mounted) setState(() => _exporting = false);
  }

  void _openItem(_Item item) {
    if (item.interview != null) {
      Navigator.of(context)
          .push(AppRoute.fade(SessionDetailScreen(session: item.interview!)));
    } else if (item.ielts != null) {
      _ieltsSheet(item.ielts!);
    }
  }

  void _ieltsSheet(IeltsSession e) {
    showModalBottomSheet<void>(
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
              Text(
                e.mode == 'full_mock' ? 'IELTS Full Mock Test' : 'IELTS ${e.mode}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Overall band: ${IeltsBandCalculator.format(e.overallBand)} (estimated)',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16, color: ctx.headingColor),
              ),
              const SizedBox(height: 10),
              for (final m in e.moduleScores.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                      '${m.key[0].toUpperCase()}${m.key.substring(1)}: ${IeltsBandCalculator.format(m.value)}'),
                ),
              if (e.feedback.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(e.feedback, style: Theme.of(ctx).textTheme.bodyMedium),
              ],
              const SizedBox(height: 10),
              Text('Duration: ${fmtDuration(e.durationSec)}',
                  style: Theme.of(ctx).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('My Progress'),
                            style: Theme.of(context).textTheme.headlineSmall),
                        Text(context.tr('All your interviews'),
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: (_interviews.isEmpty && _ielts.isEmpty) || _exporting
                        ? null
                        : _download,
                    icon: _exporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.picture_as_pdf, size: 20),
                    label: Text(context.tr('Download Report'),
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView(message: 'Loading your history...');
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);

    final auth = context.watch<AuthProvider>();
    final items = _items;
    final chrono = items.reversed.toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          AppCard(
            child: chrono.isEmpty
                ? SizedBox(
                    height: 120,
                    child: Center(
                      child: Text('Your score graph will appear here.',
                          style: Theme.of(context).textTheme.bodyMedium),
                    ),
                  )
                : ProgressLineChart(
                    values: chrono.map((e) => e.score.clamp(0, 10).toDouble()).toList(),
                    labels: chrono.map((e) => fmtShortDate(e.date)).toList(),
                    height: 200,
                  ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('all', context.tr('All')),
                if (auth.hasJob) ...[
                  _chip('text', context.tr('Text')),
                  _chip('voice', context.tr('Voice')),
                  _chip('real', context.tr('Real Conversation')),
                ],
                // IELTS filter only for IELTS or Both accounts.
                if (auth.hasIelts) _chip('ielts', context.tr('IELTS')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            SizedBox(
              height: 300,
              child: EmptyView(
                icon: Icons.history,
                title: 'Nothing here yet',
                message: _filter == 'all'
                    ? 'Finish your first interview and it will show here.'
                    : 'No sessions for this filter yet.',
                actionLabel: 'Start Practice',
                onAction: () => shellTab.value = 1,
              ),
            )
          else
            for (int i = 0; i < items.length; i++)
              FadeSlideIn(
                key: ValueKey('${_filter}_$i'),
                delay: Duration(milliseconds: 50 * (i > 10 ? 10 : i)),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _card(items[i]),
                ),
              ),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    final sel = _filter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        onSelected: (_) => setState(() => _filter = value),
        labelStyle: TextStyle(
          color: sel ? Colors.white : context.subColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _card(_Item item) {
    final style = ModeStyle.of(item.mode);
    final isIelts = item.mode == 'ielts';
    return AppCard(
      onTap: () => _openItem(item),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleIcon(icon: style.icon, color: style.color, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: context.headingColor)),
                const SizedBox(height: 2),
                Text(item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            isIelts ? IeltsBandCalculator.format(item.score) : scoreText(item.score),
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 19, color: context.accent),
          ),
          const Icon(Icons.chevron_right, color: AppColors.hint),
        ],
      ),
    );
  }
}
