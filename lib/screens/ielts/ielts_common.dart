import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/ielts_session.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/ielts_scoring.dart';
import '../../utils/section_style.dart';
import '../../utils/theme.dart';

/// 12:05 style clock text.
String formatClock(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final r = (s % 60).toString().padLeft(2, '0');
  return '$m:$r';
}

/// Saves one finished practice to ielts_sessions. Never throws; returns true if saved.
/// (Firestore keeps the write queued if the phone is offline.)
Future<bool> saveIeltsResult(
  BuildContext context,
  IeltsResult r, {
  required String testType,
}) async {
  try {
    final auth = context.read<AuthProvider>();
    if (auth.uid.isEmpty) return false;
    await auth.db.saveIeltsSession(IeltsSession(
      uid: auth.uid,
      testType: testType,
      mode: r.mode,
      moduleScores: {r.mode: r.band, ...r.parts},
      overallBand: r.band,
      durationSec: r.durationSec,
      feedback: r.feedback,
    ));
    return true;
  } catch (_) {
    return false;
  }
}

/// Small pill that shows the remaining time and turns red in the last minute.
class TimerChip extends StatelessWidget {
  final int seconds;
  const TimerChip({super.key, required this.seconds});

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 60;
    final color = urgent ? AppColors.danger : SectionStyle.ielts;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.o(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 16, color: color),
          const SizedBox(width: 6),
          Text(formatClock(seconds),
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// Big band score card used on every result page.
class BandCard extends StatelessWidget {
  final double band;
  final String caption;
  const BandCard({super.key, required this.band, required this.caption});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.tealGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text('Estimated band',
              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(bandText(band),
              style: const TextStyle(
                  color: Colors.white, fontSize: 52, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(caption,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
        ],
      ),
    );
  }
}

/// One horizontal criterion bar (0 - 9).
class CriterionBar extends StatelessWidget {
  final String label;
  final double band;
  const CriterionBar({super.key, required this.label, required this.band});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: TextStyle(color: context.headingColor, fontSize: 13)),
          ),
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (band / 9).clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                backgroundColor: context.appBorder,
                color: SectionStyle.ielts,
              ),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(bandText(band),
                textAlign: TextAlign.end,
                style: TextStyle(fontWeight: FontWeight.bold, color: context.headingColor)),
          ),
        ],
      ),
    );
  }
}

/// Bullet list with an icon (used for "Good" and "Improve" lists).
class IconLines extends StatelessWidget {
  final List<String> lines;
  final IconData icon;
  final Color color;
  const IconLines({super.key, required this.lines, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(l, style: Theme.of(context).textTheme.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
