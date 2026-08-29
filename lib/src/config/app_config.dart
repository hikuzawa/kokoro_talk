/// アプリ全体の外部設定値を1か所に集約したクラス。
///
/// 本番用のキーやIDはソースコードに直接書かず、ビルド時の `--dart-define` で注入します。
///
/// 例:
/// ```
/// flutter build appbundle --release \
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

  // --- アプリ内課金（買い切り） ---
  static const String premiumProductName = 'ココロプレミアム';

  /// 買い切り商品のID。
  /// App Store Connect / Google Play Console で、同じ文字列の
  /// 非消費型（Non-Consumable / 1回限りの購入）商品として登録すること。
  static const String premiumProductId = 'com.hikuzawa.kokorotalk.premium';

  /// ストアから価格を取得できなかった場合に表示する価格。
  ///
  /// 通常は `ProductDetails.price`（ストアの表示価格）を使うため、この値が
  /// 使われるのはストアに接続できなかったときだけです。
  /// App Store Connect / Google Play Console で設定する価格と一致させてください。
  static const String premiumFallbackPriceLabel = '600円';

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
