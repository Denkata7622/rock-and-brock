#!/usr/bin/env python3
"""Slice the free Raven Fantasy Icons pack into the game's art drop-in folder.

The pack's full 32x32 sheet is a 16-column grid of 32x32 cells. The free edition
numbers its icons ``fa1`` ... ``fa1742``; icon ``faN`` lives at cell
``((N - 1) % 16, (N - 1) // 16)``. Many numbers are absent in the free edition and
render as transparent cells, so only the icons named in ICONS below are extracted.

Run from the project root (requires Pillow):

    python tools/build_raven_icons.py

Re-running is safe; the generated files are deterministic. It overrides the
CraftPix key icons produced by ``build_pack_art.py`` so the whole inventory uses
one consistent icon style.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
PACK = (ROOT / "assets" / "Free - Raven Fantasy Icons" / "Free - Raven Fantasy Icons"
        / "Full Spritesheet" / "32x32.png")
ITEMS = ROOT / "assets" / "art" / "items"


# destination (relative to assets/art) -> Raven icon number
ICONS: dict[str, int] = {
    # ---- enemies / loot ----
    "items/coins.png": 131,             # gold coin
    "items/scrap.png": 205,             # pile of rusted scrap plates
    "items/bone_charm.png": 1166,       # crossed bones
    "items/relic_shard.png": 1089,      # blue crystal shard
    # ---- consumables / tools ----
    "items/bandage.png": 109,           # rolled cloth bandage
    "items/flask.png": 121,             # green stamina potion
    "items/torch.png": 81,              # lit hand torch
    "items/torch_unlit.png": 82,        # burnt-out torch
    "items/remote.png": 88,             # purple control wand
    "items/rock_jr.png": 18,            # small pile of stones
    "items/note.png": 105,              # rolled parchment scroll
    # ---- keyed hidden doors ----
    "items/key_bone.png": 74,           # bone key
    "items/key_silver.png": 72,         # silver key
    "items/key_ember.png": 79,          # ember key
    "items/key_gold.png": 78,           # gold key
    "items/key_red.png": 77,            # red key
    # ---- new smuggler stock ----
    "items/deep_flask.png": 123,        # blue potion
    "items/ward_rune.png": 148,         # silver ward crystal
    "items/ember_tonic.png": 1008,      # orange potion (ember)
    # ---- jewellery ----
    "items/accessory_neck_deep.png": 89,     # necklace with a blue pendant
    "items/accessory_neck_ember.png": 90,    # necklace with a warm pendant
    "items/accessory_neck_vigil.png": 116,   # silver chain
    "items/accessory_ring_ram.png": 118,
    "items/accessory_ring_echo.png": 116,
    "items/accessory_ring_ward.png": 117,
    "items/accessory_ring_miser.png": 129,
    # ---- hidden relics ----
    "items/relic_R01.png": 163,         # Emberglass Eye
    "items/relic_R02.png": 152,         # Warden's Nail
    "items/relic_R03.png": 1065,        # Pale Root
    "items/relic_R04.png": 166,         # Sable Pearl
    "items/relic_R05.png": 151,         # Ash Crown
    "items/relic_R06.png": 1003,        # Moon Dial
    "items/relic_R07.png": 1091,        # Grave Ward
    "items/relic_R08.png": 1042,        # Titan's Heart
}

# Blue/green room keys reuse the silver key silhouette, recoloured with the same
# three-stop gradient as tools/build_pack_art.py.
KEY_PALETTES: dict[str, tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]] = {
    "blue": ((8, 24, 62), (54, 118, 220), (172, 220, 255)),
    "green": ((10, 40, 18), (62, 168, 74), (184, 255, 170)),
}
SILVER_KEY = 71


def load_sheet() -> Image.Image:
    if not PACK.exists():
        raise SystemExit(f"missing pack sheet: {PACK}")
    return Image.open(PACK).convert("RGBA")


def cell(sheet: Image.Image, number: int) -> Image.Image:
    """Crop the 32x32 cell for Raven icon ``number``."""
    if number < 1:
        raise ValueError(f"icon numbers start at 1, got {number}")
    x = ((number - 1) % 16) * 32
    y = ((number - 1) // 16) * 32
    icon = sheet.crop((x, y, x + 32, y + 32))
    if icon.getchannel("A").getbbox() is None:
        raise ValueError(f"fa{number} is empty in the free edition")
    return icon


def colorize(img: Image.Image, shadow: tuple[int, int, int],
             mid: tuple[int, int, int], light: tuple[int, int, int]) -> Image.Image:
    """Recolour a sprite from its luminance while keeping the original alpha."""
    gray = ImageOps.grayscale(img.convert("RGB"))
    out = Image.new("RGBA", img.size)
    src, dst = gray.load(), out.load()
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


def main() -> None:
    ITEMS.mkdir(parents=True, exist_ok=True)
    sheet = load_sheet()
    print("Building Raven Fantasy Icons:")
    for rel, number in ICONS.items():
        save(cell(sheet, number), ROOT / "assets" / "art" / rel)

    silver = cell(sheet, SILVER_KEY)
    for colour, palette in KEY_PALETTES.items():
        save(colorize(silver, *palette), ITEMS / f"key_{colour}.png")
    print("Done.")


if __name__ == "__main__":
    main()
