import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Servicio centralizado de publicidad:
/// - Precarga y muestra un único Interstitial al salir de la app.
class AdService {
  InterstitialAd? _exitInterstitial;
  bool _initialized = false;
  bool _isLoadingExit = false;
  bool _hasShownExitInterstitial = false;

  bool get hasShownExitInterstitial => _hasShownExitInterstitial;

  Future<void> initialize() async {
    if (_initialized || !AdConfig.isSupportedPlatform) return;
    _initialized = true;
    try {
      await MobileAds.instance.initialize();
      _loadExitInterstitial();
    } catch (_) {}
  }

  void _loadExitInterstitial() {
    if (!AdConfig.isSupportedPlatform ||
        _isLoadingExit ||
        _hasShownExitInterstitial ||
        _exitInterstitial != null) {
      return;
    }
    _isLoadingExit = true;

    InterstitialAd.load(
      adUnitId: AdConfig.exitInterstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingExit = false;
          _exitInterstitial = ad;
        },
        onAdFailedToLoad: (_) {
          _isLoadingExit = false;
          _exitInterstitial = null;
        },
      ),
    );
  }

  /// Muestra un único interstitial al salir de la app y luego ejecuta [onComplete].
  Future<void> showExitInterstitialOnce({
    required VoidCallback onComplete,
  }) async {
    if (!AdConfig.isSupportedPlatform ||
        _hasShownExitInterstitial ||
        _exitInterstitial == null) {
      onComplete();
      return;
    }

    final ad = _exitInterstitial!;
    _exitInterstitial = null;
    _hasShownExitInterstitial = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        onComplete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        onComplete();
      },
    );

    await ad.show();
  }

  void dispose() {
    _exitInterstitial?.dispose();
    _exitInterstitial = null;
  }
}
