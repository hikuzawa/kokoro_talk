#!/usr/bin/env bash
# セッション開始時に、クラウド環境へ Flutter SDK を用意する。
#
# 手元(Windows)では何もしない。クラウド環境だけで動く。
# 何度実行しても壊れない（導入済みなら再取得しない）。
#
# 判定は OS で行う（Linux なら動く）。
# 以前は CLAUDE_CODE_REMOTE の有無で判定していたが、
# 2026-08-30 のクラウドでの実測で、フックが走る時点ではまだこの変数が
# 見えておらず 35ms・exit 0 で素通りしていた（＝Flutter が入らない）。
# 対話シェルから見ると立っているので、後から確認しても気づけない。
# 手元は Windows で uname が MINGW を返すため、OS判定で十分に区別できる。
#
# Flutter のバージョンは .github/workflows/*.yml から読む。
# ここに数字を直接書くと、CIだけ上げたときに黙ってズレて
# 「ズレたバージョンでテストが通った」という事故になる。
set -uo pipefail

START_TS=$(date +%s)
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

# --- 明示的に止めたいとき -------------------------------------------------
if [ -n "${KOKORO_SKIP_SESSION_SETUP:-}" ]; then
  echo "[session-start] KOKORO_SKIP_SESSION_SETUP のため何もしません。"
  exit 0
fi

# --- 手元(Windows)では何もしない ------------------------------------------
# Git Bash の uname は MINGW64_NT-… を返すのでここで抜ける。
OS_NAME="$(uname -s 2>/dev/null || echo unknown)"
case "$OS_NAME" in
  Linux) ;;
  *)
    exit 0
    ;;
esac

echo "[session-start] クラウド環境の準備を開始します。"
if [ -n "${CLAUDE_CODE_REMOTE:-}" ]; then
  echo "[session-start] 判定: Linux / CLAUDE_CODE_REMOTE あり"
else
  echo "[session-start] 判定: Linux（CLAUDE_CODE_REMOTE は未設定。OSで判定）"
fi

