# クラウド開発環境（GitHub Codespaces）

ローカルの Windows ではなく、GitHub 上のクラウド環境で開発するための設定です。
他プロジェクトへも同じ形で展開できるようにしてあります。

---

## 1. 使いはじめ方

1. GitHub で `hikuzawa/kokoro_talk` を開く
2. 緑の **Code** ボタン → **Codespaces** タブ → **Create codespace on main**
3. しばらく待つと VS Code がブラウザで開き、初期化が自動で走ります

初回はイメージの取得に時間がかかります（Flutter と Android SDK が入った
イメージを使うため、数分〜十数分）。2回目以降は速くなります。

コマンドラインから作る場合:

```bash
gh codespace create --repo hikuzawa/kokoro_talk --branch main
gh codespace ssh
```

> `gh` に codespace の権限が無いと言われたら、先に一度だけ実行してください。
> ```bash
> gh auth refresh -h github.com -s codespace
> ```

---

## 2. この環境でできること / できないこと

**できること**

| 作業 | 備考 |
|---|---|
| コードの編集 | Dart / Flutter 拡張が入ります |
| `flutter analyze` | |
| `flutter test` | 25件。ローカルと同じように動きます |
| `flutter build apk` | Android SDK 同梱。ビルドが通るかの確認に使えます |
| App Store Connect の操作 | `tool/*.py`（商品登録・掲載情報・配信状態の確認など） |
| GitHub Actions の実行 | `gh workflow run` |

**Codespace の中ではできないこと**

| 作業 | 理由 | 代わりの手段 |
|---|---|---|
| **iOS のビルド・配信** | macOS が必要 | `iOS Auto Release to App Store` ワークフロー（`macos-latest`） |
| **Android エミュレータの起動** | Codespace には KVM が無い | **`Capture Screenshots` ワークフロー**（下記） |

> **スクリーンショットはクラウドで撮れます。**
> Codespace では KVM が無くエミュレータを起動できませんが、
> GitHub Actions の Linux ランナーは KVM が使えるため、
> エミュレータを立ち上げてアプリを実際に操作できます。

---

## 2-1. スクリーンショットの自動撮影

```bash
gh workflow run "Capture Screenshots (スクリーンショットの自動撮影)" \
  --repo hikuzawa/kokoro_talk
```

やっていること:

1. `--dart-define=SCREENSHOT_MODE=true` で APK をビルド
2. エミュレータを起動して APK をインストール
3. `tool/capture_screenshots.sh` がアプリを操作して7画面を撮影
   （スマホ 1320x2868 とタブレット 2048x2732 の2種類）
4. `store_assets/build_screenshots.py` で提出サイズへ変換
5. アーティファクト `store-screenshots` として取り出せる

実行時のチェックボックスを入れると、App Store Connect への登録まで続けて行います。

**`SCREENSHOT_MODE` について**

撮影を自動化するためのビルド時フラグです。有効なときだけ、

- プレミアム機能を解放する（分析レポート等を撮るため）
- 保護者確認の計算問題を固定する（答えは常に 7）

`--dart-define` を付けない限り常に `false` なので、**ストアに出すビルドには影響しません**。

**押す位置について**

Flutter は画面全体を1つの描画面として扱うため、`uiautomator` で要素を特定できません。
そのため座標を割合で指定しています。スマホとタブレットではカードの列数が
変わる（2列 / 4列）ので、`phone` / `tablet` のプロファイルに分けています。
**UIのレイアウトを変えたら、`tool/capture_screenshots.sh` の座標も見直してください。**

---

## 3. シークレットの設定（1Password）

シークレットは 1Password で一元管理します。
**Codespaces のシークレットに登録するのは、1Password のトークン1個だけ**です。

### 3-1. 1Password 側

保管庫 `Developer` に、アプリごとのアイテムを作ります。
**他プロジェクトと混ざらないよう、アイテム名にアプリ名を含めてください。**

| アイテム名 | フィールド | 中身 |
|---|---|---|
| `kokoro_talk ASC API Key` | `key_id` | App Store Connect のキーID |
| | `issuer_id` | Issuer ID |
| | `private_key` | `.p8` ファイルの中身 |

参照先は [`.devcontainer/secret-refs.env`](../.devcontainer/secret-refs.env) に書いてあります
（値そのものは入っていません）。別の名前にしたい場合はこのファイルを書き換えてください。

### 3-2. サービスアカウントの作成

Codespace には画面が無いので、対話ログインではなくサービスアカウントを使います。

1. 1Password で **Developer Tools > Service Accounts** からサービスアカウントを作成
2. 保管庫 `Developer` への**読み取り権限**だけを付与
3. 発行されたトークンを控える

