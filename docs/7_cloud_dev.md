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
2. **シークレット欄に3つ登録**（下記）
3. セッションを開始する

セッション開始時に [`.claude/hooks/session-start.sh`](../.claude/hooks/session-start.sh)
が自動で走り、Flutter SDK を用意して `flutter pub get` まで済ませます。
**初回は SDK の取得に数分かかります。** 2回目以降は導入済みなら再取得しません。

手元の Windows では、このフックは何もせずに終了します
（`CLAUDE_CODE_REMOTE` が無いため）。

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
| App Store Connect の操作 | `tool/*.py`。シークレット欄の登録が要る |
| CI の起動と結果確認 | `gh workflow run` / `gh run view` |

**できないこと**

| 作業 | 理由 | 代わりの手段 |
|---|---|---|
| **iOS の実ビルド** | macOS が必要 | `iOS Auto Release to App Store` ワークフロー |
| **実機での確認** | 端末が無い | TestFlight で手元の実機に配信して確認 |
| **1Password へのアクセス** | 宛先が許可されていない | シークレット欄に登録（下記） |
| **Android エミュレータ** | 仮想化が使えない | `Capture Screenshots` ワークフロー |

`op` コマンドは配布元（`cache.agilebits.com`）にも到達できないため、
**インストールすらできません。** `op run` / `op read` に依存したコードを書かないこと。

---

## 3. シークレットの登録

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

### 登録しなくても始められます

実装・`analyze`・`test` は鍵なしで動きます。
シークレットが要るのは `tool/*.py` で App Store Connect を触るときだけです。

---

## 4. 鍵の探し方（実装）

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

## 5. クラウドから状況を確認する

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

## 6. 費用について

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
