import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';

class ShopBannerAd extends StatefulWidget {
  const ShopBannerAd({super.key});

  @override
  State<ShopBannerAd> createState() => _ShopBannerAdState();
}

class _ShopBannerAdState extends State<ShopBannerAd> {
  BannerAd? _bannerAd;
  AdSize? _bannerSize;
  int? _loadedForWidth;
  int _loadGeneration = 0;

  static String get _adUnitId {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-3940256099942544/2934735716';
    }
    return Platform.isAndroid
        ? 'ca-app-pub-4065825925329021/4067549150'
        : 'TWOJE_PRAWDZIWE_ID_BANERA_IOS';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AdsConfig.adsEnabled) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (width > 0 && width != _loadedForWidth) {
      _loadedForWidth = width;
      _loadBanner(width);
    }
  }

  Future<void> _loadBanner(int width) async {
    if (!AdsConfig.adsEnabled) return;
    final generation = ++_loadGeneration;
    _bannerAd?.dispose();
    _bannerAd = null;
    _bannerSize = null;

    final size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || generation != _loadGeneration || size == null) return;

    final banner = BannerAd(
      adUnitId: _adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted || generation != _loadGeneration) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _bannerSize = size;
          });
        },
        onAdFailedToLoad: (ad, error) {
          if (kDebugMode) print('Shop banner failed to load: $error');
          ad.dispose();
          if (!mounted || generation != _loadGeneration) return;
          setState(() {
            _bannerAd = null;
            _bannerSize = null;
          });
        },
      ),
    );
    await banner.load();
  }

  @override
  void dispose() {
    _loadGeneration++;
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdsConfig.adsEnabled) return const SizedBox.shrink();

    final ad = _bannerAd;
    final size = _bannerSize;
    if (ad == null || size == null) return const SizedBox.shrink();

    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final adHeight = size.height.toDouble();

    return SizedBox(
      height: adHeight + bottomPadding,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: Center(
            child: SizedBox(
              width: size.width.toDouble(),
              height: adHeight,
              child: AdWidget(ad: ad),
            ),
          ),
        ),
      ),
    );
  }
}
