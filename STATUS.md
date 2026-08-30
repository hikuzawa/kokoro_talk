# こころトーク — 現在の状況

**最終更新: 2026-08-30**

セッションを始めるときは、まずこのファイルを読むこと。
クラウドや携帯からのセッションは前後の文脈が無い状態で始まるため、
ここに「いまどこまで進んだか」と「次にやること」を残している。

---

## 一行でいうと

**v1.0.0（iOS・日本のみ）を TestFlight に配信済み。実機確認の結果待ち。**
購入画面の価格がドル表記になる問題を追っている最中。

---

## 次にやること

1. **TestFlight の build 125 を実機に入れて確認する** ← いまここ
   - 購入画面の価格が「600円」になっているか
     （ドルのままなら、画面に出る通貨コードを控える）
   - 日本語TTSが発話するか
   - カードタップ時の振動
   - カメラ／写真の権限ダイアログに日本語の説明が出るか
   - 写真から作ったカードが、アプリ再起動後も表示されるか
   - 設定 →「お問い合わせ・よくある質問」でサポートページが開くか
2. **アプリのプライバシー（データ収集の申告）** を App Store Connect の画面で入力
   （APIが無いため手作業。収集は Firebase Analytics の使用状況データのみ。
   　広告なしなので広告ID・トラッキングは「いいえ」）
3. 審査へ提出

---

## 追いかけている問題

### 購入画面の価格がドル表記になる

TestFlight で確認したところ、`600円` ではなくドルで表示された。

**判明していること**

| 確認項目 | 結果 |
|---|---|
| Apple ID の国・地域 | 日本（ユーザー確認済み） |
| 課金商品の価格の基準地域 | JPN・600円（正しい） |
| 課金商品の販売地域 | **未設定だった → 日本を設定して修正済み** |
| アプリ本体の価格の基準地域 | **USA だった → JPN に修正済み** |

2つの設定漏れを直した結果、商品の状態は
`MISSING_METADATA` → `READY_TO_SUBMIT` に変わった。
**価格表示が直ったかは未確認。**

**次の確認方法**

build 125 以降は、日本円以外のときに購入画面へ通貨コード（`USD` 等）を
表示するようにしてある。時間を置いてから（Apple 側の反映に数分〜数時間かかる）
アプリを再起動して開く。それでもドルなら通貨コードを控えて報告する。

---

## キーについて（2026-08-30 更新）

App Store Connect の API キーは**アカウント全体**に対して発行されるもので、
アプリごとには分かれていない。他プロジェクトと同じものを参照する。

| 用途 | 1Password の参照 | 備考 |
|---|---|---|
| ビルド・配信 | `op://release-secrets/app-store-connect-api-key/*` | **このプロジェクトが使うのはこちら** |
| 売上レポート | 別キー（Finance 権限） | ビルド用キーで叩くと 403 |

**このリポジトリの GitHub Secrets には、以前 失効済みの古いキーが入っていた。**
2026-08-30 に現役キーへ登録し直し済み。同じことが起きたときに気づけるよう、
`tool/asc_client.py` は 401 / 403 で確認すべき点を表示するようにした。

### クラウドから `tool/*.py` は実行できない

`api.appstoreconnect.apple.com` がクラウド環境では既定で塞がれている（403）。
**シークレット欄に鍵を登録しても状況は変わらないので、登録しなくてよい。**

App Store Connect を触りたいときは、GitHub Actions の手動実行ワークフローを使う。
8つのツールすべてに対応するものが用意してある（一覧は
[docs/7_cloud_dev.md](docs/7_cloud_dev.md) の3章）。

```bash
gh workflow run "Check TestFlight (配信状態の確認)" --repo hikuzawa/kokoro_talk
```

手元の Windows からなら `tool/with_secrets.sh python tool/xxx.py` で直接叩ける。

---

## 済んでいること

### アプリ本体

- 絵カード40枚（きほん／きもち／たべもの／あくしょん／ばしょ）を絵文字で表示
- センテンス組み立てと読み上げ
- 保護者確認（漢数字の計算）を設定タブの手前に配置
- 買い切り課金（`in_app_purchase`・600円・非消費型）
- 広告は非搭載
- iPad対応（画面幅に応じて2〜4列）
- プライバシーポリシー・利用規約・購入条件をアプリ内に同梱
- アプリ内にメールアドレスは載せず、サポートページへ誘導

### App Store Connect（API経由で設定済み）

- 掲載情報（表示名・サブタイトル・説明文・キーワード・プロモ文・URL）
- スクリーンショット21枚（iPhone 6.9" / 6.5" / iPad 13" 各7枚）
- 買い切り商品（600円・日本語ローカライズ・審査用スクショ・販売地域）
- 価格（無料）・カテゴリ（教育／メディカル）・コンテンツ配信権・年齢制限（4+）
- バージョン 1.0.0

### 配信

- プロビジョニングプロファイル `kokoro-talk app store` を作成
- TestFlight に build 125 を配信、内部テストグループへ割り当て済み
- テスター: aito.hikuzawa@gmail.com（登録済み）

### 開発環境

**Claude Code のクラウド環境を使う**（`.claude/hooks/session-start.sh`）。
セッション開始時に Flutter が自動で用意される。手元の Windows も今までどおり動く。

GitHub Codespaces 用の `.devcontainer/` も残っているが未使用。別物で課金枠も違う。

詳細は [docs/7_cloud_dev.md](docs/7_cloud_dev.md)。

---

## 未検証のもの

| 対象 | 理由 |
|---|---|
| `Capture Screenshots` ワークフロー | Actions の請求上限でジョブが起動しなかった。設定の問題ではない |
| Codespaces の初回起動 | 未使用のため未確認 |

