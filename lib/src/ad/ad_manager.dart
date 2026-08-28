import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/app_config.dart';

/// 広告管理クラス（AdMob）
/// アプリ内での広告の初期化、バナー・インタースティシャル広告のロードと表示を管理します。
class AdManager {
  static final AdManager _instance = AdManager._internal();
  factory AdManager() => _instance;
  AdManager._internal();

  bool _isInitialized = false;

  // Googleが提供する公式テスト用広告ユニットID（デバッグビルド専用）
  static const String _testBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testInterstitialIos = 'ca-app-pub-3940256099942544/4411468910';

  /// バナー広告ユニットID。
  ///
  /// リリースビルドでは `--dart-define` で渡された本番IDのみを使用します。
  /// 未設定の場合は空文字を返し、[isAdAvailable] が false になるため広告は表示しません。
  /// （テストIDを本番配信するとAdMobのポリシー違反になるため、意図的にフォールバックしません）
  static String get bannerAdUnitId {
    if (kReleaseMode) {
      return Platform.isAndroid ? AppConfig.admobBannerAndroid : AppConfig.admobBannerIos;
    }
    return Platform.isAndroid ? _testBannerAndroid : _testBannerIos;
  }

  /// インタースティシャル広告ユニットID。詳細は [bannerAdUnitId] と同様です。
  static String get interstitialAdUnitId {
    if (kReleaseMode) {
      return Platform.isAndroid
          ? AppConfig.admobInterstitialAndroid
          : AppConfig.admobInterstitialIos;
    }
    return Platform.isAndroid ? _testInterstitialAndroid : _testInterstitialIos;
  }

  /// バナー広告を表示できる状態か（本番IDが設定されているか）。
  static bool get isBannerAdAvailable => bannerAdUnitId.isNotEmpty;

  /// AdMob SDKの初期化
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      debugPrint('AdMobの初期化に成功しました。');
    } catch (e) {
      debugPrint('AdMobの初期化中にエラーが発生しました: $e');
    }
  }

  /// バナー広告を作成・ロードする（本番IDが未設定の場合は null を返します）
  BannerAd? createBannerAd({
    required void Function(Ad ad) onAdLoaded,
    required void Function(Ad ad, LoadAdError error) onAdFailedToLoad,
  }) {
    if (!isBannerAdAvailable) return null;
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          onAdFailedToLoad(ad, error);
        },
      ),
    );
  }

  /// インタースティシャル広告をロードして表示する
  void showInterstitialAd({
    void Function()? onAdClosed,
    void Function(LoadAdError error)? onAdFailedToLoad,
  }) {
    if (interstitialAdUnitId.isEmpty) {
      onAdClosed?.call();
      return;
    }
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          debugPrint('インタースティシャル広告のロード完了');
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (InterstitialAd ad) {
              debugPrint('インタースティシャル広告が閉じられました');
              ad.dispose();
              if (onAdClosed != null) onAdClosed();
            },
            onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
              debugPrint('インタースティシャル広告の表示に失敗しました: $error');
              ad.dispose();
              if (onAdClosed != null) onAdClosed();
            },
          );
          ad.show();
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('インタースティシャル広告のロードに失敗しました: $error');
          if (onAdFailedToLoad != null) onAdFailedToLoad(error);
        },
      ),
    );
  }
}
