# リリースチェックリスト — こころトーク v1.0.0

App Store / Google Play への提出手順と、提出前に必ず確認すべき項目をまとめたものです。

**v1.0 の方針**
- **広告なし** — お子様の誤タップを防ぐため、広告SDKを一切同梱していません。
- **買い切りのみ** — 収益はココロプレミアム（600円・非消費型）の1商品だけです。
- **日本語・日本のみ** — 多言語対応は v1.0 リリース完了後に着手します（F章）。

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

### A-2. アプリ内課金（買い切り）商品の登録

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

### A-3. プライバシーポリシー／サポートページの公開 ✅ 公開済み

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

### A-4. Firebase 設定ファイルの配置（任意）

Firebase Analytics を使う場合のみ必要です。

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

未配置でも**クラッシュせず、分析だけが無効化**されます（`AnalyticsManager` で握り潰し済み）。
不要であれば `firebase_core` / `firebase_analytics` を pubspec から外しても構いません。

### A-5. スクリーンショットの撮影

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
| 販売地域 | **日本のみ**（v1.0。多言語対応後に拡大） |
| 年齢制限 | 4+ |
| カテゴリ | 教育 / メディカル（第2） |
| アプリ内課金 | **あり**（買い切り・非消費型 1件） |
| サードパーティ広告を含むか | **いいえ**（広告SDKを同梱していません） |
| App Privacy: 収集するデータ | 「使用状況データ」のみ（Firebase Analytics・トラッキングには使用しない） |
| 輸出コンプライアンス | 暗号化なし（`ITSAppUsesNonExemptEncryption=false` 設定済み・毎回の質問は出ません） |
| 審査メモ | 「設定画面は保護者確認（計算問題）の背後にあります。答えは画面に漢数字で表示される2つの数の和です」と記載 |

> **Kids Category について**: 広告を削除したことで、Kids Category への申請が現実的な選択肢になりました。
> ただし Kids Category では**第三者の分析SDKも原則不可**のため、登録する場合は
> Firebase Analytics も外す必要があります（`AnalyticsManager` は握り潰し実装なので、
> pubspec から `firebase_core` / `firebase_analytics` を削除するだけで動作します）。
> Kids Category は審査が厳しく差し戻しも多いため、**v1.0 は「教育」カテゴリでの通常申請を推奨**します。

### B-2. Google Play

| 項目 | 回答 |
|---|---|
| 販売地域 | **日本のみ**（v1.0） |
| コンテンツのレーティング | 全年齢対象 |
| 広告を含むか | **いいえ** |
| アプリ内購入 | **あり**（買い切り） |
| データセーフティ | 「アプリのアクティビティ（アプリ内の操作）」を収集・共有なし。広告IDの収集はなし |
| 写真/カメラ権限の用途 | 「ユーザーが絵カード用の画像を選択するため」 |
| ターゲット層 | 広告がないため「子供と大人」を選んでもファミリー向け広告SDKの認定は不要です |

---

## C. ビルドと配信

### C-1. ローカルでの本番ビルド

```bash
flutter build appbundle --release
```

生成物: `build/app/outputs/bundle/release/app-release.aab`

iOS（macOSが必要）:

```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist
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
- [ ] サンドボックス環境で購入と「復元する」が動作する
- [ ] 購入画面にストアの価格（600円等）が正しく表示される
- [ ] アプリ内のどこにも広告が表示されない

---

## E. 提出後

`/app-store-analytics` で公開後のインストール数・レビュー・課金状況を確認できます。

---

## F. 次のステップ：他国向け対応（v1.1 以降）

v1.0 は日本語のみ・日本のみでの配信です。海外展開時に必要な作業を記録しておきます。

### F-1. 現状（v1.0 時点）
- UI文言はすべて Dart ソースに日本語でハードコード
- `MaterialApp` は `locale: Locale('ja')` で日本語固定
- プリセットカード40枚の名称が日本語（読み上げテキストも兼ねる）
- TTS は `ja-JP` 固定。ボイス判定のキーワードも日本語話者向け
- カテゴリ名（きほん／きもち／たべもの／あくしょん／ばしょ）が識別子として
  Hive とロジックの両方で使われている

### F-2. 対応が必要な箇所
1. **文言の外部化** — `flutter_localizations` は導入済みなので、`l10n.yaml` と
   ARBファイル（`app_ja.arb` / `app_en.arb`）を追加し、ハードコード文字列を差し替える
2. **カテゴリの識別子と表示名の分離** — 現在は日本語文字列がそのままキーになっているため、
   `basic` / `feeling` / `food` / `action` / `place` のような言語非依存のIDへ移行する
   （既存ユーザーのHiveデータ移行が必要。`presetVersion` の仕組みで対応可能）
3. **プリセットカードの多言語化** — `presetCardDefinitions` に言語別の名称を持たせる
4. **TTSの言語追従** — 端末ロケールに応じて `setLanguage` を切り替える
5. **ストア掲載情報** — 英語のメタデータは
   [4_store_metadata_template.md](4_store_metadata_template.md) に用意済み

### F-3. 進め方の目安
まず英語（en）のみを追加して2言語構成で検証し、そのうえで対象国を広げるのが安全です。
AAC アプリは各国の療育現場で使われる語彙が異なるため、
プリセットカードは翻訳ではなく**その言語圏向けに選び直す**ことを推奨します。
