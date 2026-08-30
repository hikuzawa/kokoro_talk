# クラウド開発環境

ローカルの Windows ではなく、クラウドで開発するための設定です。
**このプロジェクトは Claude Code のクラウド環境を使います。**

手元の Windows は今までどおり動きます。両方を並行して使っても干渉しません。

---

## 紛らわしいので先に整理

似た名前のものが2つあります。**別物です。**

| | 何か | 設定 | 課金枠 |
|---|---|---|---|
| **Claude Code のクラウド** | claude.ai/code や iOSアプリから使う実行環境 | `.claude/hooks/` | Anthropic 側。**GitHub の枠を使わない** |
| GitHub Codespaces | GitHub のワークスペース（ブラウザでVS Code） | `.devcontainer/` | GitHub 側 |

**採用しているのは前者です。** 後者の設定も残してありますが、
現在は使っていません（付録を参照）。

---

## 1. 使いはじめ方

1. claude.ai/code で `hikuzawa/kokoro_talk` の環境を作る
2. セッションを開始する

シークレットの登録は要りません（4章）。

セッション開始時に [`.claude/hooks/session-start.sh`](../.claude/hooks/session-start.sh)
が自動で走り、Flutter SDK を用意して `flutter pub get` まで済ませます。
**初回は SDK の取得に数分かかります。** 2回目以降は導入済みなら再取得しません。

Flutter は初回に Dart SDK を `storage.googleapis.com` から取得しますが、
**この宛先は既定の許可リストに入っている**ため、そのまま通ります。

ここで失敗した場合は、**まずもう一度実行してください。**

```bash
bash .claude/hooks/session-start.sh
```

取得先の一時的な不調であることがほとんどです。取得済みの SDK は
再利用するので、やり直しても時間はかかりません。
繰り返し失敗するときだけ `FLUTTER_STORAGE_BASE_URL` でミラーを指定します
（最後の手段）。ネットワークの許可設定が原因である可能性は低いです。

手元の Windows では、このフックは何もせずに終了します
（`uname -s` が `MINGW64_NT-…` を返すため）。

### Flutter のバージョン

フックには数字を書いていません。`.github/workflows/*.yml` から読みます。

- `flutter-version:` があればその値
- 無ければ `channel:` の値（現在は `stable`）

**CIだけバージョンを上げてもズレません。** フックに直接書くと、
ズレたバージョンでテストが通ってしまう事故になります。

---

## 2. できること / できないこと

**できること**

| 作業 | 備考 |
|---|---|
| コードの実装・編集 | |
| `flutter analyze` | |
| `flutter test` | 25件 |
| `flutter build web` | 動作確認用。ストアには使わない |
| CI の起動と結果確認 | `gh workflow run` / `gh run view` |
| App Store Connect の操作 | **ワークフロー経由で**（下記） |

**できないこと**

| 作業 | 理由 | 代わりの手段 |
|---|---|---|
| **iOS の実ビルド** | macOS が必要 | `iOS Auto Release to App Store` ワークフロー |
| **実機での確認** | 端末が無い | TestFlight で手元の実機に配信して確認 |
| **1Password へのアクセス** | 宛先が許可されていない | 鍵が要る作業はワークフロー経由（下記） |
| **App Store Connect API を直接叩く** | `api.appstoreconnect.apple.com` が塞がれている（403） | **ワークフロー経由で実行**（下記） |
| **Android エミュレータ** | 仮想化が使えない | `Capture Screenshots` ワークフロー |

`op` コマンドは配布元（`cache.agilebits.com`）にも到達できないため、
**インストールすらできません。** `op run` / `op read` に依存したコードを書かないこと。

---

## 3. App Store Connect を触るとき

**クラウドから `tool/*.py` を直接実行することはできません。**
`api.appstoreconnect.apple.com` が既定で塞がれており、403 になります。
シークレットを環境変数に登録しても、この制限は変わりません。

代わりに、**GitHub Actions の手動実行ワークフロー**を使います。
すべてのツールに対応するものが用意済みです。

