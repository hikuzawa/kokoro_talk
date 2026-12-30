#!/usr/bin/env python3
"""Generate bundled high-quality Japanese preset voice MP3s via VOICEVOX Nemo.

Reads StorageService.presetCardDefinitions directly from
lib/src/services/storage_service.dart (single source of truth) and outputs:
  assets/voices/<char>/<preset_id>.mp3
  assets/voices/<char>/_preview.mp3
  assets/voices/manifest.json

Credit requirement (https://voicevox.hiroshiba.jp/nemo/term/):
  Display "VOICEVOX Nemo" in the app and store description.

Usage:
  docker run -d --name vv-nemo-gen -p 127.0.0.1:50121:50121 voicevox/voicevox_nemo_engine:cpu-latest
  python3 tool/generate_preset_voices.py --dry-run
  python3 tool/generate_preset_voices.py
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
STORAGE_DART = REPO_ROOT / "lib" / "src" / "services" / "storage_service.dart"
VOICES_DIR = REPO_ROOT / "assets" / "voices"
MANIFEST_PATH = VOICES_DIR / "manifest.json"
DEFAULT_VV_URL = "http://127.0.0.1:50121"

PREVIEW_TEXT = "こんにちは。いっしょにおはなししようね。"

# Distinct commercial-free VOICEVOX Nemo speakers mapped to existing app character IDs.
VOICEVOX_PRESETS: dict[str, dict[str, Any]] = {
    "oneesan": {
        "speaker_id": 10005,
        "voice_name": "VOICEVOX Nemo:女声1",
        "label": "おねえさんのこえ（明るくやさしい女性）",
        "speedScale": 0.96,
        "pitchScale": 0.0,
        "intonationScale": 1.05,
    },
    "oniisan": {
        "speaker_id": 10001,
        "voice_name": "VOICEVOX Nemo:男声1",
        "label": "おにいさんのこえ（さわやかな男性）",
        "speedScale": 0.96,
        "pitchScale": 0.0,
        "intonationScale": 1.05,
    },
    "anime": {
        "speaker_id": 10007,
        "voice_name": "VOICEVOX Nemo:女声2",
        "label": "かわいいこえ（明るい高めの声）",
        "speedScale": 1.00,
        "pitchScale": 0.03,
        "intonationScale": 1.15,
    },
    "ojisan": {
        "speaker_id": 10002,
        "voice_name": "VOICEVOX Nemo:男声3",
        "label": "おちついたこえ（あたたかい低めの男性）",
        "speedScale": 0.92,
        "pitchScale": -0.02,
        "intonationScale": 1.0,
    },
}

FALLBACK_FFMPEG_CANDIDATES = (
    "/home/hikuzawa/projects/todostats/node_modules/@remotion/compositor-linux-arm64-gnu/ffmpeg",
    "/home/hikuzawa/projects/world-stats/node_modules/@remotion/compositor-linux-arm64-gnu/ffmpeg",
)


def find_ffmpeg() -> str:
    env_ff = os.environ.get("FFMPEG_BIN", "").strip()
    if env_ff and Path(env_ff).is_file():
        return env_ff
    found = shutil.which("ffmpeg")
    if found:
        return found
    for cand in FALLBACK_FFMPEG_CANDIDATES:
        if Path(cand).is_file():
            return cand
    raise RuntimeError("ffmpeg binary not found. Install ffmpeg or set FFMPEG_BIN.")


def parse_preset_cards(dart_path: Path) -> list[dict[str, str]]:
    text = dart_path.read_text(encoding="utf-8")
    m = re.search(r"presetCardDefinitions\s*=\s*\[(.*?)\];", text, re.S)
    if not m:
        raise RuntimeError(f"Could not locate presetCardDefinitions in {dart_path}")
    block = m.group(1)
    cards: list[dict[str, str]] = []
    for line_m in re.finditer(r"\{[^}]*'id'\s*:\s*'([^']+)'[^}]*'name'\s*:\s*'([^']+)'[^}]*\}", block):
        cards.append({"id": line_m.group(1), "name": line_m.group(2)})
    if not cards:
        raise RuntimeError("Parsed 0 preset cards from storage_service.dart")
    return cards


def vv_synthesize_wav(base_url: str, text: str, cfg: dict[str, Any]) -> bytes:
    speaker = int(cfg["speaker_id"])
    q_url = f"{base_url.rstrip('/')}/audio_query?{urllib.parse.urlencode({'text': text, 'speaker': speaker})}"
    q_req = urllib.request.Request(q_url, method="POST")
    with urllib.request.urlopen(q_req, timeout=30) as resp:
        query = json.loads(resp.read().decode("utf-8"))

    query["speedScale"] = float(cfg.get("speedScale", 1.0))
    query["pitchScale"] = float(cfg.get("pitchScale", 0.0))
    query["intonationScale"] = float(cfg.get("intonationScale", 1.0))
    query["volumeScale"] = 1.0
    query["prePhonemeLength"] = 0.04
    query["postPhonemeLength"] = 0.08
    query["outputSamplingRate"] = 24000
    query["outputStereo"] = False

    s_url = f"{base_url.rstrip('/')}/synthesis?speaker={speaker}"
    s_req = urllib.request.Request(
        s_url,
        data=json.dumps(query).encode("utf-8"),
        method="POST",
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(s_req, timeout=60) as resp:
        return resp.read()


def wav_to_mp3(ffmpeg_bin: str, wav_bytes: bytes, out_path: Path) -> int:
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=True) as tf:
        tf.write(wav_bytes)
        tf.flush()
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-i",
                tf.name,
                "-ac",
                "1",
                "-ar",
                "24000",
                "-codec:a",
                "libmp3lame",
                "-b:a",
                "48k",
                "-loglevel",
                "error",
                str(out_path),
            ],
            check=True,
        )
    return out_path.stat().st_size


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate bundled VOICEVOX Nemo preset voice MP3s")
    parser.add_argument("--url", default=os.environ.get("VOICEVOX_URL", DEFAULT_VV_URL))
    parser.add_argument("--only-char", choices=list(VOICEVOX_PRESETS.keys()), default=None)
    parser.add_argument("--force", action="store_true", help="Regenerate existing MP3 files")
    parser.add_argument("--dry-run", action="store_true", help="Print plan without calling API")
    args = parser.parse_args()

    cards = parse_preset_cards(STORAGE_DART)
    target_chars = [args.only_char] if args.only_char else list(VOICEVOX_PRESETS.keys())
    print(f"Cards: {len(cards)} | Characters: {target_chars} | Engine: VOICEVOX Nemo ({args.url})")
    print(f"Total clips: {(len(cards) + 1) * len(target_chars)}")

    if args.dry_run:
        for ch in target_chars:
            vc = VOICEVOX_PRESETS[ch]
            print(f"  [{ch}] speaker={vc['speaker_id']} ({vc['voice_name']}) — {vc['label']}")
        return 0

    ffmpeg_bin = find_ffmpeg()
    print(f"Using ffmpeg: {ffmpeg_bin}")

    manifest: dict[str, Any] = {
        "provider": "voicevox_nemo",
        "credit": "VOICEVOX Nemo",
        "preview_text": PREVIEW_TEXT,
        "characters": {},
        "files": {},
    }
    if MANIFEST_PATH.is_file():
        try:
            old = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
            if isinstance(old, dict) and old.get("provider") == "voicevox_nemo":
                if isinstance(old.get("files"), dict):
                    manifest["files"] = dict(old["files"])
                if isinstance(old.get("characters"), dict):
                    manifest["characters"] = dict(old["characters"])
        except Exception:
            pass

    generated = 0
    skipped = 0
    for ch in target_chars:
        vc = VOICEVOX_PRESETS[ch]
        out_dir = VOICES_DIR / ch
        out_dir.mkdir(parents=True, exist_ok=True)
        manifest["characters"][ch] = {
            "voice_name": vc["voice_name"],
            "speaker_id": vc["speaker_id"],
            "label": vc["label"],
        }
        char_files: dict[str, str] = dict(manifest["files"].get(ch, {}))

        items = [*cards, {"id": "_preview", "name": PREVIEW_TEXT}]
        print(f"--- [{ch}] {vc['voice_name']} ---")
        for item in items:
            cid = item["id"]
            out_path = out_dir / f"{cid}.mp3"
            rel_asset = f"voices/{ch}/{cid}.mp3"
            if out_path.is_file() and out_path.stat().st_size > 200 and not args.force:
                char_files[cid] = rel_asset
                skipped += 1
                continue
            wav_bytes = vv_synthesize_wav(args.url, item["name"], vc)
            sz = wav_to_mp3(ffmpeg_bin, wav_bytes, out_path)
            char_files[cid] = rel_asset
            generated += 1
            if generated % 10 == 0 or cid == "_preview":
                print(f"  OK {rel_asset} ({sz} bytes) — {item['name']}")

        manifest["files"][ch] = char_files

    VOICES_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    total_bytes = sum(p.stat().st_size for p in VOICES_DIR.rglob("*.mp3"))
    print(f"Done: generated={generated}, skipped={skipped}, total_mp3_size={total_bytes / 1024:.1f} KB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
