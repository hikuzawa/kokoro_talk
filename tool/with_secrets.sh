#!/usr/bin/env bash
# App Store Connect のキーを用意してコマンドを実行する。
#
# 探す順番:
#   1. 環境変数            … 既に入っていればそのまま実行（CIはこれ）
#   2. 1Password の op://  … 手元だけ。op が無ければ飛ばす
#   3. ファイル            … {変数名}_FILE で指定
#
# 使い方:
#   tool/with_secrets.sh python tool/check_storefront.py
#
# 参照先は tool/secret-refs.env に書いてあります（値は入っていません）。
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$REPO_ROOT/tool/secret-refs.env"

REQUIRED=(
  APP_STORE_CONNECT_API_KEY_ID
  APP_STORE_CONNECT_API_KEY_ISSUER
  APP_STORE_CONNECT_API_KEY_CONTENT
)

if [ $# -eq 0 ]; then
  echo "実行するコマンドを指定してください。" >&2
  echo "  例: tool/with_secrets.sh python tool/check_storefront.py" >&2
  exit 1
fi

# --- 1. 環境変数が揃っていれば、そのまま実行する -------------------------
missing=()
for name in "${REQUIRED[@]}"; do
  value="${!name:-}"
  file_var="${name}_FILE"
  if [ -z "$value" ] && [ -z "${!file_var:-}" ]; then
    missing+=("$name")
  fi
done

if [ ${#missing[@]} -eq 0 ]; then
  exec "$@"
fi

# --- 2. 1Password から取り出す（手元のみ） -------------------------------
if command -v op >/dev/null 2>&1 && [ -f "$ENV_FILE" ]; then
  if [ -n "${OP_SERVICE_ACCOUNT_TOKEN:-}" ] || op account list >/dev/null 2>&1; then
    exec op run --env-file="$ENV_FILE" -- "$@"
  fi
fi

# --- 3. どこにも無い場合は、案内を出して止まる ---------------------------
cat >&2 <<MSG
App Store Connect のキーが見つかりません。

不足しているもの:
$(printf '  - %s\n' "${missing[@]}")

どこに設定するか:

  クラウド環境（Claude Code の web / iOSアプリ）
    ここでは鍵を登録しても意味がありません。
    api.appstoreconnect.apple.com が塞がれており 403 になります。
    代わりに GitHub Actions の手動実行ワークフローを使ってください:
      gh workflow run "Check TestFlight (配信状態の確認)" --repo hikuzawa/kokoro_talk
    一覧は docs/7_cloud_dev.md の3章にあります。

  GitHub Actions
    リポジトリの Secrets（登録済み）。

  手元の端末
    1Password から取り出す場合:
      op signin        （または OP_SERVICE_ACCOUNT_TOKEN を設定）
    ファイルから読む場合:
      export APP_STORE_CONNECT_API_KEY_CONTENT_FILE=/path/AuthKey_XXXX.p8

使うキーの種類:
  ビルド・配信用（App Manager 以上）のキーです。
  売上レポート用のキーでは通りません。
MSG
exit 1
