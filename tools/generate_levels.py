"""Generate the 12 Rock & Brock levels.

Run from the project root:
    python tools/generate_levels.py

The levels are plain .tscn files; this script only builds their tile walls and
places the entities. Re-run it after changing a layout below.
"""
import base64
import json
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVEL_DIR = os.path.join(ROOT, "scenes", "levels")

LORE = [
    "The warden's ledger, page 3: 'The crank was never meant to pass nine. The prisoners found out anyway.'",
    "Scratched into the stone: 'If the rock glows red, let go.'",
    "A torn note: 'They moved the keys again. Check the lower cells.'",
    "A child's drawing of a sun, done in red chalk.",
    "Guard rota, water-stained: 'Third bell. Nobody sleeps.'",
    "A prayer with the god's name scratched out.",
    "Inventory list: twelve picks, four chains, one missing prisoner.",
    "A tally of days, ending in a spiral.",
    "Marginalia: 'The amplifier was not part of the punishment. It was an apology.'",
    "A warning: 'Do not crank past ten unless the room is empty.'",
    "A letter never sent: 'I can hear the furnace at night.'",
    "A floor plan with one room blacked out.",
    "A key tag, blank.",
    "Two words, repeated: 'turn it'.",
    "A confession: 'I fed the machine. It only asked for eleven.'",
    "A note in a child's hand: 'The rock is warm.'",
    "The last page: 'If you are reading this, the door behind you is locked.'",
]


def O(t, x, y, **kw):
    d = {"t": t, "x": x, "y": y}
    d.update(kw)
    return d


def line(x0, y0, x1, y1):
    out = []
    dx = (x1 > x0) - (x1 < x0)
    dy = (y1 > y0) - (y1 < y0)
    x, y = x0, y0
    out.append((x, y))
    while (x, y) != (x1, y1):
        x += dx
        y += dy
        out.append((x, y))
    return out


