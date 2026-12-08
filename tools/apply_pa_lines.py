"""Insert the per-room gods' PA lines into the generated level scenes.

`generate_levels.py` already writes `pa_speaker` / `pa_line` into a freshly built
scene. This script patches the scenes that already exist, so the room layout is
left alone and only the two PA properties are added.

    python tools/apply_pa_lines.py

Running it twice is safe: a scene that already has a `pa_line` is skipped.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LEVEL_DIR = os.path.join(ROOT, "scenes", "levels")
sys.path.insert(0, HERE)

from generate_levels import LEVELS, PA_LINES  # noqa: E402


def patch(file_no: str) -> str:
    path = os.path.join(LEVEL_DIR, f"level_{file_no}.tscn")
    if not os.path.exists(path):
        return f"level_{file_no}.tscn: missing, run generate_levels.py first"
    speaker, line = PA_LINES.get(file_no, ("", ""))
    if not line:
        return f"level_{file_no}.tscn: no PA line defined"

    with open(path, "r", encoding="utf-8", newline="") as fh:
        text = fh.read()
    if "pa_line" in text:
        return f"level_{file_no}.tscn: already has a PA line"

    out = []
    inserted = False
    for raw in text.splitlines(keepends=True):
        out.append(raw)
        if not inserted and raw.startswith("max_dial"):
            out.append(f'pa_speaker = {json.dumps(speaker)}\n')
            out.append(f'pa_line = {json.dumps(line)}\n')
            inserted = True
    if not inserted:
        return f"level_{file_no}.tscn: no max_dial line found"

    with open(path, "w", encoding="utf-8", newline="") as fh:
        fh.write("".join(out))
    return f"level_{file_no}.tscn: added PA line ({speaker})"


def main() -> None:
    for lv in LEVELS:
        print(patch(lv["file"]))


if __name__ == "__main__":
    main()
