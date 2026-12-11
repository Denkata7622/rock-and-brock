#!/usr/bin/env python3
"""Slice the Tiny RPG Character Asset Pack 01 Orc into animated enemy strips.

The pack ships 100x100 frames with the character occupying only a small part of
the cell. Drawing the raw frames would make the orc tiny and its animations
drift around. This script:

  * crops every frame to one shared stage rectangle (the union of all frames
    across all animations, plus a 1px margin), so frame-to-frame alignment is
    preserved;
  * scales the result 2x with nearest-neighbour resampling, matching the 2x
    pixel scale of the CraftPix props already used by the game;
  * writes one horizontal strip per animation to assets/art/enemies/orc/.

Game-side constants (scripts/enemy.gd) depend on the values below:

  STAGE        = (35, 32, 75, 67)  -> 40x35 source pixels -> 80x70 per cell
  SCALE        = 2
  feet row     = y 57 in the source frame -> 50px in the 70px cell
  cell centre  = 35px; feet sit 15px below the centre
  ground line  = 14px below the enemy origin (the bottom of its 28x28 hitbox)

The source sheets have a matching "with shadows" folder. It is deliberately not
used: the baked shadow would fight the game's darkness overlay and would also be
tinted by the per-archetype enemy modulate colour.

Run from the project root (requires Pillow):

    python tools/build_enemy_art.py

Re-running is safe; the generated files are deterministic.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PACK = ROOT / "assets" / "Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc"
ORC = PACK / "Characters(100x100 split)" / "Orc" / "Orc"
OUT = ROOT / "assets" / "art" / "enemies" / "orc"

FRAME = 100
SCALE = 2
# Crop shared by every frame so the orc keeps its alignment between animations.
STAGE = (35, 32, 75, 67)  # left, top, right, bottom (exclusive)
CELL_W = (STAGE[2] - STAGE[0]) * SCALE
CELL_H = (STAGE[3] - STAGE[1]) * SCALE

# (output stem, source stem, expected frame count). Order is the gameplay order.
ANIMATIONS = [
    ("orc_idle", "Orc_Idle", 6),
    ("orc_walk", "Orc_Walk", 8),
    ("orc_attack01", "Orc_Attack01", 6),
    ("orc_attack02", "Orc_Attack02", 6),
    ("orc_hurt", "Orc_Hurt", 4),
    ("orc_death", "Orc_Death", 4),
]


def load_strip(name: str) -> Image.Image:
    path = ORC / f"{name}.png"
    if not path.exists():
        raise SystemExit(f"missing source sheet: {path.relative_to(ROOT)}")
    return Image.open(path).convert("RGBA")


def union_bbox() -> tuple[int, int, int, int]:
    """Union of every visible pixel in every animation, for validation."""
    union = None
    for _, source, _ in ANIMATIONS:
        strip = load_strip(source)
        for i in range(strip.width // FRAME):
            box = strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)).getbbox()
            if box is None:
                continue
            union = box if union is None else (
                min(union[0], box[0]), min(union[1], box[1]),
                max(union[2], box[2]), max(union[3], box[3]),
            )
    if union is None:
        raise SystemExit("source sheets are empty")
    return union


def build(name: str, source: str, count: int) -> Image.Image:
    strip = load_strip(source)
    if strip.width != count * FRAME or strip.height != FRAME:
        raise SystemExit(
            f"{source}: expected {count} frames of {FRAME}x{FRAME}, "
            f"found {strip.width}x{strip.height}"
        )

    out = Image.new("RGBA", (count * CELL_W, CELL_H), (0, 0, 0, 0))
    for i in range(count):
        frame = strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))
        frame = frame.crop(STAGE)
        frame = frame.resize((CELL_W, CELL_H), Image.Resampling.NEAREST)
        out.alpha_composite(frame, (i * CELL_W, 0))
    return out


def main() -> None:
    bbox = union_bbox()
    if bbox[0] < STAGE[0] or bbox[1] < STAGE[1] or bbox[2] > STAGE[2] or bbox[3] > STAGE[3]:
        raise SystemExit(f"animation content {bbox} escaped the crop stage {STAGE}")

    OUT.mkdir(parents=True, exist_ok=True)
    print("Building Orc enemy animation strips:")
    print(f"  content bounds: {bbox}  stage: {STAGE}  cell: {CELL_W}x{CELL_H}")
    for stem, source, count in ANIMATIONS:
        image = build(stem, source, count)
        path = OUT / f"{stem}.png"
        image.save(path)
        print(f"  {path.relative_to(ROOT)}  {image.width}x{image.height}  "
              f"{count} frames")
    print("Done.")


if __name__ == "__main__":
    main()
