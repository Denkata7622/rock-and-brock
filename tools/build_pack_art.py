#!/usr/bin/env python3
"""Slice the free CraftPix dungeon pack into the game's art drop-in folders.

The pack uses 16x16 source tiles while Rock & Brock renders 32x32 tiles, so
standalone props are scaled 2x. Wall faces and the floor are deliberately not
extracted: the walls use a different projection, and the game keeps its original
checkerboard floor.

Run from the project root (requires Pillow):

    python tools/build_pack_art.py

Re-running is safe; the generated files are deterministic.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
PACK = ROOT / "assets" / "free-2d-top-down-pixel-dungeon-asset-pack"
PNG = PACK / "PNG"
TILED = PACK / "Tiled_files"
ART = ROOT / "assets" / "art"
ITEMS = ART / "items"
DECOR = ART / "decor"

SHEETS: dict[str, Image.Image] = {}


def sheet(path: Path) -> Image.Image:
    key = str(path)
    if key not in SHEETS:
        SHEETS[key] = Image.open(path).convert("RGBA")
    return SHEETS[key]


def png(name: str) -> Image.Image:
    return sheet(PNG / f"{name}.png")


def tiled(name: str) -> Image.Image:
    return sheet(TILED / f"{name}.png")


def crop(img: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    return img.crop(box)


def scaled(img: Image.Image, factor: int = 2) -> Image.Image:
    return img.resize((img.width * factor, img.height * factor), Image.Resampling.NEAREST)


def centered(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Place a sprite on a transparent canvas without distortion."""
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.alpha_composite(img, ((size[0] - img.width) // 2, (size[1] - img.height) // 2))
    return canvas


def fit(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    w, h = img.size
    scale = min(size[0] / w, size[1] / h)
    return centered(img.resize((max(1, round(w * scale)), max(1, round(h * scale))),
                               Image.Resampling.NEAREST), size)


def colorize(img: Image.Image, shadow: tuple[int, int, int],
             mid: tuple[int, int, int], light: tuple[int, int, int]) -> Image.Image:
    """Recolour a sprite from luminance while keeping the original alpha."""
    gray = ImageOps.grayscale(img.convert("RGB"))
    out = Image.new("RGBA", img.size)
    src = gray.load()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            v = src[x, y] / 255.0
            if v < 0.5:
                t = v * 2.0
                c = tuple(round(shadow[i] + (mid[i] - shadow[i]) * t) for i in range(3))
            else:
                t = (v - 0.5) * 2.0
                c = tuple(round(mid[i] + (light[i] - mid[i]) * t) for i in range(3))
            dst[x, y] = (*c, img.getpixel((x, y))[3])
    return out


def save(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print(f"  {path.relative_to(ROOT)}  {img.width}x{img.height}")


def key_icon(colour: str) -> None:
    palettes = {
        "gold": ((62, 38, 6), (196, 148, 38), (255, 241, 168)),
        "red": ((54, 8, 10), (190, 42, 50), (255, 176, 150)),
        "blue": ((8, 24, 62), (54, 118, 220), (172, 220, 255)),
        "green": ((10, 40, 18), (62, 168, 74), (184, 255, 170)),
    }
    sprite = crop(png("Objects"), (3 * 16, 0, 4 * 16, 1 * 16))
    if colour != "gold":
        sprite = colorize(sprite, *palettes[colour])
    save(fit(sprite, (32, 32)), ITEMS / f"key_{colour}.png")


def item_icons() -> None:
    for colour in ("gold", "red", "blue", "green"):
        key_icon(colour)

    # Clean 19x17 gold pile from the Tiled object atlas.
    gold = crop(tiled("Objects"), (215, 23, 234, 40))
    save(fit(gold, (32, 32)), ITEMS / "coins.png")

    # The blue potion recoloured into the game's green stamina flask.
    potion = crop(tiled("Objects"), (209, 80, 223, 99))
    save(fit(colorize(potion, (10, 34, 20), (44, 130, 62), (172, 255, 166)), (32, 32)),
         ITEMS / "flask.png")


def decor_icons() -> None:
    # Shield crest used by the wall shield decor.
    shield = crop(tiled("Objects"), (112, 112, 127, 127))
    save(centered(scaled(shield, 2), (32, 32)), DECOR / "shield.png")

    # Barrel: the clean barrel in the raw object sheet (16x27, no attached prop).
    barrel = crop(png("Objects"), (96, 60, 112, 87))
    save(scaled(barrel, 2), DECOR / "barrel.png")

    # Two pot variants, a gold pile and a small cabinet from isolated Tiled components.
    # The clay pot is the smaller pot so it reads as a different vessel, not a sack.
    pot = crop(tiled("Objects"), (209, 80, 223, 99))
    save(scaled(pot, 2), DECOR / "pot.png")

    clay_pot = crop(tiled("Objects"), (274, 83, 285, 99))
    save(scaled(clay_pot, 2), DECOR / "clay_pot.png")

    gold = crop(tiled("Objects"), (215, 23, 234, 40))
    save(scaled(gold, 2), DECOR / "gold.png")

    crate = crop(tiled("Objects"), (82, 83, 95, 101))
    save(scaled(crate, 2), DECOR / "crate.png")

    ladder = crop(tiled("Objects"), (114, 17, 126, 66))
    save(scaled(ladder, 2), DECOR / "ladder.png")


def breakable_wall() -> None:
    """Cracked wall tile: the game's existing wall plus a pack crack overlay."""
    base = Image.open(ART / "wall.png").convert("RGBA")
    crack = crop(png("decorative_cracks_floor"), (0, 10 * 16, 32, 12 * 16))
    crack = crack.resize((crack.width * 2, crack.height * 2), Image.Resampling.NEAREST)
    overlay = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    src = crack.load()
    dst = overlay.load()
    for y in range(32):
        for x in range(32):
            r, g, b, a = src[x, y]
            dst[x, y] = (max(0, 150 - r // 3), max(0, 160 - g // 3),
                         max(0, 170 - b // 3), int(a * 0.72))
    base.alpha_composite(overlay)
    save(base, DECOR / "breakable_wall.png")


def main() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    ITEMS.mkdir(parents=True, exist_ok=True)
    DECOR.mkdir(parents=True, exist_ok=True)
    print("Building pack art:")
    item_icons()
    decor_icons()
    breakable_wall()
    print("Done.")


if __name__ == "__main__":
    main()
