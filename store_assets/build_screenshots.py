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
                if image.size != size:
                    image = image.resize(size, Image.LANCZOS)
                out_path = out_dir / f'{index:02d}_{name}.png'
                image.save(out_path, 'PNG')
                print(f'{label}/{out_path.name}  {image.size}')

    return 0


if __name__ == '__main__':
    sys.exit(main())
