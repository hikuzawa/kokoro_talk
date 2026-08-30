#!/usr/bin/env bash
# 1Password からシークレットを読み込んでコマンドを実行する。
#
# 使い方:
#   tool/with_secrets.sh python tool/check_storefront.py
#   tool/with_secrets.sh bash -c 'echo $APP_STORE_CONNECT_API_KEY_ID'
#
# 参照先は .devcontainer/secret-refs.env に書いてあります（値は入っていません）。
#
# 認証:
#   - Codespace など画面が無い環境では、サービスアカウントのトークンを
#     環境変数 OP_SERVICE_ACCOUNT_TOKEN に入れておきます。
#   - ローカルの端末では `op signin` でも動きます。
set -euo pipefail

ENV_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.devcontainer/secret-refs.env"

if [ $# -eq 0 ]; then
  echo "実行するコマンドを指定してください。" >&2
  echo "  例: tool/with_secrets.sh python tool/check_storefront.py" >&2
  exit 1
fi

if ! command -v op >/dev/null 2>&1; then
  cat >&2 <<'MSG'
1Password CLI (op) が見つかりません。

Codespace なら .devcontainer/setup.sh が入れているはずです。
入っていない場合は docs/7_cloud_dev.md の手順で導入してください。

シークレットを環境変数に直接入れて実行することもできます:
  APP_STORE_CONNECT_API_KEY_ID=... python tool/check_storefront.py
MSG
  exit 1
fi

if [ ! -f "$ENV_FILE" ]; then
  echo "$ENV_FILE がありません。" >&2
  exit 1
fi

if [ -z "${OP_SERVICE_ACCOUNT_TOKEN:-}" ] && ! op account list >/dev/null 2>&1; then
  cat >&2 <<'MSG'
1Password にサインインしていません。

Codespace の場合:
  GitHub > Settings > Codespaces > Secrets に
  OP_SERVICE_ACCOUNT_TOKEN を登録してください（1Password のサービスアカウント）。

手元の端末の場合:
  op signin
MSG
  exit 1
fi

# op run が参照を実際の値に差し替えて、子プロセスへ環境変数として渡す
exec op run --no-masking=false --env-file="$ENV_FILE" -- "$@"