### 3-3. GitHub 側

**GitHub > Settings > Codespaces > Secrets** に登録します。

| 名前 | 中身 |
|---|---|
| `OP_SERVICE_ACCOUNT_TOKEN` | 上で作ったサービスアカウントのトークン |

### 3-4. 使い方

```bash
tool/with_secrets.sh .venv/bin/python tool/check_storefront.py
tool/with_secrets.sh .venv/bin/python tool/check_testflight.py
```

`op run` が実行時だけ環境変数に値を差し込みます。値がファイルに残ることはありません。

> **GitHub Actions は別です。**
> ワークフローは Actions のシークレット（`APP_STORE_CONNECT_API_KEY_*`）を使っています。
> Actions・Codespaces・1Password は互いに独立しているので、
> キーを更新するときは 1Password と Actions の両方を直してください。

---

## 4. 構成ファイル

| ファイル | 役割 |
|---|---|
| `.devcontainer/devcontainer.json` | 使用イメージ・拡張機能・マシンサイズ |
| `.devcontainer/setup.sh` | 作成後の初期化（`pub get`、Python venv、analyze） |

イメージは `ghcr.io/cirruslabs/flutter:stable` を使っています。
Flutter・Android SDK・Java が入っており、自前で入れるより起動が速く安定します。

Python のパッケージは `.venv` に入れます（システム側を汚さないため）。

---

## 5. 他プロジェクトへ展開するとき

`.devcontainer/` ごとコピーし、以下を書き換えれば動きます。

**必ず変えるもの（他プロジェクトと衝突するため）**

| 場所 | 現在の値 | 変え方 |
|---|---|---|
| `devcontainer.json` の `name` | `kokoro_talk (Flutter)` | プロジェクト名に |
| `devcontainer.json` の `mounts` のボリューム名 | `kokoro-talk-pub-cache` | **プロジェクトごとに固有の名前に。同じ名前だとキャッシュを共有してしまいます** |
| `.devcontainer/secret-refs.env` の `op://` 参照 | `kokoro_talk ASC API Key` | プロジェクト名を含む別アイテムに |
| `setup.sh` 内のリポジトリ名 | `hikuzawa/kokoro_talk` | 対象リポジトリに |

**共有してよいもの**

- `OP_SERVICE_ACCOUNT_TOKEN`（同じサービスアカウントを使い回せます）
- 1Password の保管庫（`Developer`）— アイテム名さえ分けてあれば衝突しません

> Codespace 自体はリポジトリごとに独立しているため、
> 同時に複数のプロジェクトを開いても干渉しません。
> 注意が必要なのは **Docker ボリューム名** と **1Password のアイテム名**の2つだけです。

Flutter 以外のプロジェクト（Python など）では `image` を差し替えてください。

**起動を速くしたい場合**は、GitHub の
**Settings > Codespaces > Set up prebuild** でプレビルドを有効にすると、
イメージ取得と `pub get` が済んだ状態から始められます。
無料枠を超えると課金対象になる点だけご注意ください。

---

## 6. 移行時の注意

- **改行コード**: これまで Windows で作業していたため、
  ローカルには CRLF が混ざっています。`setup.sh` で
  `core.autocrlf false` / `core.eol lf` を設定し、Linux 側では LF に統一します。
- **ローカルの未コミット分**: Codespace はリポジトリから作られるため、
  ローカルにコミットしていない変更は引き継がれません。移行前に push してください。
- **署名関係のファイル**: `android/key.properties` や `*.jks` は
  `.gitignore` 済みでリポジトリに入っていません。
  Android を扱うときは Codespace 側にも別途置く必要があります
  （現状 v1.0 は iOS のみのため、当面は不要です）。

---

## 7. 費用について

クラウドに移すと、以下が GitHub の利用枠を消費します。

| 対象 | 消費 |
|---|---|
| Codespaces | 稼働時間とストレージ |
| Actions（Linux） | 実行時間 × 1 |
| **Actions（macOS）** | **実行時間 × 10** |

**iOS のビルドは macOS ランナーで動くため、消費が10倍**です。
ビルドを繰り返すと無料枠を早く使い切ります。

実際、スクリーンショット撮影のワークフローを検証しようとした際に、
以下の理由でジョブが起動しませんでした。

```
The job was not started because recent account payments have failed
or your spending limit needs to be increased.
```

**Settings > Billing & plans** で利用状況と上限をご確認ください。

節約のポイント:

- Codespace は使い終わったら停止する（`gh codespace stop`）
- iOS ビルドは必要なときだけ手動実行する（現在も自動実行はしていません）
- スクリーンショット撮影はレイアウトを変えたときだけ実行する
