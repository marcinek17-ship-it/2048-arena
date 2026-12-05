class AdsConfig {
  const AdsConfig._();

  static const bool adsEnabled = true;

  static const int interstitialRounds3x3 = 7;
  static const int interstitialRounds4x4 = 3;
  static const int interstitialRounds5x5 = 2;

  static const Duration rewardedAdInterstitialCooldown = Duration(seconds: 45);

  static int interstitialRoundsForBoard(int boardSize) {
    return switch (boardSize) {
      3 => interstitialRounds3x3,
      4 => interstitialRounds4x4,
      5 => interstitialRounds5x5,
      _ => 0,
    };
  }
}
