/// アプリ全体の外部設定値を1か所に集約したクラス。
///
/// 環境ごとに変わる値は、ビルド時の `--dart-define` で注入します。
///
/// 例:
/// ```
/// flutter build appbundle --release \
///   --dart-define=PRIVACY_POLICY_URL=https://example.com/privacy.html
/// ```
class AppConfig {
  AppConfig._();

  // --- アプリ情報 ---
  static const String appName = 'こころトーク';

  /// 画面表示用のバージョン。pubspec.yaml の `version:` と一致させてください。
  static const String appVersion = '1.0.1';
  static const String appStoreId = '6784210222';
  /// お問い合わせ先。
  ///
  /// アプリ内にメールアドレスを直接載せると、そのまま公開情報になってしまうため、
  /// 問い合わせはサポートページ経由に一本化しています。
  static const String supportUrl = 'https://hikuzawa.github.io/kokorotalk-support.html';

  /// ストア掲載に使用するプライバシーポリシーの公開URL。
  /// App Store Connect / Google Play Console への登録にも同じURLを使用します。
  static const String privacyPolicyUrl =
      String.fromEnvironment('PRIVACY_POLICY_URL', defaultValue: '');

  /// スクリーンショット撮影用モード。
  ///
  /// `--dart-define=SCREENSHOT_MODE=true` を付けてビルドしたときだけ有効になります。
  /// 指定しなければ常に false なので、ストアに出すビルドには影響しません。
  ///
  /// 有効時の挙動:
  /// - プレミアム機能を解放した状態にする（分析レポート等を撮影するため）
  /// - 保護者確認の計算問題を固定にする（自動操作で突破できるようにするため）
  static const bool screenshotMode =
      bool.fromEnvironment('SCREENSHOT_MODE', defaultValue: false);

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
}
