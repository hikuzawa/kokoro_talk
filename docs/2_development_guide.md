# 開発ガイドライン・環境構築手順

本ドキュメントは、プロジェクトに参加する開発者（またはAI）が開発ルールを理解し、一貫したコードを記述し、Firebaseを正しくセットアップするためのガイドです。

> 提出手順の最新情報は [6_release_checklist.md](6_release_checklist.md) が正です。

---

## 1. ディレクトリ構造
プロジェクトは以下のクリーンアーキテクチャに配慮したディレクトリ構造を推奨します。

```text
flutter_template_project/
├── .github/workflows/      # CI/CD (GitHub Actions) 設定
├── android/
│   └── fastlane/           # Android用自動ビルド・リリース設定
├── ios/
│   └── fastlane/           # iOS用自動ビルド・リリース設定
├── docs/                   # プロジェクト管理・設計ドキュメント
├── lib/
│   ├── main.dart           # アプリのエントリーポイント
│   └── src/
│       ├── analytics/      # Analytics関連コード (analytics_manager.dart)
│       ├── ui/             # 各画面のWidget (screens/widgets)
│       └── common/         # 共通ユーティリティ、定数、テーマ
└── pubspec.yaml            # パッケージ依存関係管理
```

---

## 2. 外部連携の環境設定手順

本番ビルドを行うには、Firebaseの設定ファイルを各OSのプロジェクト内に配置する必要があります（任意）。

### 2.1. 広告について（重要）

本アプリは**広告を一切表示しません**。お子様が使うアプリであり、誤タップによる意図しない
遷移を防ぐためです。`google_mobile_ads` への依存も削除済みで、`AndroidManifest.xml` や
`Info.plist` に AdMob のアプリIDも設定していません。

**この方針は意図的なものです。収益化の相談があっても、広告SDKを再導入しないでください。**
収益はココロプレミアム（買い切り）のみで得る設計です。

### 2.2. Firebase (Analytics) の設定
Firebase Analyticsを動作させるには、Firebaseコンソールでプロジェクトを作成し、各設定ファイルを配置します。

*   **Android**: Firebaseコンソールから `google-services.json` をダウンロードし、`android/app/` ディレクトリ直下に配置します。
*   **iOS**: Firebaseコンソールから `GoogleService-Info.plist` をダウンロードし、Xcodeを使用して `ios/Runner/` ディレクトリ直下に配置（プロジェクトに追加）します。

---

## 3. コード品質管理（Linter）
コードの一貫性を維持するため、静的解析ツールを有効にしています。

*   **解析実行コマンド**:
    ```bash
    flutter analyze
    ```
*   コードをコミットまたはプッシュする前に、必ずこのコマンドを実行してエラーやワーニングがないことを確認してください（GitHub Actionsでも自動実行されます）。
*   警告のルールを変更したい場合は、ルートディレクトリの `analysis_options.yaml` を編集します。