### クラウド環境での Flutter 導入・`/flutter-dev`（2026-08-30 検証済み）

**結論: 自動では準備されない。手動での一手間が要る。**

**1. `session-start.sh` はセッション開始時に自動実行されるが、Flutter を導入しない**

診断ログ（`hook_spawn_completed`）を見ると、SessionStart フックは起動直後
（セッション開始から約1秒後）に **35ms・exit 0** で終わっている。
Flutter SDK の初回取得は数十秒〜数分かかるため、この35msはスクリプト冒頭の
`[ -z "${CLAUDE_CODE_REMOTE:-}" ] && exit 0` を通っている時間そのもの。
つまり **フック実行の時点ではまだ `CLAUDE_CODE_REMOTE` が見えておらず、
「手元環境」判定で即終了している**（対話シェルで後から見ると
`CLAUDE_CODE_REMOTE=true` は立っているが、フックが走る非常に早いタイミングでは
まだ反映されていない模様）。

このため `~/.flutter-sdk` は存在せず、`flutter --version` は
`command not found` になっていた。**手動で `bash .claude/hooks/session-start.sh`
を再実行したら正常に完了**（`[session-start] 完了（88 秒）`。比較対象の
69〜79秒よりやや長いが、初回のSDK取得としては同程度）。以降は
`flutter --version` も通る（Flutter 3.47.2 stable）。

途中 `Woah! You appear to be trying to run flutter as root.` という警告と、
`ERROR: Cannot uninstall PyJWT 2.7.0, RECORD file not found` が出て
`[session-start] !! jwt を読み込めません。tool/*.py は動きません。`
になったが、これは元々 STATUS.md にある「クラウドから `tool/*.py` は実行できない」
（`api.appstoreconnect.apple.com` が塞がれている）と同じ既知の制約の一部で、
Flutter 導入自体は成功している。

**2. `/flutter-dev` というスキー入力補完は存在しない。想定が誤り**

`flutter-dev` プラグインの中身を見ると `commands/` は無く `skills/` だけ
（`ios-testflight-setup` / `store-submission-check` / `cloud-dev-setup` /
`flutter-release-check` の4スキル）。つまりこれは **手で `/flutter-dev` と
打って呼び出すものではなく、Claude が文脈から自動判断して使うスキル群**。
「`/flutter-dev` が補完に出るか」で確認するという最初の想定自体がずれていた。
確認するなら `claude plugin list` で `flutter-dev@hikuzawa-skills` が
`enabled` になっているかを見るのが正しい。

**3. `claude plugin list` は「無い」判定だった。原因は GH_TOKEN のスコープではなく、
リポジトリがセッションのアクセス範囲に入っていなかったこと**

セッション開始時点では `claude plugin marketplace list` が
`No marketplaces configured` で、`.claude/settings.json` の
`extraKnownMarketplaces` / `enabledPlugins` の宣言は**自動では反映されない**
（診断ログの `plugins_sync_no_changes`, `had_manifest:false` からも、
プロジェクト宣言からの自動同期は無いことが分かる）。

手動で `claude plugin marketplace add hikuzawa/claude-skills` を打つと

```
Failed to add marketplace: Failed to clone marketplace repository:
HTTPS authentication failed. ... could not read Username for
'https://github.com': terminal prompts disabled
```

で失敗した。`GH_TOKEN` 自体は環境にあるが（値は `proxy-injected`）、
このリポジトリはこのセッションの GitHub アクセス範囲（`hikuzawa/kokoro_talk`
のみ）に入っておらず、素の `git clone` では認可プロキシを通せない。

`hikuzawa/claude-skills` をセッションのリポジトリスコープに明示的に追加
（Claude Code Remote の `add_repo` 相当の操作）した**後**に同じコマンドを
打ち直すと成功した：

```
√ Successfully added marketplace: hikuzawa-skills (declared in user settings)
```

続けて `claude plugin install flutter-dev@hikuzawa-skills` も成功し、
`claude plugin list` で `enabled` と表示されるようになった。

**つまり STATUS.md が想定していた「`GH_TOKEN` に Contents: Read が足りない」
という原因ではなく、「このクラウドセッションはあらかじめスコープに入っている
リポジトリしか git 認証できない」という、より根本的な制約だった。**
`hikuzawa/claude-skills` を毎回このスコープに含める設定がない限り、
新しいクラウドセッションを開くたびに同じ手順（リポジトリをスコープに追加 →
`marketplace add` → `plugin install`）が要る。`/flutter-dev` 経由での
「各プロジェクトの初回セットアップの省略」は、現状のセッション種別では
自動化しきれていない。

**次にやるなら**: 新しいクラウドセッションを開始するたび毎回
「1) `bash .claude/hooks/session-start.sh` を明示的に一度叩く、
2) `claude-skills` リポジトリをセッションスコープに追加してから
`marketplace add` → `plugin install` する」を session-start.sh 側の手順書
（このファイルか `docs/7_cloud_dev.md`）に明記しておくと、次のセッションで
迷わずに済む。

Actions の請求上限は **Settings > Billing & plans** で確認する。
macOS ランナーは消費が10倍なので、iOSビルドの回しすぎに注意。

---

## Android について

コードと設定は対応済みだが、**v1.0 では申請しない**。
申請する段になったら [docs/6_release_checklist.md](docs/6_release_checklist.md) の
G章（アップロード鍵の作成から）を行う。鍵はまだ存在しない。

---

## 多言語対応

v1.0 は日本語のみ。文言がDartにハードコードされており、
カテゴリ名が日本語のまま識別子として使われている。
作業内容はチェックリストの F章にまとめてある。
