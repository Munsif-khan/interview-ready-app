import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/ads_service.dart';

/// Banner ad for FREE users only. Premium users see nothing.
/// Never place this widget on an active interview screen.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) return;
    final premium = context.read<AuthProvider>().userModel?.isPremium ?? false;
    if (premium) return;
    _requested = true;
    _ad = context.read<AdsService>().createBanner(
          onLoaded: () {
            if (mounted) setState(() => _loaded = true);
          },
          onFailed: () {
            if (mounted) setState(() => _ad = null);
          },
        );
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<AuthProvider>().userModel?.isPremium ?? false;
    if (premium || _ad == null || !_loaded) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}
