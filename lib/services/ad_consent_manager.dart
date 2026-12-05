import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';

class AdConsentManager {
  const AdConsentManager._();

  static Future<bool> gatherConsent() async {
    if (!AdsConfig.adsEnabled) return false;

    final completer = Completer<void>();
    final params = ConsentRequestParameters();

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null && kDebugMode) {
            debugPrint(
              'UMP consent form error ${formError.errorCode}: '
              '${formError.message}',
            );
          }
          if (!completer.isCompleted) completer.complete();
        });
      },
      (error) {
        if (kDebugMode) {
          debugPrint(
            'UMP consent info error ${error.errorCode}: ${error.message}',
          );
        }
        if (!completer.isCompleted) completer.complete();
      },
    );

    await completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () {
        if (kDebugMode) debugPrint('UMP consent request timed out.');
      },
    );

    return canRequestAds();
  }

  static Future<bool> canRequestAds() async {
    if (!AdsConfig.adsEnabled) return false;
    return ConsentInformation.instance.canRequestAds();
  }

  static Future<bool> isPrivacyOptionsRequired() async {
    if (!AdsConfig.adsEnabled) return false;
    final status =
        await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
    return status == PrivacyOptionsRequirementStatus.required;
  }

  static Future<bool> showPrivacyOptionsForm() async {
    if (!AdsConfig.adsEnabled) return false;

    final completer = Completer<bool>();
    ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        if (kDebugMode) {
          debugPrint(
            'UMP privacy options error ${formError.errorCode}: '
            '${formError.message}',
          );
        }
        if (!completer.isCompleted) completer.complete(false);
        return;
      }
      if (!completer.isCompleted) completer.complete(true);
    });

    return completer.future;
  }
}
