# クラウド開発を採用しなかった経緯

**2026-08-30 に検討・実測し、採用しないことにしました。**
開発は手元の Windows（`C:\dev\kokoro_talk`）で行います。
外出先からは Remote Control でこの端末につなぎます。

この文書は「なぜやめたか」と「その過程で分かったこと」の記録です。
**手順書ではありません。** もう一度検討することになったとき、
同じ調査をやり直さずに済むように残してあります。

---

## 検討した2つ（別物です）

| | 何か | 課金枠 |
|---|---|---|
| Claude Code のクラウド | claude.ai/code や iOSアプリから使う実行環境 | Anthropic 側 |
| GitHub Codespaces | GitHub のワークスペース | GitHub 側 |

前者を実際に開いて試しました。後者は使っていません。

---

## 実測で分かったこと

### 1. App Store Connect API に到達できない

`api.appstoreconnect.apple.com` が既定で塞がれており **403** になります。
**シークレット欄に鍵を登録しても状況は変わりません。**

`tool/*.py` はクラウドからは動かないということで、
`gh workflow run` で手動実行ワークフローを起動する形になります。
これは今も有効な代替手段で、8本すべてのツールに対応するものがあります。

```bash
gh workflow run "Check TestFlight (配信状態の確認)" --repo hikuzawa/kokoro_talk
```

### 2. 1Password にも到達できない

`cache.agilebits.com` / `my.1password.com` が塞がれており、
**`op` コマンドをインストールすることすらできません。**

### 3. Flutter SDK は自前で用意する必要がある

SDK が入っていないため、セッションごとに取得が要ります（実測 **88秒**）。
`storage.googleapis.com` は既定の許可リストに入っているので取得自体は通ります。

このためのフック（`.claude/hooks/session-start.sh`）を書きましたが、
**削除しました。** git 履歴には残っています。

そのフックで踏んだ罠を1つ記録しておきます。判定に
`CLAUDE_CODE_REMOTE` を使っていたところ、**フックが走る時点では
この変数がまだ見えず**、35ms・exit 0 で素通りしていました。
対話シェルから見ると `CLAUDE_CODE_REMOTE=true` が立っているため、
**後から確認しても気づけない**種類の失敗です。
`uname -s` による OS 判定に変えたら直りました。

### 4. 共有スキルは自動では入らない

`.claude/settings.json` の `extraKnownMarketplaces` / `enabledPlugins` は
**自動では反映されません。** セッション開始時点では
`claude plugin marketplace list` が `No marketplaces configured` になります。

さらに `hikuzawa/claude-skills` が**セッションの GitHub アクセス範囲に
入っていない**と、`marketplace add` が
`could not read Username for 'https://github.com'` で失敗します。

これは `GH_TOKEN` のスコープ不足**ではありません**。`GH_TOKEN` は環境にあります
（`proxy-injected`）。素の `git clone` が認可プロキシを通せないのが理由で、
スコープに入っているリポジトリしか引けません。

なお `/flutter-dev` というスラッシュコマンドは存在しません。
このプラグインの中身は `skills/` 4本で、手で打つものではありません。

### 5. Android エミュレータは動かない

仮想化が使えないため、スクリーンショットの自動撮影はできません。
GitHub Actions の Linux ランナーには KVM があるので、
`Capture Screenshots` ワークフロー側で行います。

---

## なぜやめたか

Flutter の導入、プラグインの導入、リポジトリスコープの追加を
**セッションのたびに手で行う必要があり**、省ける手間より増える手間の方が
多くなりました。App Store Connect も 1Password も届かないため、
リリース作業の主要部分は結局こちらの端末か CI で行うことになります。

---

## いまも有効な事実

クラウドをやめても変わらないものです。

- **iOS の実ビルドには macOS が要る。** GitHub Actions の macOS ランナーで行う
  （消費が Linux の10倍）
- **App Store Connect の操作は、手元からは `tool/with_secrets.sh` 経由、
  CI からはワークフロー経由**
- **APIキーはアカウント全体のもの。** アプリごとに複製しない