LEVELS = [
    dict(
        file="01", title="The Cell", rooms=(1, 1), start_dial=1, max_dial=6,
        walls=[(10, y) for y in range(1, 10) if y != 5],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 16, 2),
            O("lever", 7, 2, link_id="a"), O("door", 10, 5, link_id="a"),
            O("enemy", 15, 7, mode=1), O("enemy", 15, 2, mode=1),
            O("note", 3, 2), O("chest", 16, 8, loot=0, amount=8),
            O("collectible", 18, 2, item_id="C01", label="Cracked medallion"),
            O("decor", 1, 1, kind=7), O("decor", 18, 8, kind=2),
        ],
    ),
    dict(
        file="02", title="The Locked Cell", rooms=(1, 1), start_dial=1, max_dial=7,
        walls=[(x, 4) for x in range(1, 19) if x != 9],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 9, 1),
            O("key", 3, 8, key_id="gold"), O("door", 9, 4, key_id="gold"),
            O("enemy", 15, 7, mode=1), O("enemy", 15, 2, mode=1),
            O("turret", 3, 2, mode=1), O("note", 16, 8),
            O("collectible", 1, 8, item_id="C02", label="Bone die"),
            O("decor", 18, 9, kind=3),
        ],
    ),
    dict(
        file="03", title="Two Cells", rooms=(2, 1), start_dial=1, max_dial=8,
        doorways=[(19, 5)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 2),
            O("key", 3, 8, key_id="gold"), O("door", 19, 5, key_id="gold"),
            O("enemy", 15, 7, mode=1), O("enemy", 30, 2, mode=1),
            O("note", 16, 2), O("note", 30, 8), O("chest", 16, 8, loot=4, amount=2),
            O("collectible", 1, 1, item_id="C03", label="Rusty keyring"),
            O("decor", 20, 1, kind=0), O("decor", 38, 9, kind=2),
        ],
    ),
    dict(
        file="04", title="The Workshop", rooms=(1, 1), start_dial=5, max_dial=11,
        walls=[(10, y) for y in range(1, 10) if y != 5],
        objects=[
            O("player", 3, 7), O("boulder", 7, 5), O("exit", 16, 2),
            O("breakable", 10, 5), O("enemy", 15, 7, mode=1), O("enemy", 5, 2, mode=1),
            O("turret", 16, 8, mode=0, direction=(-1, 0)), O("note", 3, 2),
            O("chest", 15, 2, loot=0, amount=5),
            O("collectible", 18, 9, item_id="C04", label="Workshop gear"),
            O("decor", 1, 9, kind=3),
        ],
    ),
    dict(
        file="05", title="Guard Room", rooms=(1, 1), start_dial=1, max_dial=9,
        walls=[(x, 4) for x in range(1, 19) if x != 9] + [(4, 1), (4, 3)],
        objects=[
            O("player", 3, 7), O("boulder", 6, 7), O("exit", 9, 1),
            O("door", 9, 4, link_id="a"), O("lever", 16, 8, link_id="a", hold_time=5.0),
            O("enemy", 12, 7, mode=1), O("turret", 15, 7, mode=1), O("turret", 15, 2, mode=1),
            O("note", 3, 2), O("chest", 16, 2, loot=5, amount=1),
            O("lever", 2, 8, link_id="secret"),
            O("hidden_door", 4, 2, link_id="secret", secret_id="S05", secret_name="Guard's cache"),
            O("secret_cover", 2, 2, secret_id="S05"),
            O("collectible", 2, 1, item_id="C05", label="Warden's seal"),
            O("decor", 1, 2, kind=0), O("decor", 3, 3, kind=2),
        ],
    ),
    dict(
        file="06", title="The Pit", rooms=(1, 1), start_dial=1, max_dial=10,
        walls=[(16, y) for y in range(1, 10) if y != 4],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 18, 2),
            O("key", 2, 2, key_id="gold"), O("door", 16, 4, key_id="gold"),
            O("enemy", 8, 5, mode=1), O("enemy", 12, 5, mode=1),
            O("bishop", 12, 2),
            O("turret", 8, 8, mode=1), O("note", 3, 8), O("chest", 14, 8, loot=0, amount=5),
            O("collectible", 1, 1, item_id="C06", label="Pit token"),
            O("decor", 18, 9, kind=6),
        ],
    ),
    dict(
        file="07", title="Crossroads", rooms=(2, 2), start_dial=1, max_dial=11,
        doorways=[(19, 5), (9, 10), (29, 10)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 19),
            O("key", 3, 2, key_id="gold"), O("key", 30, 2, key_id="red"),
            O("door", 19, 5, key_id="gold"), O("door", 29, 10, key_id="red"),
            O("note", 16, 2), O("note", 36, 2), O("note", 3, 19),
            O("enemy", 15, 7, mode=1), O("enemy", 25, 7, mode=1),
            O("enemy", 15, 19, mode=1), O("enemy", 33, 16, mode=1),
            O("bishop", 33, 2),
            O("chest", 36, 8, loot=5, amount=1), O("chest", 3, 12, loot=4, amount=2),
            O("turret", 33, 19, mode=1),
            O("collectible", 1, 1, item_id="C07", label="Crossroads charm"),
            O("decor", 1, 20, kind=7), O("decor", 38, 20, kind=4),
        ],
    ),
    dict(
        file="08", title="The Cellar", rooms=(2, 2), start_dial=1, max_dial=9,
        doorways=[(19, 5)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 2),
            O("key", 3, 2, key_id="blue"), O("door", 19, 5, key_id="blue"),
            O("note", 16, 8), O("note", 30, 8),
            O("enemy", 15, 7, mode=1), O("enemy", 30, 7, mode=1),
            O("bishop", 30, 2),
            O("turret", 33, 2, mode=1), O("chest", 36, 8, loot=4, amount=2),
            O("lever", 36, 9, link_id="secret"),
            O("hidden_door", 29, 10, link_id="secret", secret_id="S08", secret_name="Smuggler's room"),
            O("collectible", 30, 16, item_id="C08", label="Cellar reliquary"),
            O("chest", 36, 16, loot=0, amount=6),
            O("decor", 24, 15, kind=3), O("decor", 36, 18, kind=5),
        ],
    ),
    dict(
        file="09", title="Antechamber", rooms=(1, 1), start_dial=1, max_dial=11,
        walls=[(x, 5) for x in range(1, 19) if x not in (9, 15)],
        objects=[
            O("player", 3, 7), O("boulder", 6, 7), O("exit", 9, 1),
            O("door", 9, 5, link_id="a"), O("lever", 16, 8, link_id="a", hold_time=6.0),
            O("turret", 3, 2, mode=1), O("turret", 16, 2, mode=1),
            O("enemy", 12, 7, mode=1), O("bishop", 12, 2),
            O("breakable", 15, 5), O("note", 3, 8), O("chest", 14, 8, loot=5, amount=1),
            O("collectible", 1, 9, item_id="C09", label="Antechamber sigil"),
            O("decor", 18, 1, kind=0),
        ],
    ),
    dict(
        file="10", title="The Vault", rooms=(2, 1), start_dial=1, max_dial=10,
        doorways=[(19, 5)],
        walls=[(4, 1), (4, 3), (1, 4), (2, 4), (3, 4)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 2),
            O("key", 3, 8, key_id="green"), O("door", 19, 5, key_id="green"),
            O("note", 16, 2), O("note", 30, 8),
            O("enemy", 15, 7, mode=1), O("enemy", 30, 7, mode=1),
            O("bishop", 30, 2),
            O("turret", 36, 7, mode=1),
            O("chest", 3, 2, loot=3, amount=1), O("chest", 36, 8, loot=5, amount=2),
            O("lever", 2, 7, link_id="secret"),
            O("hidden_door", 4, 2, link_id="secret", secret_id="S10", secret_name="Vault niche"),
            O("secret_cover", 2, 2, secret_id="S10"),
            O("collectible", 2, 1, item_id="C10", label="Gilded cog"),
            O("decor", 1, 2, kind=7), O("decor", 3, 3, kind=4),
        ],
    ),
    dict(
        file="11", title="The Gauntlet", rooms=(1, 1), start_dial=6, max_dial=11,
        walls=[(6, y) for y in range(1, 10) if y != 5] + [(13, y) for y in range(1, 10) if y != 5],
        objects=[
            O("player", 2, 7), O("boulder", 3, 7), O("exit", 18, 2),
            O("breakable", 6, 5), O("breakable", 13, 5),
            O("enemy", 8, 3, mode=1), O("enemy", 8, 7, mode=1),
            O("bishop", 16, 3), O("enemy", 16, 7, mode=1),
            O("turret", 10, 2, mode=1), O("turret", 10, 8, mode=1),
            O("note", 18, 8), O("chest", 2, 2, loot=4, amount=2),
            O("collectible", 1, 1, item_id="C11", label="Gauntlet medal"),
            O("decor", 18, 9, kind=6),
        ],
    ),
    dict(
        file="12", title="The Furnace", rooms=(1, 1), start_dial=3, max_dial=11,
        walls=[(8, 3), (8, 7), (12, 3), (12, 7)],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 16, 1, require_clear=True),
            O("boss", 14, 4, boss_hp=24),
            O("turret", 3, 2, mode=1), O("turret", 16, 8, mode=1),
            O("note", 2, 8),
            O("collectible", 1, 9, item_id="C12", label="Furnace ember"),
            O("decor", 18, 1, kind=5),
        ],
    ),
]

