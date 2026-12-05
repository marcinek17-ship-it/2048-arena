import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../localization/app_localizations.dart';
import '../widgets/game_feedback_toast.dart';

enum RewardedAdPlacement { powerUp, dailySpin }

enum InterstitialAdPlacement {
  betweenRounds3x3,
  betweenRounds4x4,
  betweenRounds5x5,
}

class AdManager {
  final Map<RewardedAdPlacement, RewardedAd?> _rewardedAds = {
    for (final placement in RewardedAdPlacement.values) placement: null,
  };
  final Map<InterstitialAdPlacement, InterstitialAd?> _interstitialAds = {
    for (final placement in InterstitialAdPlacement.values) placement: null,
  };
  final Set<RewardedAdPlacement> _loadingPlacements = {};
  final Set<InterstitialAdPlacement> _loadingInterstitialPlacements = {};
  final Map<InterstitialAdPlacement, int> _roundsSinceInterstitial = {
    for (final placement in InterstitialAdPlacement.values) placement: 0,
  };
  DateTime? _lastRewardedAdShownAt;
  bool _canRequestAds = false;

  static InterstitialAdPlacement? interstitialPlacementForBoard(int boardSize) {
    return switch (boardSize) {
      3 => InterstitialAdPlacement.betweenRounds3x3,
      4 => InterstitialAdPlacement.betweenRounds4x4,
      5 => InterstitialAdPlacement.betweenRounds5x5,
      _ => null,
    };
  }

