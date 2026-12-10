"""Print an ASCII map of every generated level, for hand-placing objects.

    python tools/preview_levels.py            # all levels
    python tools/preview_levels.py 05         # one level

Walls are '#', floor is '.', objects are their type initial (upper case when several
objects share a tile).  Free floor tiles are listed per room so new enemies, torches and
chests can be dropped in without tripping the generator's validation.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from generate_levels import LEVELS, build_walls  # noqa: E402

MARK = {
    "player": "P",
    "boulder": "B",
    "exit": "X",
    "door": "D",
    "lever": "V",
    "enemy": "e",
    "elite": "E",
    "bishop": "b",
    "turret": "t",
    "chest": "c",
    "key": "k",
    "note": "n",
    "breakable": "w",
    "boss": "Z",
    "collectible": "o",
    "accessory": "a",
    "decor": "d",
    "hidden_door": "H",
    "secret_cover": "s",
    "plate": "p",
    "water": "~",
    "vendor": "$",
}


def show(lv):
    w = lv["rooms"][0] * 20
    h = lv["rooms"][1] * 11
    walls = build_walls(lv, w, h)
    grid = [["#" if (x, y) in walls else "." for x in range(w)] for y in range(h)]
    taken = {}
    for ob in lv["objects"]:
        x, y = ob["x"], ob["y"]
        mark = MARK.get(ob["t"], "?")
        if ob["t"] in ("note", "decor"):
            mark = mark  # last one wins, decorative only
        taken[(x, y)] = ob["t"]
        if 0 <= x < w and 0 <= y < h:
            grid[y][x] = mark

    print(f"\n=== level_{lv['file']}  {lv['title']}  "
          f"({w}x{h}, start dial {lv['start_dial']}, cap {lv['max_dial']}) ===")
    for y, row in enumerate(grid):
        print(f"{y:2d} " + "".join(row))
    free = [(x, y) for y in range(h) for x in range(w)
            if grid[y][x] == "." and (x, y) not in taken]
    print(f"free floor tiles: {len(free)}")
    print("  " + ", ".join(f"{x},{y}" for x, y in free))


def main():
    wanted = sys.argv[1:]
    for lv in LEVELS:
        if wanted and lv["file"] not in wanted:
            continue
        show(lv)


if __name__ == "__main__":
    main()
