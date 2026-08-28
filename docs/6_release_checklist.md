# リリースチェックリスト — こころトーク v1.0.0

App Store / Google Play への提出手順と、提出前に必ず確認すべき項目をまとめたものです。

コード側の対応は完了しています。残っているのは **開発者アカウントの操作が必要な作業だけ** です。
「A. 提出前に必要な作業」を上から順に埋めれば提出できます。

---

## A. 提出前に必要な作業（開発者アカウント操作が必要）

### A-1. Androidアップロード鍵の作成 ★最重要

Google Play に提出するには、リリース署名鍵が必要です。
**この鍵とパスワードを紛失すると、以後アプリを更新できなくなります。**
必ずパスワードマネージャー等に保管してください。

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

作成した `.jks` をリポジトリの外（例: `~/keys/`）に置き、`android/key.properties` を作成します。

```properties
storePassword=（keystoreのパスワード）
keyPassword=（キーのパスワード）
keyAlias=upload
storeFile=（.jksへの絶対パス）
```

> `android/key.properties` と `*.jks` は `.gitignore` 済みです。**絶対にコミットしないでください。**
> 未配置のままビルドするとデバッグ鍵で署名され、Playにアップロードできません
> （その場合は Gradle が警告を出力します）。

CI（GitHub Actions）で使う場合は、`.jks` をBase64化して GitHub Secrets に登録します。

```bash
base64 -w 0 upload-keystore.jks
```

登録先: `ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`

### A-2. AdMob の本番IDを取得して設定

現状は Google の **テスト用ID** が既定値になっています。テストIDのまま公開すると
AdMobのポリシー違反（無効なトラフィック）となり、アカウント停止の対象になります。

AdMob管理画面で「こころトーク」をAndroid/iOSそれぞれ登録し、以下を取得します。

| 取得するID | 反映先 |
|---|---|
| アプリID (`ca-app-pub-xxx~yyy`) Android | Secrets `ADMOB_APP_ID_ANDROID`（`AndroidManifest.xml` に自動注入） |
| アプリID (`ca-app-pub-xxx~yyy`) iOS | `ios/Flutter/Release.xcconfig` の `ADMOB_APP_ID` を書き換え |
| バナー広告ユニットID Android | Secrets `ADMOB_BANNER_ANDROID` |
| バナー広告ユニットID iOS | Secrets `ADMOB_BANNER_IOS` |

> 広告ユニットIDが未設定のリリースビルドでは、テスト広告を出す代わりに**広告そのものを表示しません**
> （`AdManager.isBannerAdAvailable`）。設定漏れがあっても違反にはなりませんが、収益も発生しません。

### A-3. RevenueCat / サブスクリプション商品の設定

1. RevenueCat でプロジェクトを作成し、Android / iOS のAPIキーを取得
2. Entitlement を **`premium_entitlement`** という ID で作成（`AppConfig.premiumEntitlementId` と一致させること）
3. App Store Connect と Google Play Console の両方で、月額300円の自動更新サブスクリプション商品を作成
4. RevenueCat の Offering に上記商品を紐付け
5. APIキーを Secrets `RC_API_KEY_ANDROID` / `RC_API_KEY_IOS` に登録

> APIキーが未設定の場合、課金SDKは初期化されず、購入ボタンはエラーメッセージを返します（クラッシュはしません）。

### A-4. プライバシーポリシーの公開URLを用意

アプリ内には全文を同梱済み（設定 →「このアプリについて」）ですが、
**ストア掲載にはWeb上の公開URLが別途必須**です。

`lib/src/screens/legal_screen.dart` の `_privacyPolicyText` の内容をそのまま
GitHub Pages / Notion 等に掲載し、そのURLを

- App Store Connect の「App のプライバシーポリシーURL」
- Google Play Console の「プライバシーポリシー」
- Secrets `PRIVACY_POLICY_URL`

に登録してください。

### A-5. Firebase 設定ファイルの配置（任意）

Firebase Analytics を使う場合のみ必要です。

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

未配置でも**クラッシュせず、分析だけが無効化**されます（`AnalyticsManager` で握り潰し済み）。
不要であれば `firebase_core` / `firebase_analytics` を pubspec から外しても構いません。

### A-6. スクリーンショットの撮影

`design/output/` に既存のモックがありますが、**実機/シミュレータの実画面**での撮影を推奨します。

