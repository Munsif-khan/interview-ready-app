import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/paywall_screen.dart';
import '../services/ads_service.dart';
import '../utils/app_helpers.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';

/// Shown when the free interview of the day is used and there are no credits.
/// Options: watch an ad (+1 interview), use 1 credit, go Premium.
/// Returns true when the user now has a credit and can start again.
Future<bool> showOutOfInterviewsSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: context.appBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => const _OutOfInterviewsSheet(),
  );
  return result == true;
}

class _OutOfInterviewsSheet extends StatefulWidget {
  const _OutOfInterviewsSheet();

  @override
  State<_OutOfInterviewsSheet> createState() => _OutOfInterviewsSheetState();
}

class _OutOfInterviewsSheetState extends State<_OutOfInterviewsSheet> {
  bool _busy = false;
  int _adsToday = 0;

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    final auth = context.read<AuthProvider>();
    try {
      final n = await auth.db.getTodayAdCount(auth.uid);
      if (mounted) setState(() => _adsToday = n);
    } catch (_) {}
  }

  Future<void> _watchAd() async {
    if (!await hasInternet()) {
      if (mounted) showAppSnack(context, offlineMessage, error: true);
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final outcome = await context.read<AdsService>().watchAdForReward(kind: 'interview');
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case AdOutcome.rewarded:
        await context.read<AuthProvider>().refreshUser();
        if (!mounted) return;
        showAppSnack(context, 'You got +1 interview!');
        Navigator.pop(context, true);
        break;
      case AdOutcome.limit:
        showAppSnack(context, 'Daily ad limit reached. Try again tomorrow.', error: true);
        break;
      case AdOutcome.notReady:
        showAppSnack(context, 'No ad is ready right now. Please try again in a moment.',
            error: true);
        break;
      case AdOutcome.cancelled:
        showAppSnack(context, 'Watch the full ad to get your free interview.', error: true);
        break;
      case AdOutcome.error:
        showAppSnack(context, 'Could not give the reward. Please try again.', error: true);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final credits = user?.credits ?? 0;
    final left = (AppConstants.maxRewardedAdsPerDay - _adsToday).clamp(0, 99);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.hint.o(0.5), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            Text('You used your free interview today',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Choose how you want to continue practising.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (AdsService.rewardsEnabled) ...[
              _option(
                icon: Icons.play_circle_fill,
                color: AppColors.success,
                title: 'Watch an ad (+1 interview)',
                subtitle: left > 0 ? '$left ads left today' : 'Daily limit reached',
                onTap: (_busy || left == 0) ? null : _watchAd,
                loading: _busy,
              ),
              const SizedBox(height: 10),
            ],
            _option(
              icon: Icons.bolt,
              color: AppColors.orange,
              title: 'Use 1 credit',
              subtitle: credits > 0
                  ? 'You have $credits credits'
                  : 'You have 0 credits - tap to buy a pack',
              onTap: () {
                Navigator.pop(context, credits > 0);
                if (credits == 0) {
                  Navigator.of(context)
                      .push(AppRoute.fade(const PaywallScreen(showCreditsFirst: true)));
                }
              },
            ),
            const SizedBox(height: 10),
            _option(
              icon: Icons.workspace_premium,
              color: AppColors.secondary,
              title: 'Go Premium',
              subtitle: 'Unlimited interviews, no ads',
              onTap: () {
                Navigator.pop(context, false);
                Navigator.of(context).push(AppRoute.fade(const PaywallScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _option({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: context.appCard,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.appBorder),
            ),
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
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: context.headingColor)),
                      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                if (loading)
                  const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                else
                  const Icon(Icons.chevron_right, color: AppColors.hint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
