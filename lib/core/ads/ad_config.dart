import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Configuración de AdMob: usa IDs de prueba en debug (`kDebugMode`)
/// y los IDs de producción de Learning Music App en release/profile,
/// con soporte para sobrescribir vía `--dart-define`.
abstract final class AdConfig {
  /// Permite desactivar anuncios en entornos de widget tests.
  static bool disableForTests = false;

  static bool get isSupportedPlatform {
    if (disableForTests || kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  static const String _androidTestBanner =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _androidTestInterstitial =
      'ca-app-pub-3940256099942544/1033173712';

  static const String _androidBannerEnv = String.fromEnvironment(
    'ANDROID_BANNER_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-6472616380472229/8474011991',
  );

  static const String _iosBannerEnv = String.fromEnvironment(
    'IOS_BANNER_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/2934735716',
  );

  static const String _androidInterstitialEnv = String.fromEnvironment(
    'ANDROID_INTERSTITIAL_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-6472616380472229/8623406995',
  );

  static const String _iosInterstitialEnv = String.fromEnvironment(
    'IOS_INTERSTITIAL_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/4411468910',
  );

  static String get bannerUnitId {
    if (!kIsWeb && Platform.isIOS) return _iosBannerEnv;
    return kDebugMode ? _androidTestBanner : _androidBannerEnv;
  }

  static String get exitInterstitialUnitId {
    if (!kIsWeb && Platform.isIOS) return _iosInterstitialEnv;
    return kDebugMode ? _androidTestInterstitial : _androidInterstitialEnv;
  }
}
