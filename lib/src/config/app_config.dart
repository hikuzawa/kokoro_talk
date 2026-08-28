/// アプリ全体の外部設定値を1か所に集約したクラス。
///
/// 本番用のキーやIDはソースコードに直接書かず、ビルド時の `--dart-define` で注入します。
///
/// 例:
/// ```
/// flutter build appbundle --release \
///   --dart-define=RC_API_KEY_ANDROID=goog_xxx \
///   --dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-xxx/yyy
/// ```
class AppConfig {
  AppConfig._();

  // --- アプリ情報 ---
  static const String appName = 'こころトーク';

  /// 画面表示用のバージョン。pubspec.yaml の `version:` と一致させてください。
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'aito.hikuzawa@gmail.com';

  /// ストア掲載に使用するプライバシーポリシーの公開URL。
  /// App Store Connect / Google Play Console への登録にも同じURLを使用します。
  static const String privacyPolicyUrl =
      String.fromEnvironment('PRIVACY_POLICY_URL', defaultValue: '');

  // --- サブスクリプション ---
  static const String premiumProductName = 'ココロプレミアム';
  static const String premiumPriceLabel = '月額 300円';
  static const String premiumPeriodLabel = '1か月（自動更新）';

  /// RevenueCat の Entitlement ID（RevenueCatコンソールの設定と一致させます）。
  static const String premiumEntitlementId = 'premium_entitlement';

  // --- RevenueCat APIキー ---
  static const String revenueCatAndroidKey =
      String.fromEnvironment('RC_API_KEY_ANDROID', defaultValue: '');
  static const String revenueCatIosKey =
      String.fromEnvironment('RC_API_KEY_IOS', defaultValue: '');

  // --- AdMob 広告ユニットID ---
  // 未指定のままリリースビルドすると、テスト用IDでの配信（ポリシー違反）を避けるため
  // 広告そのものを表示しません。AdManager 側で判定しています。
  static const String admobBannerAndroid =
      String.fromEnvironment('ADMOB_BANNER_ANDROID', defaultValue: '');
  static const String admobBannerIos =
      String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: '');
  static const String admobInterstitialAndroid =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID', defaultValue: '');
  static const String admobInterstitialIos =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS', defaultValue: '');
}
