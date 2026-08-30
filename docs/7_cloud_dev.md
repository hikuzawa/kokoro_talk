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

**できないこと（クラウド共通の制約）**

| 作業 | 理由 | 代わりの手段 |
|---|---|---|
| **iOS のビルド・配信** | macOS が必要 | `iOS Auto Release to App Store` ワークフロー（`macos-latest` で実行） |
| **Android エミュレータ** | 仮想化(KVM)が使えない | 実機、またはローカル環境 |
| **スクリーンショットの撮影** | 上と同じ理由 | 実機で撮って `store_assets/raw/` に置き、`build_screenshots.py` で変換 |

> iOS のビルドはもともと GitHub Actions で行っているため、クラウドへ移っても
> リリース作業に影響はありません。影響があるのはエミュレータを使う作業だけです。

---

## 3. シークレットの設定

`tool/*.py`（App Store Connect の操作）を Codespace から動かすには、
API キーを Codespaces のシークレットに登録します。

**GitHub > Settings > Codespaces > Repository secrets**

| 名前 | 中身 |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | キーID |
| `APP_STORE_CONNECT_API_KEY_ISSUER` | Issuer ID |
| `APP_STORE_CONNECT_API_KEY_CONTENT` | `.p8` ファイルの中身 |

登録すると環境変数として入ってくるので、そのまま実行できます。

```bash
.venv/bin/python tool/check_storefront.py
```

> 同じ値が Actions のシークレットにも登録済みですが、
> **Actions と Codespaces のシークレットは別管理**なので、両方に入れる必要があります。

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

`.devcontainer/` ごとコピーし、以下だけ書き換えれば動きます。

1. `devcontainer.json` の `"name"`
2. `mounts` のボリューム名（`kokoro-talk-pub-cache` の部分。他と衝突しないように）
3. `setup.sh` の案内メッセージ内のリポジトリ名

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