  static String rewardedAdUnitId(RewardedAdPlacement placement) {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/5224354917'
          : 'ca-app-pub-3940256099942544/1712485313';
    }
    if (!Platform.isAndroid) {
      return 'TWOJE_PRAWDZIWE_ID_REKLAMY_NAGRADZANEJ_IOS';
    }
    return switch (placement) {
      RewardedAdPlacement.powerUp => 'ca-app-pub-4065825925329021/2415032770',
      RewardedAdPlacement.dailySpin => 'ca-app-pub-4065825925329021/5371756495',
    };
  }

  static String interstitialAdUnitId(InterstitialAdPlacement placement) {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    }
    if (!Platform.isAndroid) {
      return 'TWOJE_PRAWDZIWE_ID_REKLAMY_PELNOEKRANOWEJ_IOS';
    }
    return switch (placement) {
      InterstitialAdPlacement.betweenRounds3x3 =>
        'ca-app-pub-4065825925329021/4187393688',
      InterstitialAdPlacement.betweenRounds4x4 =>
        'ca-app-pub-4065825925329021/9602573135',
      InterstitialAdPlacement.betweenRounds5x5 =>
        'ca-app-pub-4065825925329021/6976409792',
    };
  }

  bool isRewardedAdReady(RewardedAdPlacement placement) =>
      AdsConfig.adsEnabled && _canRequestAds && _rewardedAds[placement] != null;

  bool isInterstitialAdReady(InterstitialAdPlacement placement) =>
      AdsConfig.adsEnabled &&
      _canRequestAds &&
      _interstitialAds[placement] != null;

  Future<void> startLoadingAdsAfterConsent() async {
    if (!AdsConfig.adsEnabled || _canRequestAds) return;

    _canRequestAds = true;
    for (final placement in RewardedAdPlacement.values) {
      unawaited(loadRewardedAd(placement));
    }
    for (final placement in InterstitialAdPlacement.values) {
      unawaited(loadInterstitialAd(placement));
    }
  }

  Future<void> loadRewardedAd(RewardedAdPlacement placement) async {
    if (!AdsConfig.adsEnabled || !_canRequestAds) return;
    if (_loadingPlacements.contains(placement) ||
        _rewardedAds[placement] != null) {
      return;
    }

    _loadingPlacements.add(placement);
    if (kDebugMode) print('AdManager: Loading $placement...');

    await RewardedAd.load(
      adUnitId: rewardedAdUnitId(placement),
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (kDebugMode) print('AdManager: $placement loaded.');
          _rewardedAds[placement] = ad;
          _loadingPlacements.remove(placement);
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            print('AdManager: $placement failed to load: $error');
          }
          _rewardedAds[placement]?.dispose();
          _rewardedAds[placement] = null;
          _loadingPlacements.remove(placement);
        },
      ),
    );
  }

  Future<void> loadInterstitialAd(InterstitialAdPlacement placement) async {
    if (!AdsConfig.adsEnabled || !_canRequestAds) return;
    if (_loadingInterstitialPlacements.contains(placement) ||
        _interstitialAds[placement] != null) {
      return;
    }

    _loadingInterstitialPlacements.add(placement);
    if (kDebugMode) print('AdManager: Loading $placement...');

    await InterstitialAd.load(
      adUnitId: interstitialAdUnitId(placement),
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (kDebugMode) print('AdManager: $placement loaded.');
          _interstitialAds[placement] = ad;
          _loadingInterstitialPlacements.remove(placement);
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            print('AdManager: $placement failed to load: $error');
          }
          _interstitialAds[placement]?.dispose();
          _interstitialAds[placement] = null;
          _loadingInterstitialPlacements.remove(placement);
        },
      ),
    );
  }

  Future<bool> showRewardedAd(
    BuildContext context, {
    required RewardedAdPlacement placement,
    VoidCallback? onAdDismissedOrFailed,
  }) async {
    if (!isRewardedAdReady(placement)) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.ondemand_video_rounded,
        message: context.l10n.t('ads.notReady'),
      );
      loadRewardedAd(placement);
      onAdDismissedOrFailed?.call();
      return false;
    }

    final completer = Completer<bool>();
    var rewardEarned = false;
    final rewardedAd = _rewardedAds[placement]!;

    rewardedAd.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAds[placement] = null;
        loadRewardedAd(placement);
        if (!completer.isCompleted) completer.complete(rewardEarned);
        onAdDismissedOrFailed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        if (kDebugMode) print('AdManager: Failed to show $placement: $error');
        ad.dispose();
        _rewardedAds[placement] = null;
        loadRewardedAd(placement);
        if (!completer.isCompleted) completer.complete(false);
        onAdDismissedOrFailed?.call();
      },
    );

    try {
      _lastRewardedAdShownAt = DateTime.now();
      await rewardedAd.show(
        onUserEarnedReward: (ad, reward) {
          rewardEarned = true;
        },
      );
    } catch (error) {
      if (kDebugMode) print('AdManager: Error showing $placement: $error');
      rewardedAd.dispose();
      _rewardedAds[placement] = null;
      loadRewardedAd(placement);
      if (!completer.isCompleted) completer.complete(false);
      onAdDismissedOrFailed?.call();
    }

    return completer.future;
  }

  Future<bool> showInterstitialAd(InterstitialAdPlacement placement) async {
    if (!AdsConfig.adsEnabled || !_canRequestAds) return false;
    if (!isInterstitialAdReady(placement)) {
      loadInterstitialAd(placement);
      return false;
    }

    final completer = Completer<bool>();
    final interstitialAd = _interstitialAds[placement]!;

    interstitialAd.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAds[placement] = null;
        loadInterstitialAd(placement);
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        if (kDebugMode) {
          print('AdManager: Failed to show $placement: $error');
        }
        ad.dispose();
        _interstitialAds[placement] = null;
        loadInterstitialAd(placement);
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    try {
      await interstitialAd.show();
    } catch (error) {
      if (kDebugMode) print('AdManager: Error showing $placement: $error');
      interstitialAd.dispose();
      _interstitialAds[placement] = null;
      loadInterstitialAd(placement);
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future;
  }

  Future<bool> recordCompletedRoundAndMaybeShowInterstitial({
    required int boardSize,
  }) async {
    if (!AdsConfig.adsEnabled || !_canRequestAds) return false;

    final placement = interstitialPlacementForBoard(boardSize);
    final requiredRounds = AdsConfig.interstitialRoundsForBoard(boardSize);
    if (placement == null || requiredRounds <= 0) return false;

    final rounds = (_roundsSinceInterstitial[placement] ?? 0) + 1;
    _roundsSinceInterstitial[placement] = rounds;

    if (rounds < requiredRounds) {
      loadInterstitialAd(placement);
      return false;
    }

    final lastRewarded = _lastRewardedAdShownAt;
    if (lastRewarded != null &&
        DateTime.now().difference(lastRewarded) <
            AdsConfig.rewardedAdInterstitialCooldown) {
      loadInterstitialAd(placement);
      return false;
    }

    final shown = await showInterstitialAd(placement);
    if (shown) {
      _roundsSinceInterstitial[placement] = 0;
    }
    return shown;
  }

  void dispose() {
    for (final placement in RewardedAdPlacement.values) {
      _rewardedAds[placement]?.dispose();
      _rewardedAds[placement] = null;
    }
    for (final placement in InterstitialAdPlacement.values) {
      _interstitialAds[placement]?.dispose();
      _interstitialAds[placement] = null;
    }
    _loadingPlacements.clear();
    _loadingInterstitialPlacements.clear();
    _roundsSinceInterstitial.clear();
  }
}
