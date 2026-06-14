import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 広告管理クラス（AdMob）
/// アプリ内での広告の初期化、バナー・インタースティシャル広告のロードと表示を管理します。
class AdManager {
  static final AdManager _instance = AdManager._internal();
  factory AdManager() => _instance;
  AdManager._internal();

  bool _isInitialized = false;

  /// テスト用広告ユニットIDの定義
  /// 本番環境では、AdMobコンソールで発行されたIDに差し替えてください。
  static String get bannerAdUnitId {
    if (kReleaseMode) {
      // TODO: 本番用のAdMobバナー広告IDを設定してください
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111' // Android本番用ダミー（現在はテスト用）
          : 'ca-app-pub-3940256099942544/2934735716'; // iOS本番用ダミー（現在はテスト用）
    } else {
      // テスト用広告ID（Googleが提供している公式テストID）
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111' // Androidテスト用
          : 'ca-app-pub-3940256099942544/2934735716'; // iOSテスト用
    }
  }

  static String get interstitialAdUnitId {
    if (kReleaseMode) {
      // TODO: 本番用のAdMobインタースティシャル広告IDを設定してください
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    } else {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    }
  }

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

  /// バナー広告を作成・ロードする
  BannerAd createBannerAd({
    required void Function(Ad ad) onAdLoaded,
    required void Function(Ad ad, LoadAdError error) onAdFailedToLoad,
  }) {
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
