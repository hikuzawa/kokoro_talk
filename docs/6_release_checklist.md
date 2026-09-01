# リリースチェックリスト — こころトーク v1.0.0

App Store への提出手順と、提出前に必ず確認すべき項目をまとめたものです。

**v1.0 の方針**
- **iOS のみ提出** — Android（Google Play）は今回申請しません。コードと設定は対応済みのまま
  据え置き、申請する時点で G章の作業だけ行えば出せる状態にしてあります。
- **広告なし** — お子様の誤タップを防ぐため、広告SDKを一切同梱していません。
- **買い切りのみ** — 収益はココロプレミアム（600円・非消費型）の1商品だけです。
- **日本語・日本のみ** — 多言語対応は v1.0 リリース完了後に着手します（F章）。

コード側の対応は完了しています。残っているのは **開発者アカウントの操作が必要な作業だけ** です。
「A. 提出前に必要な作業」を上から順に埋めれば提出できます。

---

## A. 提出前に必要な作業

**実施済み（API経由で設定）**
- ✅ アプリ内課金（買い切り600円）の登録・価格・審査用スクショ (A-1 / A-5)
- ✅ プライバシーポリシー／サポートページの公開と ASC への登録 (A-2)
- ✅ ストア掲載情報（表示名・サブタイトル・説明文・キーワード・プロモ文・URL）
- ✅ スクリーンショット **21枚**（iPhone 6.9" / 6.5" / iPad 13" 各7枚）
- ✅ バージョン 1.0.0 の作成
- ✅ 価格（無料）・カテゴリ（教育／メディカル）・コンテンツ配信権・年齢制限（4+）
- ✅ 署名（プロビジョニングプロファイル作成 + Secret 登録）
- ✅ TestFlight 配信（build 124）と内部テストグループへの割り当て・テスター登録

**残っている作業**
1. **実機での動作確認** ← TestFlight から入れて確認してください
2. **Sandbox テスターの作成**（TestFlightでの確認には不要。任意）
   TestFlight の購入は無料で、テスター自身の Apple ID をそのまま使えます。
   Sandbox アカウントが要るのは以下の場合だけです。
   - Xcode から直接ビルドして購入を試すとき
   - 一度購入した状態をリセットして「未購入」から試し直したいとき
     （買い切り商品は同じ Apple ID では購入済みのままになるため）

   作る場合: App Store Connect > ユーザーとアクセス > Sandbox > テスター
   **地域は「日本」に**してください（他国だと価格が現地通貨で表示されます）。
3. **アプリのプライバシー（データ収集の申告）**（API無し・画面での作業）
   収集するのは Firebase Analytics の「使用状況データ」のみ。
   広告は入れていないため、広告IDの収集・トラッキングは「いいえ」。
4. 商品の `state` が `MISSING_METADATA` のままの点を画面で確認 (A-1)
5. 審査への提出

> **提出は実機確認のあとにしてください。**
> また、審査提出時は **バージョンとIAPの両方が「提出準備完了」に並んでいるか**を
> 必ず確認してください（G章の下に注意点あり）。

---

### A-1. アプリ内課金（買い切り）商品の登録 ✅ 登録済み

GarageNote と同じく `in_app_purchase`（Flutter公式プラグイン）で実装しています。
**RevenueCat などの外部サービスは使いません。APIキーの発行も不要です。**

App Store Connect への登録は **実行済み**です。

| 項目 | 値 | 状態 |
|---|---|---|
| 商品ID | `com.hikuzawa.kokorotalk.premium` | 登録済み (id=6806673216) |
| タイプ | 非消費型 (Non-Consumable) | 設定済み |
| 参照名（内部管理用） | `Kokoro Premium` | 設定済み |
| 表示名（日本語） | `ココロプレミアム` | 設定済み |
| 説明（日本語） | カードが無制限に。分析レポートと表示切替も使えます。買い切りです。 | 設定済み |
| 価格 | 600円 | 設定済み |
| 審査メモ | 保護者確認の通り方を記載 | 設定済み |
| 審査用スクリーンショット | `premium_dialog.png` | アップロード済み |

> **1点だけ確認をお願いします。**
> API から見える必須項目はすべて設定済みですが、商品の `state` が
> `MISSING_METADATA` のままです。確認した内容:
>
> | 項目 | 状態 |
> |---|---|
> | 参照名 / 商品ID / 種別 / 審査メモ | 設定済み |
> | 日本語ローカライズ（アプリの主要言語 `ja` と一致） | 設定済み |
> | 価格（600円・日本ベース） | 設定済み |
> | 審査用スクリーンショット | `assetDeliveryState = COMPLETE` |
>
> APIから設定できる項目に不足はありません。新規アプリの初回リリースでは、
> 商品を最初のバージョンに紐付けて一緒に提出するまでこの状態が続くのが
> 通常ですが、断定はできません。App Store Connect の画面を開けば
> 不足項目が明示されるので、そこだけ確認してください。

