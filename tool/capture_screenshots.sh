#!/usr/bin/env bash
# 起動中のAndroidエミュレータを操作して、ストア用スクリーンショットを撮影する。
#
# 前提:
#   - SCREENSHOT_MODE=true でビルドしたAPKがインストール済みであること
#     （プレミアム解放と、保護者確認の出題固定〈答えは7〉が有効になる）
#   - adb が使えること
#
# 使い方:
#   tool/capture_screenshots.sh phone   store_assets/raw
#   tool/capture_screenshots.sh tablet  store_assets/raw_ipad
#
# スマホとタブレットではカードの列数が変わる（2列 / 4列）ため、
# 押す位置を共通の割合で表せない。プロファイルごとに座標を持たせている。
set -euo pipefail

PROFILE="${1:?プロファイル（phone / tablet）を指定してください}"
OUT_DIR="${2:?出力先を指定してください}"

PACKAGE="com.hikuzawa.kokorotalk"
ACTIVITY="$PACKAGE/.MainActivity"

case "$PROFILE" in
  phone)
    WIDTH=1320; HEIGHT=2868; DENSITY=480
    # 画面内の相対位置（横, 縦）
    TAB_BASIC="0.114 0.284";  TAB_FEELING="0.281 0.284"; TAB_FOOD="0.464 0.284"
    CARD_2ND="0.740 0.433";   CARD_4TH="0.740 0.645"
    BTN_CLEAR="0.880 0.185";  NAV_SETTINGS="0.747 0.947"
    KEY_SEVEN="0.299 0.739";  KEY_OK="0.698 0.802"
    ROW_CARD_NEW="0.500 0.365"; ROW_VISIBILITY="0.500 0.541"; ROW_INSIGHTS="0.500 0.785"
    ;;
  tablet)
    WIDTH=2048; HEIGHT=2732; DENSITY=320
    TAB_BASIC="0.335 0.217";  TAB_FEELING="0.406 0.217"; TAB_FOOD="0.485 0.217"
    CARD_2ND="0.377 0.334";   CARD_4TH="0.869 0.334"
    BTN_CLEAR="0.948 0.147";  NAV_SETTINGS="0.750 0.955"
    KEY_SEVEN="0.413 0.673";  KEY_OK="0.586 0.718"
    ROW_CARD_NEW="0.500 0.273"; ROW_VISIBILITY="0.500 0.397"; ROW_INSIGHTS="0.500 0.561"
    ;;
  *)
    echo "不明なプロファイル: $PROFILE (phone か tablet)" >&2
    exit 1
    ;;
esac

mkdir -p "$OUT_DIR"

tap() {
  # "0.5 0.3" のような割合を受け取り、実座標に直して押す
  local rx ry x y
  read -r rx ry <<< "$1"
  x=$(awk -v w="$WIDTH" -v r="$rx" 'BEGIN{printf "%d", w*r}')
  y=$(awk -v h="$HEIGHT" -v r="$ry" 'BEGIN{printf "%d", h*r}')
  adb shell input tap "$x" "$y"
  sleep "${2:-2}"
}

shot() {
  sleep 2
  adb exec-out screencap -p > "$OUT_DIR/$1.png"
  echo "  撮影: $1"
}

echo "=== $PROFILE : ${WIDTH}x${HEIGHT} (density $DENSITY) ==="
adb shell wm size "${WIDTH}x${HEIGHT}"
adb shell wm density "$DENSITY"
sleep 2

adb shell am force-stop "$PACKAGE"
adb shell am start -n "$ACTIVITY" > /dev/null
sleep 12

# 0. 分析レポートが空にならないよう、先に何回かカードを押しておく
echo "  統計データを作成中..."
for _ in 1 2 3; do
  tap "$CARD_2ND" 1
  tap "$CARD_4TH" 1
done
tap "$TAB_FEELING" 1
tap "$CARD_2ND" 1
tap "$TAB_FOOD" 1
tap "$CARD_2ND" 1
tap "$TAB_BASIC" 1
tap "$BTN_CLEAR" 1

# 1. ボード（きほん）
shot board

# 2. センテンス（おみず → ちょうだい）
tap "$TAB_FOOD"
tap "$CARD_2ND" 3
tap "$TAB_BASIC"
tap "$CARD_4TH" 3
shot sentence

# 3. きもち
tap "$BTN_CLEAR"
tap "$TAB_FEELING" 3
shot feelings

# 4. 保護者確認
tap "$NAV_SETTINGS" 4
shot parent_gate

# 5. ゲート突破（撮影用ビルドでは答えが常に7）
tap "$KEY_SEVEN" 1
tap "$KEY_OK" 4

# 6. カード作成
tap "$ROW_CARD_NEW" 4
shot card_edit
adb shell input keyevent KEYCODE_BACK; sleep 3

# 7. こころ分析レポート
tap "$ROW_INSIGHTS" 4
shot insights
adb shell input keyevent KEYCODE_BACK; sleep 3

# 8. カードの表示・非表示
tap "$ROW_VISIBILITY" 4
shot visibility

adb shell wm size reset
adb shell wm density reset

echo "撮影枚数: $(ls -1 "$OUT_DIR"/*.png | wc -l)"
