# こころトーク — 現在の状況

**最終更新: 2026-08-30**

セッションを始めるときは、まずこのファイルを読むこと。
クラウドや携帯からのセッションは前後の文脈が無い状態で始まるため、
ここに「いまどこまで進んだか」と「次にやること」を残している。

---

## 一行でいうと

**v1.0.0（iOS・日本のみ）を TestFlight に配信済み。実機確認の結果待ち。**
購入画面の価格がドル表記になる問題を追っている最中。
GitHub Actions は請求上限で停止中（2026-09-01 に解消見込み）。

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

### 待ちになっているもの

| | 内容 |
|---|---|
| **2026-09-01** | GitHub Actions の請求上限が解消される見込み。それまで CI・iOSビルド・`Capture Screenshots` は動かない |
| 次のクラウドセッション | フックの判定を直したので、手動実行なしに Flutter が入るかを確認する |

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
| `Capture Screenshots` ワークフロー | Actions の請求上限でジョブが起動しなかった。設定の問題ではない（2026-09-01 に解消見込み） |
| **フック修正後の自動導入** | 判定を OS に変えたが、クラウドで実際に走らせたのはまだ修正前のもの |
| Codespaces の初回起動 | 未使用のため未確認 |

Actions の請求上限は **Settings > Billing & plans** で確認する。
macOS ランナーは消費が10倍なので、iOSビルドの回しすぎに注意。

---

## クラウド環境（2026-08-30 実測）

実際にクラウドセッションを開いて確認した結果。**3点とも当初の想定と違った。**

### 1. フックは走るが Flutter を入れていなかった → 修正済み

SessionStart フックは起動直後に **35ms・exit 0** で終わっていた。
これは冒頭の `[ -z "${CLAUDE_CODE_REMOTE:-}" ] && exit 0` を通る時間で、
**フックが走る時点ではまだこの変数が見えていない**（対話シェルから見ると
`CLAUDE_CODE_REMOTE=true` が立っているので、後から確認しても気づけない）。

手動で `bash .claude/hooks/session-start.sh` を叩くと正常に完了した。

```
[session-start] 完了（88 秒）        比較対象: 他プロジェクト 69〜79 秒
Flutter 3.47.2 stable
```

**判定を OS（`uname -s` が Linux か）に変えて修正済み。**
手元は Windows で `MINGW64_NT-…` を返すため、これで十分に区別できる。
`KOKORO_SKIP_SESSION_SETUP=1` を立てれば明示的に止められる。
**次のクラウドセッションで、手動実行なしに入るかを確認すること。**

なお `pip` の `--force-reinstall` が
`Cannot uninstall PyJWT ... RECORD file not found` で失敗していた。
`--ignore-installed` に変更済み（消さずに上書きするのでこの経路を踏まない）。
これが失敗してもクラウドでは `tool/*.py` をどのみち使えないので実害は無い。

### 2. `/flutter-dev` というスラッシュコマンドは存在しない

`flutter-dev` プラグインの中身は `commands/` ではなく `skills/` 4本
（`ios-testflight-setup` / `store-submission-check` / `cloud-dev-setup` /
`flutter-release-check`）。**手で打つものではなく、Claude が文脈から使うもの。**
「補完に出るか」で確認するという想定自体がずれていた。

確認するなら次を見る。

```bash
claude plugin list      # flutter-dev@hikuzawa-skills が enabled か
```

### 3. プラグインが入らない原因は `GH_TOKEN` のスコープではない

セッション開始時点で `claude plugin marketplace list` は
`No marketplaces configured`。**`.claude/settings.json` の
`extraKnownMarketplaces` / `enabledPlugins` は自動では反映されない。**

`claude plugin marketplace add hikuzawa/claude-skills` は次で失敗した。

```
HTTPS authentication failed. ... could not read Username for
'https://github.com': terminal prompts disabled
```

`GH_TOKEN` は環境にある（`proxy-injected`）。原因は
**`hikuzawa/claude-skills` がこのセッションの GitHub アクセス範囲
（`hikuzawa/kokoro_talk` のみ）に入っていなかったこと**で、
素の `git clone` では認可プロキシを通せない。

リポジトリをセッションスコープに追加した**後**なら通る。

```bash
# 1. hikuzawa/claude-skills をセッションのリポジトリスコープに追加してから
claude plugin marketplace add hikuzawa/claude-skills
claude plugin install flutter-dev@hikuzawa-skills
claude plugin list      # enabled になっていることを確認
```

**毎回このスコープに含める設定がない限り、新しいクラウドセッションのたびに
この手順が要る。** 「初回セットアップをクラウドで省く」は現状まだ実現していない。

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