# --- CI が使っている Flutter の指定を読む ---------------------------------
# flutter-version があればそれを、無ければ channel を使う。
read_flutter_spec() {
  local version channel
  version=$(grep -rhoP "^\s*flutter-version:\s*['\"]?\K[0-9][0-9.]*" \
    .github/workflows/*.yml 2>/dev/null | head -1)
  if [ -n "$version" ]; then
    echo "version:$version"
    return
  fi
  channel=$(grep -rhoP "^\s*channel:\s*['\"]?\K[a-z]+" \
    .github/workflows/*.yml 2>/dev/null | head -1)
  echo "channel:${channel:-stable}"
}

SPEC="$(read_flutter_spec)"
SPEC_KIND="${SPEC%%:*}"
SPEC_VALUE="${SPEC#*:}"
echo "[session-start] CI の指定: $SPEC_KIND = $SPEC_VALUE"
if [ -n "${FLUTTER_STORAGE_BASE_URL:-}" ]; then
  echo "[session-start] SDKの取得元: $FLUTTER_STORAGE_BASE_URL（ミラー指定あり）"
fi

FLUTTER_DIR="${FLUTTER_HOME:-$HOME/.flutter-sdk}"

# --- Flutter を用意する ---------------------------------------------------
ensure_flutter() {
  if command -v flutter >/dev/null 2>&1; then
    echo "[session-start] Flutter は導入済みです: $(command -v flutter)"
    return 0
  fi

  if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
    echo "[session-start] 既存の SDK を再利用します: $FLUTTER_DIR"
  else
    echo "[session-start] Flutter SDK を取得します（数分かかります）…"
    local branch="stable"
    [ "$SPEC_KIND" = "channel" ] && branch="$SPEC_VALUE"
    [ "$SPEC_KIND" = "version" ] && branch="$SPEC_VALUE"

    rm -rf "$FLUTTER_DIR"
    if ! git clone --depth 1 --branch "$branch" \
        https://github.com/flutter/flutter.git "$FLUTTER_DIR" 2>&1 | tail -3; then
      echo "[session-start] !! Flutter の取得に失敗しました。"
      return 1
    fi
  fi

  export PATH="$FLUTTER_DIR/bin:$PATH"

  # root で clone すると git が所有者を警告して flutter が止まることがある
  git config --global --add safe.directory "$FLUTTER_DIR" 2>/dev/null || true

  # 後続のシェルでも使えるようにしておく
  local line="export PATH=\"$FLUTTER_DIR/bin:\$PATH\""
  for profile in "$HOME/.bashrc" "$HOME/.profile"; do
    [ -f "$profile" ] || touch "$profile"
    grep -qF "$FLUTTER_DIR/bin" "$profile" 2>/dev/null || echo "$line" >> "$profile"
  done
  # PATH を読まない経路のために、実体へのリンクも用意する
  if [ -w /usr/local/bin ]; then
    ln -sf "$FLUTTER_DIR/bin/flutter" /usr/local/bin/flutter 2>/dev/null || true
    ln -sf "$FLUTTER_DIR/bin/dart" /usr/local/bin/dart 2>/dev/null || true
  fi

  flutter config --no-analytics >/dev/null 2>&1 || true
  return 0
}

if ! ensure_flutter; then
  echo "[session-start] Flutter を用意できませんでした。"
  exit 1
fi

# 初回は Dart SDK のダウンロードが走る。ここで失敗しても
# 黙って先へ進むと、次の pub get が分かりにくい形で落ちるため、
# エラーを握り潰さずそのまま出す。
#
# 取得元は既定で許可されているので、失敗の多くは一時的なもの。
# 案内は「まず再実行」を先に置く。ミラー指定は最後の手段。
if ! VERSION_OUTPUT="$(flutter --version 2>&1)"; then
  echo "[session-start] !! flutter の初期化に失敗しました。"
  echo "$VERSION_OUTPUT" | tail -15
  echo ""
  echo "[session-start] 対処:"
  echo "  1. まず、もう一度実行してください。"
  echo "       bash .claude/hooks/session-start.sh"
  echo "     取得先の一時的な不調であることがほとんどです。"
  echo "     取得済みの SDK は再利用するので、やり直しても遅くなりません。"
  echo ""
  echo "  2. 繰り返し失敗する場合のみ、ミラーを指定してください（最後の手段）:"
  echo "       export FLUTTER_STORAGE_BASE_URL=<ミラーのURL>"
  echo ""
  echo "  Dart SDK の取得元 storage.googleapis.com は既定で許可されています。"
  echo "  そのため、ネットワークの許可設定が原因である可能性は低いです。"
  exit 1
fi
echo "[session-start] $(echo "$VERSION_OUTPUT" | head -1)"

# --- 依存の解決 -----------------------------------------------------------
echo "[session-start] flutter pub get …"
if ! flutter pub get >/dev/null 2>&1; then
  echo "[session-start] !! flutter pub get に失敗しました。"
  flutter pub get 2>&1 | tail -10
  exit 1
fi

# --- Python ツールの依存 ---------------------------------------------------
# tool/*.py が App Store Connect API を叩く。
# コンテナ同梱の Debian 版 cryptography が壊れており、
# import cryptography は通るのに import jwt で落ちるため、入れ直す。
#
# --force-reinstall は使わない。既存の PyJWT を消そうとして
# 「Cannot uninstall PyJWT ... RECORD file not found」で失敗する
# （2026-08-30 のクラウドで実際に出た）。--ignore-installed なら
# 消さずに上書きするので、この経路を踏まない。
if command -v python3 >/dev/null 2>&1; then
  if ! python3 -c "import jwt" >/dev/null 2>&1; then
    echo "[session-start] Python の依存を入れ直します（cryptography / pyjwt）…"
    python3 -m pip install --quiet --ignore-installed \
      cryptography pyjwt requests pillow 2>&1 | tail -3 || \
      python3 -m pip install --quiet --break-system-packages --ignore-installed \
        cryptography pyjwt requests pillow 2>&1 | tail -3 || true
  fi
  if python3 -c "import jwt" >/dev/null 2>&1; then
    echo "[session-start] Python: jwt を読み込めました。"
  else
    # クラウドからは api.appstoreconnect.apple.com が塞がれているため、
    # ここが失敗しても実害は無い。ASC の操作はワークフロー経由。
    echo "[session-start] 注: jwt を読み込めませんでした。"
    echo "  クラウドでは tool/*.py はどのみち使えないので、支障はありません。"
    echo "  App Store Connect は gh workflow run で操作します。"
  fi
fi

echo "[session-start] 完了（$(( $(date +%s) - START_TS )) 秒）"
exit 0
