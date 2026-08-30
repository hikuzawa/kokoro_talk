# こころトーク — 開発ルール

言葉での意思伝達が難しいお子様のための絵カードコミュニケーション（AAC）アプリ。

**まず [STATUS.md](STATUS.md) を読むこと。** いまどこまで進んでいて、
次に何をすべきかが書いてある。

---

## 基本コマンド

```bash
flutter analyze                 # 静的解析
flutter test                    # テスト（25件）
flutter pub get                 # 依存の取得
dart run build_runner build --delete-conflicting-outputs   # card_model.g.dart の再生成
```

App Store Connect の操作。**手元の Windows からのみ直接実行できる**
（クラウドからは宛先が塞がれているため、下記のワークフロー経由）:

```bash
tool/with_secrets.sh python tool/check_storefront.py    # 販売地域・価格
tool/with_secrets.sh python tool/check_testflight.py    # TestFlight の配信状態
tool/with_secrets.sh python tool/create_iap.py --dry-run
```

CI の起動:

```bash
gh workflow run "iOS Auto Release to App Store" --repo hikuzawa/kokoro_talk
gh run list --repo hikuzawa/kokoro_talk --limit 5
gh run view <run-id> --repo hikuzawa/kokoro_talk --log-failed
```

---

## クラウドでの開発

**このプロジェクトは Claude Code のクラウド環境（web / iOSアプリ）を使う。**
セッション開始時に `.claude/hooks/session-start.sh` が Flutter を用意する
（手元の Windows では何もしない）。

GitHub Codespaces 用の `.devcontainer/` も残っているが、現在は使っていない。
両者は別物で、課金枠も違う（Codespaces は GitHub 側）。

### できること

| 作業 | 備考 |
|---|---|
| コードの実装・編集 | |
| `flutter analyze` | |
| `flutter test` | |
| `flutter build web` | 動作確認用。ストアには使わない |
| CI の起動と結果確認 | `gh workflow run` / `gh run view` |
| App Store Connect の操作 | **ワークフロー経由でのみ**（直接は叩けない） |

### できないこと

| 作業 | 理由 | 代わりの手段 |
|---|---|---|
| **iOS の実ビルド** | macOS が必要 | `iOS Auto Release to App Store` ワークフロー |
| **実機での確認** | 端末が無い | TestFlight で手元の実機に配信して確認 |
| **1Password へのアクセス** | 宛先が許可されていない | 鍵が要る作業はワークフロー経由（下記） |
| **App Store Connect API を直接叩く** | `api.appstoreconnect.apple.com` が塞がれている（403） | 手動実行ワークフローを使う |
| **Android エミュレータ** | 仮想化が使えない | `Capture Screenshots` ワークフロー |

`op` コマンドは配布元にも到達できないため、**インストールすらできない**。
`op run` / `op read` に依存したコードを書かないこと。

### 鍵の渡し方

**クラウド環境への登録は現状不要。**
`api.appstoreconnect.apple.com` が塞がれているため、鍵があっても叩けない。
App Store Connect を触るときは `gh workflow run` で
手動実行ワークフローを起動する（キーは Actions の Secrets から渡る）。

将来必要になった場合、環境作成画面の**シークレット欄**に次の名前で登録する。

| 変数名 | 値の入手元（1Password） |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | `op://release-secrets/app-store-connect-api-key/key_id` |
| `APP_STORE_CONNECT_API_KEY_ISSUER` | 同 → `issuer_id` |
| `APP_STORE_CONNECT_API_KEY_CONTENT` | 同 → `private_key`（`.p8` の中身をそのまま） |

**このキーはアカウント全体のもので、アプリごとには分かれていない。**
他プロジェクトと同じ item を参照する。プロジェクトごとに複製しないこと。

**使うのはビルド・配信用（App Manager 以上）のキー。**
売上レポートには Finance 権限の別キーが要る。逆に売上用のキーで
ビルド系を叩くと 403 になる。
`/v1/apps` はどちらのキーでも 200 を返すため、
本番のエンドポイントを叩くまで違いが見えない点に注意。

.p8 をシークレット欄に貼るとき、**改行が1行に潰れることがある**。
`tool/asc_client.py` が復元するので貼り方は気にしなくてよいが、
別のツールを足すときは同じ処理を入れること。

キーの探し方は次の順（`tool/asc_client.py`）。この順にしてあるので、
手元・CI・クラウドで同じコードが動く。

```text
1. 環境変数              ← クラウドとCI
2. 1Password の op://    ← 手元だけ。op が無ければ飛ばす
3. {変数名}_FILE のパス   ← 最後の手段
```

見つからないときは、どこに何を設定すればよいかを表示して停止する。
**空文字のまま先に進めないこと。**

---

## 設計上の約束

### 広告は入れない

お子様の誤タップを防ぐため、広告SDKを一切同梱していない。
収益はココロプレミアム（買い切り600円）のみ。
**収益化の相談があっても、広告SDKを再導入しないこと。**

### 絵カードの並び順は変えない

Hive の `box.values` は登録順を保証しないため、
`StorageService` で明示的に並べ替えている。
**絵カードは位置が変わると子どもが混乱するので、順序の安定は機能そのもの。**
プリセットは定義順、カスタムカードはその後ろに作成順。

### プリセットを変更したら presetVersion を上げる

`StorageService.presetVersion` を上げると、既存ユーザーにも反映される。
上げ忘れると新しいカードが古い利用者に届かない。
ユーザーが作ったカードには触らない実装になっている。

### 写真は端末内のアプリ領域へコピーする

`image_picker` が返すパスは OS のキャッシュで、いつ消えてもおかしくない。
さらに絶対パスで保存すると iOS のアプリ更新でコンテナのパスが変わり全滅する。
`local:ファイル名` の相対参照で保存すること。

### SCREENSHOT_MODE

`--dart-define=SCREENSHOT_MODE=true` を付けたビルドでのみ、
プレミアムを解放し保護者確認の答えを 7 に固定する。
付けなければ常に false なので製品ビルドには影響しない。

---

## リリース

手順は [docs/6_release_checklist.md](docs/6_release_checklist.md)。
クラウド開発環境の詳細は [docs/7_cloud_dev.md](docs/7_cloud_dev.md)。

**v1.0 は iOS のみ・日本のみ・日本語のみ。** Android は対応済みだが申請しない。

### 過去にハマった点（繰り返さない）

- **IAPの販売地域を設定し忘れると `MISSING_METADATA` のまま**になり、
  価格も正しい通貨で返らない。`availableInAllTerritories` は属性として拒否されるので、
  `/v1/inAppPurchaseAvailabilities` で別途設定する
- **アプリ本体の価格の基準地域**が USA のままだと日本円で表示されない
- **プロビジョニングプロファイル名**は `project.pbxproj` と `ExportOptions.plist` の
  両方に書かれている。片方だけ直しても通らない
- **ビルド番号**は毎回上げる必要がある（CIで `run_number + 100`）
- 却下されたバージョンを再提出すると **IAPが一緒に提出されない**。
  提出をキャンセルしてから「審査用に追加」で既存の下書きを選ぶ