再実行する場合（何度実行しても同じ結果になります）:

#### 自動登録（推奨）#### 自動登録（推奨）

登録済みの App Store Connect API キーを使って、GitHub Actions から作成できます。
何度実行しても同じ結果になります（既にあればスキップ、ローカライズのみ更新）。

1. GitHub の Actions タブ → **Create In-App Purchase (買い切り商品の登録)**
2. まず `dry_run = true`（既定）のまま実行し、アプリと商品の現状を確認
   （価格・スクリーンショットの有無、ローカライズ一覧などを表示します）
3. 変更が必要なら `dry_run = false` で再実行

ローカルから実行する場合:

```bash
pip install pyjwt cryptography requests
export APP_STORE_CONNECT_API_KEY_ID=...
export APP_STORE_CONNECT_API_KEY_ISSUER=...
export APP_STORE_CONNECT_API_KEY_CONTENT="$(cat AuthKey_XXXX.p8)"
python tool/create_iap.py --dry-run   # 確認
python tool/create_iap.py             # 実行
```

スクリプトが行うこと（[tool/create_iap.py](../tool/create_iap.py)）:
1. Bundle ID `com.hikuzawa.kokorotalk` からアプリを特定
2. 非消費型の商品を作成（審査担当者向けに保護者確認の通り方も `reviewNote` に記載）
3. 日本語の表示名・説明を登録
4. 日本の価格ポイントから600円を探して価格スケジュールを作成
5. 審査用スクリーンショットをアップロード（予約→送信→確定の3段階）

スクリプトは **審査用スクリーンショットのアップロードまで行います**
（`store_assets/iap_review/premium_dialog.png`）。既に設定済みならスキップします。

#### 手動で登録する場合

App Store Connect → App内課金 → 「App内課金を作成」から、上の表のとおり登録します。

#### 共通の注意

価格はストア側で設定した金額が購入画面にそのまま表示されます
（`ProductDetails.price` を使用）。ストアから取得できなかった場合のみ
`AppConfig.premiumFallbackPriceLabel`（現在 **600円**）が表示されるため、
ストアで設定した価格と一致させてください。

> **審査時の注意**: 商品が「審査の準備完了」状態になっていないと、審査担当者の端末で
> 購入ボタンが押せず、リジェクトされます。ビルド提出と同時に商品も審査に出してください。

### A-2. プライバシーポリシー／サポートページの公開 ✅ 公開済み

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

- GitHub Secrets `PRIVACY_POLICY_URL` → ✅ 登録済み
- App Store Connect の「App のプライバシーポリシーURL」→ プライバシーポリシーのURL（**要設定**）
- App Store Connect の「サポートURL」→ サポートのURL（**要設定**）

### A-3. Firebase 設定ファイルの配置（任意）

Firebase Analytics を使う場合のみ必要です。

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

未配置でも**クラッシュせず、分析だけが無効化**されます（`AnalyticsManager` で握り潰し済み）。
不要であれば `firebase_core` / `firebase_analytics` を pubspec から外しても構いません。

### A-4. スクリーンショット ✅ 撮影・生成済み

Androidエミュレータで**実際のアプリを操作して撮影**したものを `store_assets/` に用意しました
（モックアップではなく実画面です）。

| サイズ | フォルダ | 枚数 |
|---|---|---|
| 6.9インチ (1320×2868) | `store_assets/6.9-inch/` | 7枚 |
| 6.5インチ (1242×2688) | `store_assets/6.5-inch/` | 7枚 |

内容と並び順:

1. `board` — きほんカテゴリの絵カードボード
2. `sentence` — 「おみず ちょうだい」を組み立てた状態
3. `feelings` — きもちカテゴリ
4. `parent_gate` — 保護者確認（安全設計のアピール）
5. `card_edit` — オリジナルカードの作成
6. `insights` — こころ分析レポート（プレミアム）
7. `visibility` — カードの表示・非表示（プレミアム）

撮り直す場合は `store_assets/raw/` に 1320×2868 で撮影して置き、以下を実行します。

```bash
python store_assets/build_screenshots.py
```

撮影手順（Androidエミュレータ）:

```bash
adb shell wm size 1320x2868 && adb shell wm density 480
adb exec-out screencap -p > store_assets/raw/board.png
adb shell wm size reset && adb shell wm density reset
```

> **6と7はプレミアム機能の画面です。** 撮影時だけ `StorageService.isPremium()` を
> `true` にして撮り、その後コードは元に戻してあります（リポジトリには残っていません）。