| やりたいこと | ワークフロー | 中身 |
|---|---|---|
| 配信状態の確認 | `Check TestFlight (配信状態の確認)` | `tool/check_testflight.py` |
| 販売地域・価格の確認 | `Check Storefront (販売地域・価格の確認)` | `tool/check_storefront.py` |
| 署名の確認 | `Check iOS Signing (署名設定の確認)` | `tool/check_signing.py` |
| 課金商品の登録 | `Create In-App Purchase (買い切り商品の登録)` | `tool/create_iap.py` |
| 掲載情報の登録 | `Setup App Store Metadata (ストア掲載情報の登録)` | `tool/setup_app_metadata.py` |
| 価格・カテゴリ・年齢制限 | `Setup App Settings (価格・カテゴリ・年齢制限)` | `tool/setup_app_settings.py` |
| 内部テストの準備 | `Setup TestFlight (内部テストの準備)` | `tool/setup_testflight.py` |
| プロファイルの作成 | `Create iOS Provisioning Profile (プロファイルの作成)` | `tool/create_profile.py` |

```bash
gh workflow run "Check TestFlight (配信状態の確認)" --repo hikuzawa/kokoro_talk
gh run list --repo hikuzawa/kokoro_talk --workflow "check_testflight.yml" --limit 1
gh run view <run-id> --repo hikuzawa/kokoro_talk --log
```

状態を変えるものは `dry_run` の入力を持っています。**まず確認だけ実行**してください。

キーは **GitHub Actions の Secrets** から渡ります（登録済み）。
クラウド環境のシークレット欄とは別管理です。

> Actions が請求上限で止まっている間は、この経路も使えません。
> 手元の Windows からなら `tool/with_secrets.sh` で直接実行できます。

---

## 4. シークレットの登録（現状は不要）

`api.appstoreconnect.apple.com` が塞がれているため、
**クラウド環境に鍵を登録しても、いまできることは増えません。**
実装・`analyze`・`test` は鍵なしで動きます。

以下は、将来この宛先が許可された場合や、
Apple 以外の API を叩くツールを足した場合のための記録です。

### 登録するもの

環境作成画面の**シークレット欄**に、次の名前で登録します。
値は 1Password からコピーしてください。

| 変数名 | 1Password の参照 |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | `op://release-secrets/app-store-connect-api-key/key_id` |
| `APP_STORE_CONNECT_API_KEY_ISSUER` | 同 → `issuer_id` |
| `APP_STORE_CONNECT_API_KEY_CONTENT` | 同 → `private_key`（`.p8` の中身） |

**App Store Connect の API キーはアカウント全体に対して発行されるもの**で、
アプリごとには分かれていません。他プロジェクトと同じ item を参照します。
**プロジェクトごとに複製しないでください。**
更新したときにどれが現役か分からなくなります。

### キーの種類

このプロジェクトが使うのは**ビルド・配信用（App Manager 以上）**のキーです。
売上レポートには Finance 権限の別キーが要ります。

**`/v1/apps` はどちらのキーでも 200 を返す**ため、
本番のエンドポイントを叩くまで違いが見えません。
種類を間違えると 403 になります（`tool/asc_client.py` が案内を出します）。

### 貼り方について

`.p8` を貼るときに改行が1行に潰れることがありますが、
`tool/asc_client.py` が復元するので気にしなくて構いません。
別のツールを足すときは同じ処理を入れてください。

---

## 5. 鍵の探し方（実装）

[`tool/asc_client.py`](../tool/asc_client.py) が次の順に探します。
この順にしてあるので、**手元・CI・クラウドで同じコードが動きます。**

```text
1. 環境変数              ← クラウドとCI
2. 1Password の op://    ← 手元だけ。op が無ければ飛ばす
3. {変数名}_FILE のパス   ← 最後の手段
```

参照は [`tool/secret-refs.env`](../tool/secret-refs.env)（値は入っていません）。

見つからないときは、どこに何を設定すればよいかを表示して停止します。
**空文字のまま先に進みません。** 後で分かりにくい形で失敗するのを避けるためです。

手元から実行するとき:

```bash
tool/with_secrets.sh python tool/check_storefront.py
```

環境変数が揃っていれば `op` を使わずそのまま実行します。

---

## 6. クラウドセッションを開いたら

2026-08-30 に実際に開いて確認した結果を反映しています。
詳しい経緯は [STATUS.md](../STATUS.md) の「クラウド環境（2026-08-30 実測）」。

