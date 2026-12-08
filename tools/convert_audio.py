"""Convert FLAC files in assets/audio to OGG so Godot can play them.

Godot 4.7 does not decode FLAC at runtime, but it does play OGG, MP3, and WAV.
This helper requires ffmpeg on PATH.

    python tools/convert_audio.py

It keeps your .flac originals and writes .ogg next to them. Existing .ogg files
are left alone. Install ffmpeg (for example with `winget install ffmpeg`) if the
script cannot find it.
"""
from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"


def main() -> int:
    flac_files = sorted(AUDIO.glob("*.flac"))
    if not flac_files:
        print(f"No .flac files found in {AUDIO}")
        return 0
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        print("ffmpeg was not found on PATH.")
        print("Install it, then run: python tools/convert_audio.py")
        print("Windows: winget install ffmpeg")
        return 1
    for src in flac_files:
        dst = src.with_suffix(".ogg")
        if dst.exists():
            print(f"skip {src.name}: {dst.name} already exists")
            continue
        print(f"convert {src.name} -> {dst.name}")
        result = subprocess.run(
            [ffmpeg, "-y", "-i", str(src), "-vn", "-c:a", "libvorbis", "-q:a", "5", str(dst)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
        )
        if result.returncode != 0:
            print(result.stderr[-2000:])
            return result.returncode
    print("Done. Restart Godot so it imports the new OGG files.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