# The gods' PA announcement played when the room starts. Shown as a subtitle by the
# HUD, then faded out. Same table as section 11 of the lore bible.
PA_LINES = {
    "01": ("VEYRA", "Attention, Stone Operator. Your sentence has resumed. Please remain calm."),
    "02": ("VEYRA", "The door is locked for your convenience. Thank you for your patience."),
    "03": ("VEYRA", "Cell 7,203 is marked occupied. We do not know by whom."),
    "04": ("VEYRA", "You are in an unauthorised room. This will not help."),
    "05": ("ORSK", "You have mud on the carpet."),
    "06": ("VEYRA", "The Board has been informed of your progress. The odds are unchanged."),
    "07": ("VEYRA", "Reminder: the summit is not a destination. It is a punishment."),
    "08": ("IXALUNE", "Please do not touch the pipes. They are load-bearing."),
    "09": ("VEYRA", "You are early. Nobody is ever early."),
    "10": ("ORSK", "All of this is property of the Stone. Please return what you are carrying."),
    "11": ("VEYRA", "Final warning. The Gallery is not open to the condemned."),
    "12": ("IXALUNE", "Thank you for visiting the engine. Mind the heat."),
}

# Extra enemies per level. The generator appends these to each level's objects, so the
# difficulty curve can be tuned here without touching the room layouts above.
# attack: 0 none, 1 melee, 2 charge, 3 shoot, 4 mortar. mode: 0 patrol, 1 hunter, 2 ambush, 3 guard.
REINFORCEMENTS = {
    "01": [
        O("enemy", 13, 3),
        O("enemy", 16, 5),
    ],
    "02": [
        O("enemy", 13, 2),
        O("enemy", 5, 2, mode=3),
    ],
    "03": [
        O("enemy", 24, 2),
        O("enemy", 33, 7),
        O("enemy", 28, 9, mode=2),
    ],
    "04": [
        O("enemy", 8, 3, attack=1),
        O("enemy", 14, 6, attack=1),
        O("enemy", 17, 4),
    ],
    "05": [
        O("enemy", 7, 5),
        O("enemy", 13, 3, mode=3, attack=1),
        O("enemy", 17, 6, attack=1),
    ],
    "06": [
        O("enemy", 7, 2),
        O("enemy", 13, 8, attack=1),
        O("enemy", 4, 5, mode=2),
    ],
    "07": [
        O("enemy", 25, 12),
        O("enemy", 22, 4, attack=2),
        O("enemy", 8, 14, mode=3, attack=1),
        O("enemy", 33, 8),
    ],
    "08": [
        O("enemy", 10, 12),
        O("enemy", 25, 2, attack=2),
        O("enemy", 33, 12, mode=2),
        O("enemy", 20, 18, attack=1),
    ],
    "09": [
        O("enemy", 13, 2),
        O("enemy", 16, 6, attack=3),
        O("enemy", 2, 8, mode=2, attack=1),
    ],
    "10": [
        O("enemy", 8, 2, attack=2),
        O("enemy", 24, 5, attack=3),
        O("enemy", 33, 5, mode=3, attack=2),
    ],
    "11": [
        O("enemy", 3, 6, attack=1),
        O("enemy", 9, 4, attack=2),
        O("enemy", 16, 6, attack=3),
    ],
    "12": [
        O("enemy", 2, 5, attack=2),
        O("enemy", 17, 5, attack=3),
        O("enemy", 10, 2, mode=2, attack=1),
    ],
}

