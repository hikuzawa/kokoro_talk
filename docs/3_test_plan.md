# テスト計画書（テンプレート）

本ドキュメントは、アプリの品質保証（QA）プロセスを自動および手動で検証するためのガイドラインです。リリース前に必ず本ドキュメントに従ってテストを実行し、すべてのチェック項目をパスしていることを確認してください。

---

## 1. 自動テスト
CI/CDパイプラインにおいて自動的に実行される検証フェーズです。

### 1.1. 静的解析
コードに規約違反、不要なインポート、潜在的な不具合がないかを検証します。
```bash
flutter analyze
```

### 1.2. ユニットテスト / UIテスト
`test/` ディレクトリ配下に作成したテストスクリプトを実行します。
```bash
flutter test
```

---

## 2. 手動テスト・確認項目

外部サービス（Firebase）との連携テストは実機またはシミュレータ上で手動確認を行う必要があります。

### 2.1. 広告が表示されないことの確認
本アプリは広告を一切搭載していません。
*   `[ ]` ボード画面・設定画面のどこにも広告枠が表示されないこと。
*   `[ ]` `pubspec.yaml` に `google_mobile_ads` が含まれていないこと。

### 2.2. Firebase Analytics トラッキング確認
開発中のログ送信は、Firebaseの **DebugView** 機能を使ってリアルタイムに検証できます。

#### DebugViewの有効化手順
*   **Android**: 接続したテストデバイスで以下のコマンドを実行します。
    ```bash
    adb shell setprop debug.firebase.analytics.app <アプリのパッケージ名>
    ```
*   **iOS (Xcode)**: Xcodeで `Product` > `Scheme` > `Edit Scheme` を開き、`Arguments Passed On Launch` に `-FIRDebugEnabled` を追加します。

#### 検証チェックリスト
*   `[ ]` アプリを起動し、Firebase Console の 「DebugView」 にイベントが反映されること。
*   `[ ]` アプリ起動時に `screen_view` イベント（screen_name: `Home Screen`）が送信されていること。
*   `[ ]` 「詳細画面へ遷移」ボタンをタップした際、`click_interstitial_button` イベントが送信されること。
*   `[ ]` 詳細画面に遷移後、`screen_view` イベント（screen_name: `Detail Screen`）が送信されていること。