| # | 画面 | 見せたいこと |
|---|---|---|
| 1 | こころトーク（ボード） | 絵文字カードのグリッドとおしゃべりトレイ |
| 2 | 「きほん」カテゴリ | はい／いや／たすけて等のAAC中核語彙 |
| 3 | カード作成 | 写真・絵文字・文字の3タイプ |
| 4 | こころ分析レポート | よく使う言葉ランキング（プレミアム） |
| 5 | 保護者確認画面 | 子どもが設定に入れない安全設計 |

必要サイズ:
- iOS: 6.9インチ (1320×2868) と 6.5インチ (1242×2688)
- Android: 電話用 最低2枚 + フィーチャーグラフィック 1024×500

---

## B. ストア申請フォームの回答

### B-1. Apple App Store

| 項目 | 回答 |
|---|---|
| 年齢制限 | 4+ |
| カテゴリ | 教育 / メディカル（第2） |
| サードパーティ広告を含むか | **はい**（AdMob） |
| Kids Category への登録 | **登録しない**（3rd party広告と分析があるため要件を満たさない） |
| App Privacy: 収集するデータ | 「使用状況データ」「識別子」→ サードパーティ広告に使用 |
| 輸出コンプライアンス | 暗号化なし（`ITSAppUsesNonExemptEncryption=false` 設定済み・毎回の質問は出ません） |
| 審査メモ | 「設定画面は保護者確認（計算問題）の背後にあります。答えは画面に漢数字で表示される2つの数の和です」と記載 |

> **注意**: Kids Category に登録する場合、サードパーティ広告と分析は原則禁止です。
> 広告収益を優先するなら「教育」カテゴリでの通常申請を推奨します。

### B-2. Google Play

| 項目 | 回答 |
|---|---|
| コンテンツのレーティング | 全年齢対象 |
| ターゲット層 | 「子供と大人」を選ぶ場合は **ファミリー向けポリシー**への準拠が必要（広告SDKの認定が必須） |
| データセーフティ | 「デバイスID・広告ID」を収集/共有、「アプリのアクティビティ」を収集 |
| 広告を含むか | **はい** |
| 写真/カメラ権限の用途 | 「ユーザーが絵カード用の画像を選択するため」 |

> ターゲット層に13歳未満を含める場合、AdMobを**ファミリー向け認定広告SDK**として設定する必要があります。
> シンプルに進めるなら、対象年齢を「大人（保護者）向け」として申請するのが確実です。

---

## C. ビルドと配信

### C-1. ローカルでの本番ビルド

```bash
flutter build appbundle --release --dart-define=RC_API_KEY_ANDROID=goog_xxx --dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-xxx/yyy
```

生成物: `build/app/outputs/bundle/release/app-release.aab`

iOS（macOSが必要）:

```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist --dart-define=RC_API_KEY_IOS=appl_xxx --dart-define=ADMOB_BANNER_IOS=ca-app-pub-xxx/yyy
```

### C-2. CI経由での配信

GitHub Actions の `Build and Release` ワークフローを**手動実行**します
（自動pushトリガーは無効化済み）。Android は内部テストトラック、iOS は TestFlight に配信されます。

必要な GitHub Secrets:

```
ANDROID_KEYSTORE_BASE64   ANDROID_KEYSTORE_PASSWORD   ANDROID_KEY_ALIAS   ANDROID_KEY_PASSWORD
PLAY_STORE_JSON_KEY       ADMOB_APP_ID_ANDROID        ADMOB_BANNER_ANDROID
ADMOB_INTERSTITIAL_ANDROID  RC_API_KEY_ANDROID
MATCH_GIT_PRIVATE_KEY     MATCH_PASSWORD
ASC_API_KEY_ID            ASC_API_KEY_ISSUER          ASC_API_KEY_CONTENT
ADMOB_BANNER_IOS          ADMOB_INTERSTITIAL_IOS      RC_API_KEY_IOS
PRIVACY_POLICY_URL
```

---

## D. 実機での動作確認（提出前に必ず）

コードは静的解析・自動テストを通過していますが、以下は**実機でしか確認できません**。

- [ ] 日本語TTSが実際に発話する（Android: Google TTSの日本語データ、iOS: Siri音声）
- [ ] カードタップ時の振動が動作する
- [ ] カメラ／写真ライブラリの許可ダイアログに日本語の説明文が出る
- [ ] 写真から作ったカードが、**アプリ再起動後も**表示される
- [ ] 保護者確認を突破して設定画面に入れる
- [ ] バナー広告が表示される（本番ID設定後）
- [ ] サンドボックス環境で購入と「復元する」が動作する
- [ ] プレミアム加入後に広告が消える

---

## E. 提出後

`/app-store-analytics` で公開後のインストール数・レビュー・課金状況を確認できます。