# Wall torches: three per room, on the first free spots from this list. They are the light
# sources the darkness overlay uses, so every room needs a few.
TORCH_SPOTS = [(3, 1), (16, 1), (3, 9), (16, 9), (9, 1), (9, 9), (12, 1), (12, 9)]

META = {
    "player": ("PackedScene", "res://scenes/player.tscn", "Player"),
    "boulder": ("PackedScene", "res://scenes/boulder.tscn", "boulder"),
    "exit": ("PackedScene", "res://scenes/exit.tscn", "exit"),
    "door": ("PackedScene", "res://scenes/door.tscn", "door"),
    "lever": ("PackedScene", "res://scenes/lever.tscn", "lever"),
    "enemy": ("PackedScene", "res://scenes/enemy.tscn", "enemy"),
    "bishop": ("PackedScene", "res://scenes/bishop.tscn", "bishop"),
    "turret": ("PackedScene", "res://scenes/turret.tscn", "turret"),
    "chest": ("PackedScene", "res://scenes/chest.tscn", "chest"),
    "key": ("PackedScene", "res://scenes/key_pickup.tscn", "key"),
    "note": ("PackedScene", "res://scenes/lore_note.tscn", "note"),
    "breakable": ("PackedScene", "res://scenes/breakable_wall.tscn", "breakable"),
    "boss": ("PackedScene", "res://scenes/boss.tscn", "boss"),
    "collectible": ("PackedScene", "res://scenes/collectible.tscn", "collectible"),
    "decor": ("PackedScene", "res://scenes/decor.tscn", "decor"),
    "hidden_door": ("PackedScene", "res://scenes/hidden_door.tscn", "hidden_door"),
    "secret_cover": ("PackedScene", "res://scenes/secret_cover.tscn", "secret_cover"),
}


def build_walls(lv, w, h):
    walls = set()
    for x in range(w):
        walls.add((x, 0))
        walls.add((x, h - 1))
    for y in range(h):
        walls.add((0, y))
        walls.add((w - 1, y))
    rx, ry = lv["rooms"]
    for k in range(1, rx):
        bx = k * 20 - 1
        for y in range(h):
            walls.add((bx, y))
    for k in range(1, ry):
        by = k * 11 - 1
        for x in range(w):
            walls.add((x, by))
    for d in lv.get("doorways", []):
        walls.discard(tuple(d))
    for wall in lv.get("walls", []):
        walls.add(tuple(wall))
    for ob in lv["objects"]:
        if ob["t"] in ("door", "breakable", "hidden_door"):
            walls.discard((ob["x"], ob["y"]))
    return walls


