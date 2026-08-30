# こころトーク (Kokoro Talk)

> **作業を始める前に [STATUS.md](STATUS.md) を読んでください。**
> いまどこまで進んでいて、次に何をすべきかが書いてあります。
> 開発ルールは [AGENTS.md](AGENTS.md)。

言葉での意思伝達が難しいお子様（自閉症スペクトラム、発達障害、言語遅滞など）と、
その保護者・支援者のための絵カードコミュニケーション（AAC）アプリです。

絵カードをタップすると音声で読み上げ、カードを並べて文をつくることもできます。

## 主な機能

- **絵カードボード** — 5カテゴリ・40枚のプリセットカード
  - `きほん`（はい／いや／たすけて／ちょうだい／もっと／おわり／まって／ありがとう）
  - `きもち` / `たべもの` / `あくしょん` / `ばしょ`
- **おしゃべりトレイ** — カードを並べて文を作り、まとめて読み上げ
- **オリジナルカード作成** — 写真・絵文字・文字のみの3タイプ
- **こえの調整** — 速度・高さ・キャラクターボイスの選択
- **保護者確認（ペアレンタルゲート）** — 設定・課金は漢数字の計算問題の背後
- **広告なし** — お子様の誤タップを防ぐため、広告SDKを同梱していません
- **ココロプレミアム（買い切り）** — カード無制限 / 分析レポート / カードの表示切替

## 技術構成

| 項目 | 内容 |
|---|---|
| フレームワーク | Flutter (Dart SDK ^3.10.7) |
| 永続化 | Hive（端末内のみ。サーバー送信なし） |
| 音声合成 | flutter_tts |
| 課金 | in_app_purchase（買い切り・非消費型） |
| 広告 | なし（広告SDKを同梱していません） |
| 分析 | Firebase Analytics（任意） |
| 対応言語 | 日本語のみ（v1.0） |
| 配信 | v1.0 は iOS のみ（Androidは対応済みだが申請は後日） |

```
lib/
├── main.dart
└── src/
    ├── config/app_config.dart      # 外部キー・IDの集約（--dart-define で注入）
    ├── models/card_model.dart
    ├── providers/theme_provider.dart
    ├── services/
    │   ├── storage_service.dart    # Hive・プリセット定義・画像の永続化
    │   ├── purchase_service.dart   # 買い切り課金（in_app_purchase）
    │   └── tts_service.dart
    ├── screens/
    │   ├── main_navigation_screen.dart
    │   ├── comm_board_screen.dart  # ホーム（絵カードボード）
    │   ├── parent_gate_screen.dart # 保護者確認
    │   ├── settings_screen.dart
    │   ├── card_edit_screen.dart
    │   ├── custom_cards_screen.dart
    │   ├── card_visibility_screen.dart
    │   ├── insights_screen.dart
    │   └── legal_screen.dart       # プライバシーポリシー・利用規約・サブスク条件
    ├── analytics/analytics_manager.dart
    └── theme/aura_theme.dart
```

## 開発

**クラウド開発（推奨）** — GitHub の Code ボタン → Codespaces → Create codespace。
Flutter と Android SDK が入った状態で始められます。
できること・できないことは [docs/7_cloud_dev.md](docs/7_cloud_dev.md) を参照してください。

**ローカル**

```bash
flutter pub get
flutter run
```

コード生成（`card_model.g.dart` を更新する場合）:

```bash
dart run build_runner build --delete-conflicting-outputs
```

検証:

```bash
flutter analyze
flutter test
```

## 本番ビルド

```bash
flutter build appbundle --release
```

提出までの完全な手順は [docs/6_release_checklist.md](docs/6_release_checklist.md) を参照してください。

## ツール

| スクリプト | 用途 |
|---|---|
| [tool/asc_client.py](tool/asc_client.py) | App Store Connect API の共通クライアント |
| [tool/create_iap.py](tool/create_iap.py) | 買い切り商品の作成・価格設定・審査用スクショのアップロード |
| [tool/setup_app_metadata.py](tool/setup_app_metadata.py) | ストア掲載情報とスクリーンショットの登録 |
| [tool/create_profile.py](tool/create_profile.py) | App Store 配布用プロビジョニングプロファイルの作成 |
| [tool/check_signing.py](tool/check_signing.py) | App ID・証明書・プロファイルの確認（読み取りのみ） |
| [store_assets/build_screenshots.py](store_assets/build_screenshots.py) | 撮影したスクリーンショットをストア提出サイズへ変換 |
| [tool/capture_screenshots.sh](tool/capture_screenshots.sh) | エミュレータを操作してスクリーンショットを撮影 |
| [tool/with_secrets.sh](tool/with_secrets.sh) | 1Password からシークレットを読み込んで実行 |

## ドキュメント

| ファイル | 内容 |
|---|---|
| [docs/1_requirements_definition.md](docs/1_requirements_definition.md) | 要件定義 |
| [docs/2_development_guide.md](docs/2_development_guide.md) | 開発ガイド |
| [docs/3_test_plan.md](docs/3_test_plan.md) | テスト計画 |
| [docs/4_store_metadata_template.md](docs/4_store_metadata_template.md) | ストア掲載メタデータ |
| [docs/5_how_to_start.md](docs/5_how_to_start.md) | セットアップ手順 |
| [docs/6_release_checklist.md](docs/6_release_checklist.md) | **リリースチェックリスト** |
| [docs/7_cloud_dev.md](docs/7_cloud_dev.md) | クラウド開発環境（Codespaces） |
| [AGENTS.md](AGENTS.md) | 開発ルール・設計上の約束 |
| [STATUS.md](STATUS.md) | 進捗と次にやること |