### A-5. アプリ内課金の審査用スクリーンショット ✅ 用意済み（アップロードも自動）

`store_assets/iap_review/premium_dialog.png`（1320×2868）

価格「￥600」が表示され、購入ボタンが有効な状態の購入画面です。
**A-1 のスクリプト／ワークフローが自動でアップロードします**ので、手動作業は不要です。

> **撮影方法について**: 撮影時点ではまだ商品をストアに登録していないため、
> `PurchaseService` のストア応答だけを一時的にスタブして撮影しました
> （ASC に設定する予定の 600円 をそのまま返す形）。
> **UIは本物**で、商品登録後に実際に表示される内容と一致します。
> スタブしたコードは撮影後に元へ戻してあり、リポジトリには残っていません。
>
> A-1 で商品を登録したあとに実機で開けば同じ画面になります。
> 気になる場合はそのタイミングで撮り直してください。

---

### A-9. APIでは埋まらず、提出直前に判明した項目（2026-09-01 追記）

`reviewSubmissionItems` に追加しようとして「この資源は審査できない」と
返されたときは、次を疑う。**画面上はどれも空欄に見えない。**

| 項目 | 症状 | 確認方法 |
|---|---|---|
| **copyright** | バージョンが `not in valid state` | `GET /v1/appStoreVersions/{id}` の `copyright` が `None` |
| **審査の連絡先** | 同上 | `GET /v1/appStoreVersions/{id}/appStoreReviewDetail` が `data: null`（リソースごと無い） |
| **配信する国・地域** | 審査は通るがストアに並ばない | `GET /v1/apps/{id}/appAvailabilityV2` が **404**。設定済みなら200 |
| **バージョンにビルド未紐づけ** | 同上 | `GET /v1/appStoreVersions/{id}/build` が `null` |

**切り分けは、提出実績のあるアプリと属性を突き合わせるのが速い。**
同じアカウントの公開済みアプリで同じエンドポイントを叩き、
値が入っている項目・404 にならない項目と比較する。
「404 だから API が使えない」ではなく「未設定だから404」のことがある。

### A-10. 課金商品は API 単独では審査に出せない

`POST /v1/inAppPurchaseSubmissions` は、**最初のバージョンではまだ**
409（`not in a valid state`）になる。`reviewSubmissionItems` にも
`inAppPurchase` 系の関連は無い。

つまり **API で作った提出物には、バージョンしか入らない。**
そのまま提出すると Guideline 2.1(b)（IAPが審査に含まれていない）になる。

**最初のバージョンは、App Store Connect の画面から提出する。**
「審査用に追加」の画面で、提出準備完了の項目に
**バージョンと課金商品の両方が並んでいること**を目視してから押す。

## B. ストア申請フォームの回答

### B-1. Apple App Store（v1.0 の提出先）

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

---

## C. ビルドと配信

### C-1. ローカルでの本番ビルド（iOS / macOSが必要）

```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist
```

生成物: `build/ios/ipa/*.ipa`

> Android用のAAB（`flutter build appbundle --release`）もビルドは通りますが、
> 署名鍵が未配置のためデバッグ鍵で署名されます。詳細は G章。

### C-2. CI経由での配信

ワークフローは2本あります（どちらも手動実行）。**v1.0 で使うのは iOS の方だけです。**

| ワークフロー | 対象 | 配信先 | v1.0での使用 |
|---|---|---|---|
| `iOS Auto Release to App Store` | iOS | TestFlight | **配信実績あり** |
| `Setup App Store Metadata` | iOS | ASC 掲載情報 | 実行済み |
| `Create In-App Purchase` | iOS | ASC 課金商品 | 実行済み |
| `Create iOS Provisioning Profile` | iOS | 署名 | 実行済み |
| `Check iOS Signing` | iOS | 署名状況の確認（読み取りのみ） | 診断用 |
| `Build and Release (Android)` | Android | Google Play 内部テスト | 使いません（G章） |

> **iOS署名について（ハマりどころ）**: 当初 `IOS_PROVISION_BASE64` には
> 別アプリ（`com.hikuzawa.focus-sound-mixer`）のプロファイルが入っており、
> さらに `project.pbxproj` と `ExportOptions.plist` にも
> `App Store Profile` という別アプリのプロファイル名がハードコードされていました。
> こころトーク用のプロファイル `kokoro-talk app store` を作成し、
> 3ファイルすべてを更新して解決しています。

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

**v1.0（iOS）で追加が必要なSecrets**:

```
PRIVACY_POLICY_URL
```

```bash
gh secret set PRIVACY_POLICY_URL --repo hikuzawa/kokoro_talk --body "https://hikuzawa.github.io/kokorotalk.html"
```