def validate(lv, walls, w, h):
    errs = []
    counts = {"player": 0, "boulder": 0, "exit": 0}
    occupied = set()
    for ob in lv["objects"]:
        x, y = ob["x"], ob["y"]
        if not (0 <= x < w and 0 <= y < h):
            errs.append(f"{ob['t']} out of bounds at {x},{y}")
            continue
        if (x, y) in walls:
            errs.append(f"{ob['t']} inside wall at {x},{y}")
        if (x, y) in occupied and ob["t"] not in ("note",):
            errs.append(f"duplicate object at {x},{y}: {ob['t']}")
        occupied.add((x, y))
        if ob["t"] in counts:
            counts[ob["t"]] += 1
    for name, n in counts.items():
        if n != 1:
            errs.append(f"expected exactly one {name}, got {n}")
    keys = [o for o in lv["objects"] if o["t"] == "key"]
    doors = [o for o in lv["objects"] if o["t"] == "door" and "key_id" in o]
    for d in doors:
        if not any(k.get("key_id") == d["key_id"] for k in keys):
            errs.append(f"door {d['key_id']} has no key")
    return errs


def add_torches(lv, walls, w, h):
    """Drop three wall torches into every room, on the first free candidate spots."""
    occupied = {(ob["x"], ob["y"]) for ob in lv["objects"]}
    rx, ry = lv["rooms"]
    for room_y in range(ry):
        for room_x in range(rx):
            ox, oy = room_x * 20, room_y * 11
            placed = 0
            for dx, dy in TORCH_SPOTS:
                if placed >= 3:
                    break
                x, y = ox + dx, oy + dy
                if not (0 <= x < w and 0 <= y < h):
                    continue
                if (x, y) in walls or (x, y) in occupied:
                    continue
                lv["objects"].append(O("decor", x, y, kind=1))
                occupied.add((x, y))
                placed += 1


def tile_data(walls):
    data = bytearray(b"\x00\x00")
    for x, y in sorted(walls, key=lambda p: (p[1], p[0])):
        data += struct.pack("<6H", x, y, 0, 0, 0, 0)
    return base64.b64encode(data).decode()


def node_props(ob):
    t = ob["t"]
    props = []
    if t == "exit" and ob.get("require_clear"):
        props.append("require_clear = true")
    elif t == "door":
        if "key_id" in ob:
            props.append("needs_key = true")
            props.append(f'key_id = "{ob["key_id"]}"')
        else:
            props.append(f'link_id = "{ob.get("link_id", "a")}"')
    elif t == "lever":
        props.append(f'link_id = "{ob.get("link_id", "a")}"')
        if ob.get("hold_time"):
            props.append(f'hold_time = {ob["hold_time"]}')
    elif t == "key":
        props.append(f'key_id = "{ob["key_id"]}"')
    elif t == "note":
        props.append(f'note_id = "{ob["note_id"]}"')
    elif t == "enemy":
        props.append(f'mode = {ob.get("mode", 1)}')
        if ob.get("attack"):
            props.append(f"attack = {ob['attack']}")
        if ob.get("max_hp"):
            props.append(f'max_hp = {ob["max_hp"]}')
        if ob.get("telegraph"):
            props.append(f'telegraph = {ob["telegraph"]}')
        if ob.get("drops_key"):
            props.append(f'drops_key = "{ob["drops_key"]}"')
    elif t == "turret":
        props.append(f'mode = {ob.get("mode", 1)}')
        if "direction" in ob:
            d = ob["direction"]
            props.append(f"direction = Vector2({d[0]}, {d[1]})")
    elif t == "chest":
        props.append(f'loot = {ob.get("loot", 0)}')
        props.append(f'amount = {ob.get("amount", 2)}')
    elif t == "boss":
        if ob.get("boss_hp"):
            props.append(f'boss_hp = {ob["boss_hp"]}')
    elif t == "collectible":
        props.append(f'item_id = "{ob["item_id"]}"')
        props.append("label = " + json.dumps(ob.get("label", "Relic")))
    elif t == "decor":
        props.append(f'kind = {ob.get("kind", 0)}')
        if ob.get("flip"):
            props.append("flip = true")
    elif t == "hidden_door":
        props.append(f'link_id = "{ob.get("link_id", "secret")}"')
        props.append(f'secret_id = "{ob["secret_id"]}"')
        props.append("secret_name = " + json.dumps(ob.get("secret_name", "Hidden chamber")))
    elif t == "secret_cover":
        props.append(f'secret_id = "{ob["secret_id"]}"')
        props.append("size_tiles = Vector2i(3, 3)")
    return props