### Flutter は自動で入ります（フック修正済み）

以前は判定を `CLAUDE_CODE_REMOTE` で行っていましたが、
**フックが走る時点ではこの変数がまだ見えず**、35ms で素通りしていました
（＝Flutter が入らない）。判定を OS（`uname -s` が Linux か）に変更済みです。

起動ログにこう出れば成功です。実測 88 秒でした（他プロジェクトは 69〜79 秒）。

```text
[session-start] 判定: Linux …
[session-start] 完了（NN 秒）
```

**出ていなければ、手動で叩いてください。**

```bash
bash .claude/hooks/session-start.sh
```

明示的に止めたいときは `KOKORO_SKIP_SESSION_SETUP=1` を立てます。

### 共有スキルは手動で入れる必要があります

**`.claude/settings.json` の `extraKnownMarketplaces` /
`enabledPlugins` は自動では反映されません。** セッション開始時点では
`claude plugin marketplace list` が `No marketplaces configured` になります。

さらに、`hikuzawa/claude-skills` が**セッションの GitHub アクセス範囲に
入っていない**と、`marketplace add` が次で失敗します。

```text
HTTPS authentication failed. ... could not read Username for
'https://github.com': terminal prompts disabled
```

これは `GH_TOKEN` のスコープ不足ではありません。`GH_TOKEN` は環境にあります
（`proxy-injected`）。**素の `git clone` が認可プロキシを通せない**のが理由で、
スコープに入っているリポジトリしか引けません。

```bash
# 1. hikuzawa/claude-skills をセッションのリポジトリスコープに追加してから
claude plugin marketplace add hikuzawa/claude-skills
claude plugin install flutter-dev@hikuzawa-skills
claude plugin list      # enabled になっていることを確認
```

> `/flutter-dev` というスラッシュコマンドはありません。
> このプラグインの中身は `skills/` 4本（`ios-testflight-setup` /
> `store-submission-check` / `cloud-dev-setup` / `flutter-release-check`）で、
> 手で打つものではなく Claude が文脈から使います。
> 確認は `claude plugin list` で行ってください。

毎回スコープに含める設定がない限り、**新しいクラウドセッションのたびに
この手順が要ります。** 初回セットアップの省略は、まだ実現していません。

---

## 7. クラウドから状況を確認する

```bash
flutter analyze
flutter test

gh run list --repo hikuzawa/kokoro_talk --limit 5     # CIの結果
gh run view <run-id> --repo hikuzawa/kokoro_talk --log-failed
```

`push` すると [`ci.yml`](../.github/workflows/ci.yml) が `analyze` と `test` を回します。
配信系のワークフローは**手動実行のまま**にしてあります
（push で TestFlight に飛ぶと事故になるため）。

**セッションを始めるときは [STATUS.md](../STATUS.md) を読んでください。**
クラウドや携帯からのセッションは前後の文脈が無い状態で始まります。

---

## 8. 費用について

Claude Code のクラウド環境は GitHub の枠を使いません。
ただし **GitHub Actions** は別で、以下を消費します。

| 対象 | 消費 |
|---|---|
| Actions（Linux） | 実行時間 × 1 |
| **Actions（macOS）** | **実行時間 × 10** |

iOS のビルドは macOS ランナーで動くため消費が10倍です。
2026-08-30 時点で請求上限に達しており、ジョブが起動しません。

```
The job was not started because recent account payments have failed
or your spending limit needs to be increased.
```

**Settings > Billing & plans** で確認してください。
これはクラウドでの開発そのものは妨げません。止まるのは CI と iOSビルドだけです。

---

## 付録: GitHub Codespaces（現在は未使用）

`.devcontainer/` に設定を残してあります。使う場合は
Code → Codespaces → Create codespace on main。

- イメージ: `ghcr.io/cirruslabs/flutter:stable`（Flutter/Android SDK/Java 同梱）
- `.devcontainer/setup.sh` が `pub get`・Python venv・1Password CLI 導入を行う
- **GitHub の課金枠を使います。** 上記の請求上限の影響を受ける可能性があります

他プロジェクトへ展開する場合、`mounts` のボリューム名
（`kokoro-talk-pub-cache`）だけは必ず変えてください。同名だとキャッシュを共有します。