> `ANDROID_KEYSTORE_*` は Android を申請する時点で登録します（G章）。

---

## D. 実機での動作確認（提出前に必ず）

コードは静的解析・自動テストを通過していますが、以下は**実機でしか確認できません**。

- [ ] 日本語TTSが実際に発話する（Android: Google TTSの日本語データ、iOS: Siri音声）
- [ ] カードタップ時の振動が動作する
- [ ] カメラ／写真ライブラリの許可ダイアログに日本語の説明文が出る
- [ ] 写真から作ったカードが、**アプリ再起動後も**表示される
- [ ] 保護者確認を突破して設定画面に入れる
- [ ] 購入と「復元する」が動作する
      （TestFlightでは無料で購入でき、Sandboxアカウントは不要。
      　ただし買い切りのため、一度購入すると同じApple IDでは購入済みのままになります）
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

---

## G. Android（Google Play）— 今回は申請しません

v1.0 では **iOS のみ**を提出します。Android 側のコードと設定（署名設定・権限・課金）は
すでに対応済みで、そのまま据え置いています。申請する段になったら、この章の作業だけ行えば出せます。

> **現状**: `android/key.properties` が未配置のため、リリースビルドはデバッグ鍵で署名されます
> （Gradle が警告を出します）。ローカルでの動作確認には使えますが、Playにはアップロードできません。
> GitHub Actions の `Build and Release (Android)` ワークフローも、鍵のSecretsが未登録のため
> 実行しても提出可能なAABにはなりません。**Androidを申請するまでは実行しないでください。**

### G-1. Androidアップロード鍵の作成 ★最重要（既存のものがありません）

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

### G-2. Google Play 申請フォームの回答

| 項目 | 回答 |
|---|---|
| 販売地域 | **日本のみ**（v1.0） |
| コンテンツのレーティング | 全年齢対象 |
| 広告を含むか | **いいえ** |
| アプリ内購入 | **あり**（買い切り） |
| データセーフティ | 「アプリのアクティビティ（アプリ内の操作）」を収集・共有なし。広告IDの収集はなし |
| 写真/カメラ権限の用途 | 「ユーザーが絵カード用の画像を選択するため」 |
| ターゲット層 | 広告がないため「子供と大人」を選んでもファミリー向け広告SDKの認定は不要です |

### G-3. Android特有の注意点

- 買い切り商品（`com.hikuzawa.kokorotalk.premium`）は Play Console 側でも
  「1回限りの購入」として別途登録が必要です。iOS の登録は流用されません。
  `tool/create_iap.py` は App Store Connect 専用のため、Play 側は
  Play Console から手動で登録してください（収益化 > アプリ内アイテム > アプリ内商品）。
- Play では、内部テストトラックにAABをアップロードしないと商品情報を取得できません。
  実機での購入テストはアップロード後になります。

---

## H. 審査提出時の落とし穴（姉妹アプリでの実例）

GarageNote が実際に却下された経緯からの申し送りです。

### H-1. IAPがバージョンと一緒に提出されない
一度却下されたバージョンを「審査内容を更新」→「App Reviewに再提出」で再送すると、
**そのバージョン単体の提出スレッドが作られ、IAPが含まれません。**
IAP側は「審査準備完了」のまま何度再提出しても含まれません。

直し方: 却下スレッドのページから「提出をキャンセル」してバージョンをフリーに戻し、
バージョンページの「審査用に追加」を押すと
「既存の下書き（IAPが入っている方）」か「新しい提出物を作成」かを選べるので、
**既存の下書きを選ぶ**。「提出準備完了の項目」にバージョンとIAPの2件が並べば正しい状態です。

### H-2. ATT（トラッキング許可）の文言
`NSUserTrackingUsageDescription` を入れておきながら ATT を実装していないと、
「ダイアログが出ない」として却下されます。

**こころトークは広告もトラッキングも行わないため、このキーは入れていません。**
将来この方針を変えない限り、追加しないでください。

### H-3. IAPの「販売地域」を設定し忘れると詰む

商品を作成しただけでは販売地域が設定されず、
`/v2/inAppPurchases/{id}/inAppPurchaseAvailability` が 404 になります。
この状態だと:

- 商品の状態が `MISSING_METADATA` のまま（何が足りないか画面でも分かりにくい）
- ストアから正しい通貨で価格が返らない（日本のアカウントでもドル表記になった）

`availableInAllTerritories` は `inAppPurchases` の属性としては拒否されるため、
別リソース `/v1/inAppPurchaseAvailabilities` で設定する必要があります。
`tool/create_iap.py` は対応済みです。

### H-4. 公開後のメタデータ編集には制約がある
公開済みバージョンのマーケティングURL等は編集できなくなります。
初回提出前に埋めておくのが確実です。