def write_level(lv, note_index):
    w = lv["rooms"][0] * 20
    h = lv["rooms"][1] * 11
    if not lv.get("_prepared"):
        lv["objects"].extend(REINFORCEMENTS.get(lv["file"], []))
        lv["_prepared"] = True
    walls = build_walls(lv, w, h)
    if not lv.get("_torched"):
        add_torches(lv, walls, w, h)
        lv["_torched"] = True
    errs = validate(lv, walls, w, h)
    if errs:
        raise SystemExit(f"level {lv['file']} invalid:\n  " + "\n  ".join(errs))

    for ob in lv["objects"]:
        if ob["t"] == "note":
            ob["note_id"] = f"L{lv['file']}N{note_index}"
            lore_path = os.path.join(ROOT, "lore", f"{ob['note_id']}.txt")
            os.makedirs(os.path.dirname(lore_path), exist_ok=True)
            if not os.path.exists(lore_path):
                with open(lore_path, "w", encoding="utf-8", newline="\n") as fh:
                    fh.write(LORE[(note_index - 1) % len(LORE)] + "\n")
            note_index += 1

    used = {"level", "tiles", "camera"}
    for ob in lv["objects"]:
        used.add(ob["t"])
    ext_order = sorted(used)   # sorted: the same level always generates byte-identically
    ext_id = {name: f"{i}_{name}" for i, name in enumerate(ext_order)}
    ext_lines = []
    for name in ext_order:
        if name == "level":
            typ, path = "Script", "res://scripts/level.gd"
        elif name == "tiles":
            typ, path = "TileSet", "res://scenes/levels/tileset.tres"
        elif name == "camera":
            typ, path = "Script", "res://scripts/camera_rig.gd"
        else:
            typ, path, _ = META[name]
        ext_lines.append(f'[ext_resource type="{typ}" path="{path}" id="{ext_id[name]}"]')

    counters = {}
    node_lines = []
    for ob in lv["objects"]:
        t = ob["t"]
        if t == "player":
            name = "Player"
        else:
            counters[t] = counters.get(t, 0) + 1
            n = counters[t]
            base = META[t][2]
            name = base if n == 1 else f"{base}{n}"
        x, y = ob["x"], ob["y"]
        node_lines.append(f'[node name="{name}" parent="." instance=ExtResource("{ext_id[t]}")]')
        node_lines.append(f"position = Vector2({(x + 0.5) * 32:.1f}, {(y + 0.5) * 32:.1f})")
        node_lines.extend(node_props(ob))
        node_lines.append("")

    header = [
        f"[gd_scene load_steps={len(ext_order) + 2} format=3]",
        "",
        *ext_lines,
        "",
        '[node name="Level" type="Node2D"]',
        f'script = ExtResource("{ext_id["level"]}")',
        f"room_title = {json.dumps(lv['title'])}",
        f"start_dial = {lv['start_dial']}",
        f"max_dial = {lv['max_dial']}",
    ]
    speaker, pa_line = PA_LINES.get(lv["file"], ("", ""))
    if pa_line:
        header.append(f"pa_speaker = {json.dumps(speaker)}")
        header.append(f"pa_line = {json.dumps(pa_line)}")
    header += [
        "",
        '[node name="Walls" type="TileMapLayer" parent="."]',
        f'tile_map_data = PackedByteArray("{tile_data(walls)}")',
        f'tile_set = ExtResource("{ext_id["tiles"]}")',
        "",
        '[node name="Camera2D" type="Camera2D" parent="."]',
        "position = Vector2(320, 180)",
        f'script = ExtResource("{ext_id["camera"]}")',
        "",
    ]
    text = "\n".join(header + node_lines)
    path = os.path.join(LEVEL_DIR, f"level_{lv['file']}.tscn")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    return note_index


def main():
    os.makedirs(LEVEL_DIR, exist_ok=True)
    note_index = 1
    for lv in LEVELS:
        note_index = write_level(lv, note_index)
    print(f"generated {len(LEVELS)} levels, {note_index - 1} lore notes")


if __name__ == "__main__":
    main()
