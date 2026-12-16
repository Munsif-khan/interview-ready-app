import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../utils/constants.dart';

/// What happened when the user tried to watch a rewarded ad.
enum AdOutcome { rewarded, notReady, limit, cancelled, error }

/// Banner + rewarded + interstitial ads (google_mobile_ads).
///
/// IMPORTANT: the ids below are Google TEST ids. Before publishing, replace them
/// with your real AdMob ad unit ids and add your AdMob App ID to
/// AndroidManifest.xml and Info.plist (see README / release checklist).
class AdsService extends ChangeNotifier {
  /// Rewarded ads need the paid Cloud Function `claimAdReward` to give the reward.
  /// While you stay on the free Spark plan this stays false: no rewarded ad is
  /// loaded and the "Watch an ad" option is hidden. Banner and interstitial ads
  /// do not need any server and keep working.
  static const bool rewardsEnabled = false;

  static bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Keep false while the AdMob App ID in AndroidManifest.xml is still Google's
  /// test App ID. Set to true only after the real App ID is in the manifest
  /// (real ad units do not load with a test App ID). Never tap your own live ads.
  static const bool useRealAds = false;

  // Your real AdMob ad units (Android).
  static const String _realBanner = 'ca-app-pub-1139579158077913/7489134742';
  static const String _realInterstitial = 'ca-app-pub-1139579158077913/3358318042';
  static const String _realRewarded = 'ca-app-pub-1139579158077913/5630413113';

  static String get bannerUnitId => _isAndroid
      ? (useRealAds ? _realBanner : 'ca-app-pub-3940256099942544/6300978111')
      : 'ca-app-pub-3940256099942544/2934735716';
  static String get rewardedUnitId => _isAndroid
      ? (useRealAds ? _realRewarded : 'ca-app-pub-3940256099942544/5224354917')
      : 'ca-app-pub-3940256099942544/1712485313';
  static String get interstitialUnitId => _isAndroid
      ? (useRealAds ? _realInterstitial : 'ca-app-pub-3940256099942544/1033173712')
      : 'ca-app-pub-3940256099942544/4411468910';

  bool _ready = false;
  bool _interstitialShown = false; // at most once per app session
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;

  bool get rewardedReady => _rewarded != null;

  Future<void> init() async {
    // google_mobile_ads has no web implementation: never touch it outside Android.
    if (!_isAndroid) return;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      _loadRewarded();
      _loadInterstitial();
    } catch (e) {
      debugPrint('Ads not started: $e');
    }
  }

  // ---------------- Banner ----------------
  /// Creates a banner. The widget that owns it must call dispose().
  BannerAd? createBanner({
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) {
    if (!_ready) return null;
    return BannerAd(
      adUnitId: bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          onFailed();
        },
      ),
    )..load();
  }

  // ---------------- Rewarded ----------------
  void _loadRewarded() {
    if (!_ready || !rewardsEnabled) return;
    RewardedAd.load(
      adUnitId: rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          notifyListeners();
        },
        onAdFailedToLoad: (_) {
          _rewarded = null;
        },
      ),
    );
  }

  /// Shows a rewarded ad. After the user earns the reward, the Cloud Function
  /// `claimAdReward` gives the benefit (so the app can never cheat credits).
  /// [kind]: interview | bank | ielts
  Future<AdOutcome> watchAdForReward({required String kind}) async {
    final ad = _rewarded;
    if (!_ready || ad == null) {
      _loadRewarded();
      return AdOutcome.notReady;
    }
    _rewarded = null;
    final done = Completer<AdOutcome>();
    bool earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!earned && !done.isCompleted) done.complete(AdOutcome.cancelled);
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(AdOutcome.error);
      },
    );

    await ad.show(onUserEarnedReward: (view, reward) async {
      earned = true;
      // Rewards are granted by a paid Cloud Function (claimAdReward), which is not
      // available on the free Spark plan. rewardsEnabled is false, so this is not
      // reached in the free setup; if it ever is, report it instead of giving credits.
      if (!done.isCompleted) done.complete(AdOutcome.error);
    });
    return done.future;
  }

  // ---------------- Interstitial ----------------
  void _loadInterstitial() {
    if (!_ready) return;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  /// Shows one interstitial after a result screen, at most once per session.
  /// Call only for free users and never during an active interview.
  void showInterstitialAfterResult() {
    final ad = _interstitial;
    if (!_ready || ad == null || _interstitialShown) return;
    _interstitialShown = true;
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) => a.dispose(),
      onAdFailedToShowFullScreenContent: (a, e) => a.dispose(),
    );
    ad.show();
  }

  @override
  void dispose() {
    _rewarded?.dispose();
    _interstitial?.dispose();
    super.dispose();
  }
}

/// Number of rewarded ads allowed per day (shown in the UI).
int get maxAdsPerDay => AppConstants.maxRewardedAdsPerDay;
