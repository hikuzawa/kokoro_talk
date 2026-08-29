# リリースチェックリスト — こころトーク v1.0.0

App Store / Google Play への提出手順と、提出前に必ず確認すべき項目をまとめたものです。

コード側の対応は完了しています。残っているのは **開発者アカウントの操作が必要な作業だけ** です。
「A. 提出前に必要な作業」を上から順に埋めれば提出できます。

---

## A. 提出前に必要な作業（開発者アカウント操作が必要）

### A-1. Androidアップロード鍵の作成 ★最重要（既存のものがありません）

> 端末内・他プロジェクトを検索しましたが、`*.jks` は `~/.android/debug.keystore`（デバッグ用）
> しか見つかりませんでした。TimeHack も `key.properties` 方式のコードは入っているものの
> 実ファイルは存在せず、Codemagic の Androidワークフローも署名設定なしで
> `flutter build appbundle --release` を実行するだけです。
> つまり **Androidのストア配信はこれが初回** で、流用できる鍵はありません。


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

### A-2. AdMob でアプリを登録してIDを取得

> **APIキーの発行は不要です。** AdMobに「APIキー」はありません。
> 管理画面でアプリを登録すると、アプリIDと広告ユニットIDが自動的に払い出されます。

AdMobのパブリッシャーアカウントは既にお持ちです（`pub-2605108020912009`）。
`hikuzawa.github.io/app-ads.txt` も同じパブリッシャーIDで公開済みのため、**変更不要**です。

必要なのは「こころトーク」を**新しいアプリとしてAdMobに登録**することだけです
（TimeHackの `ca-app-pub-2605108020912009~1245090757` は別アプリのIDなので流用できません）。

AdMob管理画面で Android/iOS それぞれ登録し、以下を取得します。

| 取得するID | 反映先 |
|---|---|
| アプリID (`ca-app-pub-xxx~yyy`) Android | Secrets `ADMOB_APP_ID_ANDROID`（`AndroidManifest.xml` に自動注入） |
| アプリID (`ca-app-pub-xxx~yyy`) iOS | `ios/Flutter/Release.xcconfig` の `ADMOB_APP_ID` を書き換え |
| バナー広告ユニットID Android | Secrets `ADMOB_BANNER_ANDROID` |
| バナー広告ユニットID iOS | Secrets `ADMOB_BANNER_IOS` |

> 広告ユニットIDが未設定のリリースビルドでは、テスト広告を出す代わりに**広告そのものを表示しません**
> （`AdManager.isBannerAdAvailable`）。設定漏れがあっても違反にはなりませんが、収益も発生しません。

### A-3. アプリ内課金（買い切り）商品の登録

GarageNote と同じく `in_app_purchase`（Flutter公式プラグイン）で実装しています。
**RevenueCat などの外部サービスは使いません。APIキーの発行も不要です。**
やることはストア側で商品を1つ登録するだけです。

商品ID（両ストア共通・コード側と一致させること）:

```
com.hikuzawa.kokorotalk.premium
```

| ストア | 商品タイプ | 登録場所 |
|---|---|---|
| App Store Connect | **非消費型 (Non-Consumable)** | App内課金 > App内課金を作成 |
| Google Play Console | **1回限りの購入 (One-time product)** | 収益化 > アプリ内アイテム > アプリ内商品 |

価格はストア側で設定した金額が購入画面にそのまま表示されます
（`ProductDetails.price` を使用）。ストアから取得できなかった場合のみ
`AppConfig.premiumFallbackPriceLabel`（現在 **600円**）が表示されるため、
ストアで設定した価格と一致させてください。

> **審査時の注意**: 商品が「審査の準備完了」状態になっていないと、審査担当者の端末で
> 購入ボタンが押せず、リジェクトされます。ビルド提出と同時に商品も審査に出してください。
> Android は、内部テストトラックにアップロード済みでないと商品情報を取得できません。

### A-4. プライバシーポリシー／サポートページの公開 ✅ 公開済み

TimeHack・GarageNote と同じ `hikuzawa/hikuzawa.github.io` の形式に合わせて、
2ページを作成済みです（`style.css` を共用、Service Provider は Aito Takazawa、
連絡先は aito.hikuzawa@gmail.com）。

| 用途 | URL | 状態 |
|---|---|---|
| プライバシーポリシー | https://hikuzawa.github.io/kokorotalk.html | 公開済み (200) |
| サポート | https://hikuzawa.github.io/kokorotalk-support.html | 公開済み (200) |

TimeHackの雛形との差分として、アプリ内課金（買い切り・決済はApple/Googleが管理）、
端末内のみのデータ保存、カメラ/写真の用途、保護者確認について追記し、
日本語版も併記しています。

あとは各コンソールへ登録するだけです。

- App Store Connect の「App のプライバシーポリシーURL」→ プライバシーポリシーのURL
- App Store Connect の「サポートURL」→ サポートのURL
- Google Play Console の「プライバシーポリシー」→ プライバシーポリシーのURL
- GitHub Secrets `PRIVACY_POLICY_URL` → プライバシーポリシーのURL

```bash
gh secret set PRIVACY_POLICY_URL --repo hikuzawa/kokoro_talk --body "https://hikuzawa.github.io/kokorotalk.html"
```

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
| アプリ内課金 | **あり**（買い切り・非消費型 1件） |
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
flutter build appbundle --release --dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-xxx/yyy
```

生成物: `build/app/outputs/bundle/release/app-release.aab`

iOS（macOSが必要）:

```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist --dart-define=ADMOB_BANNER_IOS=ca-app-pub-xxx/yyy
```

### C-2. CI経由での配信

ワークフローは2本に整理しました（どちらも手動実行）。

| ワークフロー | 対象 | 配信先 |
|---|---|---|
| `Build and Release (Android)` | Android | Google Play 内部テスト |
| `iOS Auto Release to App Store` | iOS | TestFlight |

> **iOSについて**: 以前 `build_and_release.yml` にあった fastlane `match` を使うiOSジョブは削除しました。
> `hikuzawa/ios-certificates` リポジトリが**空**で、`MATCH_PASSWORD` などのSecretsも
> 登録されていないため、実行しても必ず失敗する状態だったためです。
> 実際に登録済みの `IOS_P12_BASE64` / `IOS_PROVISION_BASE64` を使う
> `release_ios.yml` が正しいiOSリリース経路です。

**登録済みのSecrets**（確認済み）:

```
APP_STORE_CONNECT_API_KEY_ID   APP_STORE_CONNECT_API_KEY_ISSUER   APP_STORE_CONNECT_API_KEY_CONTENT
IOS_P12_BASE64   IOS_P12_PASSWORD   IOS_PROVISION_BASE64   IOS_KEYCHAIN_PASSWORD
PLAY_STORE_JSON_KEY
```

**未登録で、追加が必要なSecrets**:

```
ANDROID_KEYSTORE_BASE64   ANDROID_KEYSTORE_PASSWORD   ANDROID_KEY_ALIAS   ANDROID_KEY_PASSWORD
ADMOB_APP_ID_ANDROID      ADMOB_BANNER_ANDROID        ADMOB_INTERSTITIAL_ANDROID
ADMOB_BANNER_IOS          ADMOB_INTERSTITIAL_IOS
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
- [ ] プレミアム購入後に広告が消える
- [ ] 購入画面にストアの価格（600円等）が正しく表示される

---

## E. 提出後

`/app-store-analytics` で公開後のインストール数・レビュー・課金状況を確認できます。
