import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ielts_profile.dart';
import '../models/ielts_session.dart';
import '../providers/auth_provider.dart';
import '../services/ielts_service.dart';
import '../utils/constants.dart';
import '../utils/ielts_scoring.dart';
import '../utils/section_style.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_button.dart';
import 'ielts/ielts_mock.dart';
import 'ielts/ielts_skill_screen.dart';

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// IELTS tab: goal, progress, the four skills (Listening, Reading, Writing, Speaking),
/// a mini mock test and study tools.
class IeltsHubScreen extends StatefulWidget {
  const IeltsHubScreen({super.key});

  @override
  State<IeltsHubScreen> createState() => _IeltsHubScreenState();
}

class _IeltsHubScreenState extends State<IeltsHubScreen> {
  final IeltsService _service = IeltsService();
  IeltsProfile _profile = IeltsProfile.empty;
  List<IeltsSession> _sessions = const [];
  bool _loading = true;
  bool _loadedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.uid.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final p = await _service.getProfile(auth.uid).timeout(const Duration(seconds: 10));
      if (p != null) _profile = p;
    } catch (_) {}
    try {
      _sessions = await auth.db.getIeltsSessions(auth.uid).timeout(const Duration(seconds: 10));
    } catch (_) {}
    if (mounted) {
      setState(() {
        _loading = false;
        _loadedOnce = true;
      });
    }
  }

  bool get _general => !_profile.isAcademic;

  Future<void> _saveProfile(IeltsProfile p) async {
    final auth = context.read<AuthProvider>();
    setState(() => _profile = p);
    try {
      await _service.saveProfile(auth.uid, p).timeout(const Duration(seconds: 10));
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not save your IELTS goal. Check your internet.',
            error: true);
      }
    }
  }

  // Best band per skill from every saved session (a mock also counts for each skill).
  double _best(String skill) {
    var best = 0.0;
    for (final s in _sessions) {
      if (s.mode == skill && s.overallBand > best) best = s.overallBand;
      final m = s.moduleScores[skill];
      if (s.mode == 'full_mock' && m != null && m > best) best = m;
    }
    return best;
  }

  void _openSkill(String key) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => IeltsSkillScreen(skill: key, general: _general, onChanged: _load),
    ));
  }

  Future<void> _mock() async {
    await runFullMock(context, general: _general);
    if (mounted) _load();
  }

  void _goalSheet() {
    var type = _profile.testType;
    var band = _profile.targetBand == 0 ? 7.0 : _profile.targetBand;
    var level = _profile.currentLevel;
    DateTime? exam = _profile.examDate;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My IELTS goal', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 14),
                const Text('Test type'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in const {'academic': 'Academic', 'general': 'General Training'}.entries)
                      ChoiceChip(
                        label: Text(t.value),
                        selected: type == t.key,
                        onSelected: (_) => setSheet(() => type = t.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Target band'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final b in const [5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0])
                      ChoiceChip(
                        label: Text(bandText(b)),
                        selected: band == b,
                        onSelected: (_) => setSheet(() => band = b),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('My English level now'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final l in AppConstants.englishLevels)
                      ChoiceChip(
                        label: Text(l),
                        selected: level == l,
                        onSelected: (_) => setSheet(() => level = l),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(exam == null ? 'Exam date (optional)' : _date(exam!)),
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: exam ?? now.add(const Duration(days: 60)),
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 730)),
                    );
                    if (picked != null) setSheet(() => exam = picked);
                  },
                ),
                const SizedBox(height: 18),
                GradientButton(
                  label: 'Save goal',
                  gradient: AppColors.tealGradient,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _saveProfile(IeltsProfile(
                      testType: type,
                      targetBand: band,
                      currentLevel: level,
                      examDate: exam,
                    ));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _calculator() {
    final v = <double>[6.0, 6.0, 6.0, 6.0];
    const names = ['Listening', 'Reading', 'Writing', 'Speaking'];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final overall = roundBand(v.reduce((a, b) => a + b) / 4);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Band score calculator', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('Move the sliders to your four scores.',
                    style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: 10),
                for (var i = 0; i < 4; i++)
                  Row(
                    children: [
                      SizedBox(width: 78, child: Text(names[i])),
                      Expanded(
                        child: Slider(
                          value: v[i],
                          min: 0,
                          max: 9,
                          divisions: 18,
                          activeColor: SectionStyle.ielts,
                          onChanged: (x) => setSheet(() => v[i] = x),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(bandText(v[i]),
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Overall band', style: Theme.of(ctx).textTheme.titleMedium),
                    Text(bandText(overall),
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: SectionStyle.ielts)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().userModel?.name ?? '';
    final first = name.trim().isEmpty ? '' : name.trim().split(' ').first;
    return Scaffold(
      body: SafeArea(
        child: _loading && !_loadedOnce
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _header(first),
                    const SizedBox(height: 14),
                    _progressCard(),
                    const SizedBox(height: 18),
                    Text('Practise the four skills',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    _skillGrid(),
                    const SizedBox(height: 16),
                    _mockCard(),
                    const SizedBox(height: 16),
                    AppCard(
                      onTap: _calculator,
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: SectionStyle.ielts.o(0.14),
                            child: const Icon(Icons.calculate, color: SectionStyle.ielts),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text('Band score calculator',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.hint),
                        ],
                      ),
                    ),
                    if (_sessions.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text('Recent practice', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      for (final s in _sessions.take(6)) _sessionTile(s),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _header(String first) {
    final days = _profile.daysLeft;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.tealGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(first.isEmpty ? 'IELTS Preparation' : 'Hello, $first',
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            _general ? 'General Training track' : 'Academic track',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _pill(Icons.flag,
                  _profile.targetBand == 0 ? 'No target yet' : 'Target ${bandText(_profile.targetBand)}'),
              if (days != null && days >= 0) _pill(Icons.event, '$days days to exam'),
              if (_profile.currentLevel.isNotEmpty) _pill(Icons.trending_up, _profile.currentLevel),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              minimumSize: const Size(0, 42),
            ),
            onPressed: _goalSheet,
            icon: const Icon(Icons.tune, size: 18),
            label: Text(_profile.targetBand == 0 ? 'Set my goal' : 'Edit my goal'),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.o(0.18),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
          ],
        ),
      );

  Widget _progressCard() {
    final target = _profile.targetBand;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your best bands', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final s in ieltsSkills)
                Expanded(
                  child: Column(
                    children: [
                      Icon(s.icon, color: s.color, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        _best(s.key) == 0 ? '-' : bandText(_best(s.key)),
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: context.headingColor),
                      ),
                      Text(s.title, style: const TextStyle(fontSize: 11, color: AppColors.hint)),
                    ],
                  ),
                ),
            ],
          ),
          if (target > 0 && _sessions.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: (_sessions.map((s) => s.overallBand).fold<double>(0, (a, b) => b > a ? b : a) / target)
                    .clamp(0.0, 1.0)
                    .toDouble(),
                backgroundColor: context.appBorder,
                color: SectionStyle.ielts,
              ),
            ),
            const SizedBox(height: 6),
            Text('Progress towards your target of ${bandText(target)}',
                style: Theme.of(context).textTheme.bodySmall),
          ] else if (_sessions.isEmpty) ...[
            const SizedBox(height: 10),
            Text('Do your first practice test below to start tracking your progress.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _skillGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        for (final s in ieltsSkills)
          AppCard(
            onTap: () => _openSkill(s.key),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: s.color.o(0.14),
                  child: Icon(s.icon, color: s.color),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: context.headingColor)),
                    const SizedBox(height: 2),
                    Text(s.blurb,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _mockCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Colors.white, size: 38),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mini mock test',
                    style: TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 2),
                Text('All four skills in one go, with an overall band.',
                    style: TextStyle(color: Colors.white, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.orange,
              minimumSize: const Size(72, 42),
            ),
            onPressed: _mock,
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  Widget _sessionTile(IeltsSession s) {
    IeltsSkillInfo? info;
    for (final k in ieltsSkills) {
      if (k.key == s.mode) info = k;
    }
    final color = info?.color ?? AppColors.orange;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.o(0.14),
              child: Icon(info?.icon ?? Icons.emoji_events, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(info?.title ?? 'Mini mock test',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: context.headingColor)),
                  if (s.timestamp != null)
                    Text(_date(s.timestamp!), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Text(bandText(s.overallBand),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
