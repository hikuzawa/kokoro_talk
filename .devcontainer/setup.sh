#!/usr/bin/env bash
# Codespace を作ったあとの初期化。
# 失敗しても原因が分かるよう、各手順の結果を表示する。
set -uo pipefail

echo "=== こころトーク 開発環境のセットアップ ==="

# コンテナ内では所有者が変わるため、git が「安全でない」と判断して止まることがある
git config --global --add safe.directory "$PWD" || true

# 改行コードを LF に固定する（Windows から移行しているため）
git config --global core.autocrlf false || true
git config --global core.eol lf || true

echo ""
echo "--- Flutter ---"
flutter --version || echo "!! Flutter が見つかりません"

echo ""
echo "--- 依存パッケージの取得 ---"
flutter pub get || echo "!! flutter pub get に失敗しました"

echo ""
echo "--- App Store Connect 用ツールの準備 ---"
# システムの Python を汚さないよう venv に入れる
if command -v python3 >/dev/null 2>&1; then
  python3 -m venv .venv 2>/dev/null || true
  if [ -f .venv/bin/pip ]; then
    .venv/bin/pip install --quiet --upgrade pip
    .venv/bin/pip install --quiet pyjwt cryptography requests pillow
    echo "  .venv を作成しました（tool/*.py と store_assets/*.py で使います）"
  else
    echo "  venv を作れなかったため、必要になったら手動で入れてください:"
    echo "    pip install pyjwt cryptography requests pillow"
  fi
else
  echo "  python3 が見つかりません。ASC 操作ツールは使えません。"
fi

echo ""
echo "--- 静的解析 ---"
flutter analyze || echo "!! analyze でエラーがあります"

cat <<'MSG'

=== 準備できました ===

よく使うコマンド:
  flutter analyze                 静的解析
  flutter test                    テスト（25件）
  flutter build apk --release     Android のビルド確認

  .venv/bin/python tool/check_testflight.py    TestFlight の配信状態
  .venv/bin/python tool/check_storefront.py    販売地域・価格の確認

  gh workflow run "iOS Auto Release to App Store" --repo hikuzawa/kokoro_talk

この環境でできないこと（クラウド共通の制約）:
  - iOS のビルド        … macOS が要るため GitHub Actions 側で実行します
  - Android エミュレータ … 仮想化が使えないため起動しません

詳細は docs/7_cloud_dev.md を参照してください。
MSG
