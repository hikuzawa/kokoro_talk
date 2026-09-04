#!/usr/bin/env python3
"""実機/エミュレータで撮ったスクリーンショットを、App Store の提出サイズに整えます。

`raw/` に置いた 1320x2868 のキャプチャを読み、各サイズのフォルダへ書き出します。

    python store_assets/build_screenshots.py

撮影方法（Androidエミュレータ）:
    # 画面を 6.9インチ相当（1320x2868 @3x）にする
    adb shell wm size 1320x2868
    adb shell wm density 480
    adb exec-out screencap -p > store_assets/raw/board.png

    # iPad は縦横比が違うため別途撮影する（2048x2732 @2x）
    adb shell wm size 2048x2732
    adb shell wm density 320
    adb exec-out screencap -p > store_assets/raw_ipad/board.png

    # 撮り終えたら元に戻す
    adb shell wm size reset && adb shell wm density reset

前提:
    pip install pillow
"""

from __future__ import annotations

import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit('Pillow が必要です:  pip install pillow')

ROOT = Path(__file__).resolve().parent

# 撮影元（左）と、そこから生成するサイズ（右）
# iPhone と iPad は縦横比が違うため、それぞれ別に撮影したものを使う。
SOURCES: dict[str, dict[str, tuple[int, int]]] = {
    'raw': {
        '6.9-inch': (1320, 2868),  # iPhone 16 Pro Max など
        '6.5-inch': (1242, 2688),  # iPhone 11 Pro Max など
    },
    'raw_ipad': {
        'ipad-13inch': (2048, 2732),  # iPad Pro 12.9/13インチ
    },
}

# Android のシステムUI（ステータスバー・ジェスチャーバー）を消す範囲。
#
# Apple のガイドライン 2.3.10 は、iOS以外のステータスバーが写った
# スクリーンショットを認めない。2026-09-01 にこれで却下された。
# エミュレータで撮っているため、時刻・電波・電池と下部のバーが Android のものになる。
#
# 値は実測（`board.png` を走査して求めた帯の位置）:
#   1320x2868  ステータスバーのアイコン y=64〜103 / アプリバーの中身 y=228〜
#              下部のバー y=2826〜2837 / タブの文字 y=2730〜2765
#   2048x2732  アイコン y=67〜92 / アプリバー y=200〜
#              下部のバー y=2696〜2703 / タブの文字 y=2623〜2647
SYSTEM_UI: dict[tuple[int, int], tuple[int, int]] = {
    (1320, 2868): (150, 78),   # (上から消す高さ, 下から消す高さ)
    (2048, 2732): (140, 68),
}


def strip_system_ui(image: 'Image.Image', label: str) -> 'Image.Image':
    """上下のシステムUIを、隣接する背景色で塗りつぶします。

    切り取って詰めるのではなく塗るだけなので、寸法も本体の位置も変わりません。

    **消す前に、その範囲に本当にシステムUIがあるかを確かめます。**
    確認せずに塗ると、アプリ自身のUIを消してしまっても気づけません。
    """
    size = image.size
    bands = SYSTEM_UI.get(size)
    if bands is None:
        print(f'  {label}: 消す範囲が未定義のサイズ {size} のため、そのまま使います。')
        return image

    top_h, bottom_h = bands
    width, height = size
    pixels = image.convert('RGB').load()

    def has_content(y0: int, y1: int) -> bool:
        """その帯に、背景でない画素があるか。"""
        for y in range(y0, y1):
            for x in range(0, width, 2):
                if sum(pixels[x, y]) < 600:
                    return True
        return False

    result = image.copy()
    from PIL import ImageDraw
    draw = ImageDraw.Draw(result)

    for name, (y0, y1) in (('上', (0, top_h)), ('下', (height - bottom_h, height))):
        if not has_content(y0, y1):
            print(f'  {label}: {name}の範囲に消すものがありません（撮り方が変わった可能性）。')
            continue
        # 帯のすぐ内側の色を拾う。白決め打ちにするとテーマ変更で破綻する。
        sample_y = y1 + 2 if name == '上' else y0 - 3
        sample_y = max(0, min(height - 1, sample_y))
        bg = pixels[width // 2, sample_y]
        draw.rectangle([0, y0, width, y1], fill=bg)
    return result


# 提出時の並び順（この順にファイル名を付け替えます）
ORDER = [
    'board',
    'sentence',
    'feelings',
    'parent_gate',
    'card_edit',
    'insights',
    'visibility',
]


def main() -> int:
    for raw_name, targets in SOURCES.items():
        raw_dir = ROOT / raw_name
        if not raw_dir.is_dir():
            print(f'{raw_dir} がありません。スキップします。')
            continue

        sources = {p.stem: p for p in raw_dir.glob('*.png')}
        missing = [name for name in ORDER if name not in sources]
        if missing:
            print(f'注意: {raw_name} に未撮影の画面があります -> {", ".join(missing)}')

        names = [n for n in ORDER if n in sources]
        names += sorted(n for n in sources if n not in ORDER)

        for label, size in targets.items():
            out_dir = ROOT / label
            out_dir.mkdir(parents=True, exist_ok=True)

            for index, name in enumerate(names, start=1):
                image = Image.open(sources[name]).convert('RGB')
                # システムUIは元の解像度のまま消す（縮小後だと帯の位置がずれる）
                image = strip_system_ui(image, f'{raw_name}/{name}')
                if image.size != size:
                    image = image.resize(size, Image.LANCZOS)
                out_path = out_dir / f'{index:02d}_{name}.png'
                image.save(out_path, 'PNG')
                print(f'{label}/{out_path.name}  {image.size}')

    # 課金商品の審査用スクリーンショットも同じ処理を通す。
    # 公開はされないが審査員が見るもので、Android のUIが写ったままだった。
    iap_dir = ROOT / 'iap_review'
    if iap_dir.is_dir():
        for path in sorted(iap_dir.glob('*.png')):
            image = Image.open(path).convert('RGB')
            cleaned = strip_system_ui(image, f'iap_review/{path.stem}')
            cleaned.save(path, 'PNG')
            print(f'iap_review/{path.name}  {cleaned.size}')

    return 0


if __name__ == '__main__':
    sys.exit(main())
