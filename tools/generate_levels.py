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
        walls=[(10, y) for y in range(1, 10) if y not in (5, 8)],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 16, 2),
            O("lever", 7, 2, link_id="a"), O("door", 10, 5, link_id="a"),
            O("breakable", 10, 8),
            O("enemy", 15, 7, mode=1), O("enemy", 15, 2, mode=1),
            O("enemy", 13, 3, mode=1),
            O("note", 3, 2), O("chest", 16, 8, loot=0, amount=8),
            O("decor", 1, 1, kind=2), O("decor", 18, 8, kind=2),
            O("decor", 8, 0, kind=0, wall=True),
            O("decor", 18, 10, kind=0, wall=True),
        ],
    ),
    dict(
        file="02", title="The Locked Cell", rooms=(1, 1), start_dial=1, max_dial=7,
        walls=[(x, 4) for x in range(1, 19) if x != 9]
               + [(4, 1), (4, 2), (4, 3), (1, 3), (2, 3), (3, 3)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 16, 2),
            O("key", 3, 8, key_id="gold"), O("door", 9, 4, key_id="gold"),
            # The first secret: pull the low lever, then enter the wall hole at (4,2).
            O("lever", 2, 8, link_id="secret2"),
            O("hidden_door", 4, 2, link_id="secret2", secret_id="S02",
              secret_name="The warden's hole"),
            O("secret_cover", 2, 2, secret_id="S02"),
            O("collectible", 2, 1, item_id="R01", label="Emberglass Eye"),
            O("enemy", 15, 7, mode=1), O("enemy", 15, 2, mode=1),
            O("enemy", 13, 2, mode=3),
            O("note", 16, 8), O("chest", 13, 8, loot=4, amount=2),
            O("decor", 18, 9, kind=3),
        ],
    ),
    dict(
        file="03", title="Two Cells", rooms=(2, 1), start_dial=1, max_dial=8,
        doorways=[(19, 5)],
        walls=[(30, y) for y in range(1, 10) if y != 8]
               + [(34, 1), (34, 2), (35, 3), (36, 3), (37, 3)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 8),
            # Timed gate: pull the lever, then drag the rock through before it shuts.
            # A second, permanent return door on the far side means crossing early can
            # never strand the player away from the other room's hostiles.
            O("lever", 18, 8, link_id="gate3", hold_time=5.5),
            O("door", 19, 5, link_id="gate3"),
            O("door", 19, 6, link_id="return3"),
            O("lever", 20, 6, link_id="return3"),
            O("key", 22, 2, key_id="gold"), O("door", 30, 8, key_id="gold"),
            O("lever", 21, 8, link_id="secret3"),
            O("hidden_door", 34, 1, link_id="secret3", secret_id="S03",
              secret_name="The high cell"),
            O("secret_cover", 36, 2, secret_id="S03"),
            O("accessory", 36, 1, accessory_id="ring_ram"),
            O("enemy", 15, 7, mode=1), O("enemy", 25, 2, mode=1),
            O("enemy", 33, 7, mode=1), O("turret", 25, 8, mode=1),
            O("note", 16, 2), O("note", 28, 2),
            O("chest", 24, 8, loot=4, amount=2),
            O("decor", 20, 1, kind=0), O("decor", 38, 9, kind=2),
            O("decor", 24, 10, kind=0, wall=True),
        ],
    ),
    dict(
        file="04", title="The Workshop", rooms=(1, 1), start_dial=5, max_dial=11,
        walls=[(10, y) for y in range(1, 10) if y != 5]
               + [(16, y) for y in range(1, 10) if y != 4]
               + [(3, 1), (3, 2), (3, 3), (1, 3), (2, 3)],
        objects=[
            O("player", 5, 7), O("boulder", 7, 5), O("exit", 18, 8),
            O("breakable", 10, 5),
            O("breakable", 16, 4),
            # The plate opens the hidden workshop strongbox.
            O("plate", 4, 4, link_id="vault4"),
            O("hidden_door", 3, 1, link_id="vault4", secret_id="S04",
              secret_name="The sealed workshop"),
            O("secret_cover", 2, 2, secret_id="S04"),
            O("collectible", 1, 1, item_id="R02", label="Warden's Nail"),
            O("enemy", 14, 7, mode=1), O("enemy", 5, 2, mode=1),
            O("turret", 17, 2, mode=0, direction=(-1, 0)),
            O("note", 8, 8), O("chest", 17, 8, loot=0, amount=5),
            O("decor", 1, 9, kind=3),
        ],
    ),
    dict(
        file="05", title="Guard Room", rooms=(1, 1), start_dial=1, max_dial=9,
        walls=[(x, 4) for x in range(1, 19) if x != 9]
               + [(4, 1), (4, 2), (4, 3), (1, 3), (2, 3), (3, 3)]
               + [(12, 1), (12, 3)],
        objects=[
            O("player", 3, 7), O("boulder", 6, 7), O("exit", 9, 1),
            O("lever", 16, 8, link_id="gate5", hold_time=5.5),
            O("door", 9, 4, link_id="gate5"),
            # Permanent return door on the far side, so early crossings are never a trap.
            O("door", 8, 4, link_id="return5"),
            O("lever", 8, 3, link_id="return5"),
            # Optional: drag the rock through the timed gate onto the high plate.
            O("plate", 10, 2, link_id="secret5"),
            O("hidden_door", 4, 2, link_id="secret5", secret_id="S05",
              secret_name="Guard's cache"),
            O("secret_cover", 2, 2, secret_id="S05"),
            O("collectible", 2, 1, item_id="R03", label="Pale Root"),
            O("enemy", 12, 7, mode=1), O("turret", 15, 7, mode=1),
            O("turret", 15, 2, mode=1),
            O("elite", 17, 6, max_hp=20, attack=1),
            O("note", 3, 8), O("chest", 16, 2, loot=5, amount=1),
            O("decor", 1, 2, kind=0), O("decor", 3, 6, kind=2),
        ],
    ),
    dict(
        file="06", title="The Pit", rooms=(1, 1), start_dial=1, max_dial=10,
        walls=[(16, y) for y in range(1, 10) if y not in (4, 8)],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 18, 2),
            O("key", 2, 2, key_id="gold"), O("door", 16, 4, key_id="gold"),
            O("breakable", 16, 8),
            O("enemy", 8, 5, mode=1), O("enemy", 12, 5, mode=1),
            O("enemy", 18, 6, mode=1), O("bishop", 12, 2),
            O("turret", 8, 8, mode=1), O("note", 3, 8),
            O("chest", 14, 8, loot=0, amount=5),
            # Water island: bridge (2,9) with Rock Jr. to reach the necklace.
            O("water", 1, 8), O("water", 2, 8), O("water", 2, 9),
            O("accessory", 1, 9, accessory_id="neck_deep"),
            O("decor", 18, 9, kind=0),
        ],
    ),
    dict(
        file="07", title="Crossroads", rooms=(2, 2), start_dial=1, max_dial=11,
        doorways=[(19, 5), (9, 10), (29, 10)],
        walls=[(1, 13), (2, 13), (3, 13), (4, 11), (4, 12),
               (8, 1), (8, 2), (8, 3), (8, 7), (8, 8), (8, 9),
               (32, 1), (32, 2), (32, 3), (32, 7), (32, 8), (32, 9),
               (22, 13), (22, 14), (22, 15)],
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
            # Debtor's cell: leave the boulder on the plate to hold the hidden door.
            O("plate", 9, 12, link_id="vault7"),
            O("hidden_door", 2, 13, link_id="vault7", secret_id="S07",
              secret_name="Debtor's cell"),
            O("secret_cover", 2, 12, secret_id="S07"),
            O("collectible", 2, 11, item_id="R04", label="Sable Pearl"),
            O("chest", 1, 12, loot=6, amount=1),
            O("decor", 1, 20, kind=2), O("decor", 38, 20, kind=4),
        ],
    ),
    dict(
        file="08", title="The Cellar", rooms=(2, 2), start_dial=1, max_dial=9,
        doorways=[(19, 5)],
        walls=[(23, 16), (23, 17), (23, 18),
               (20, 15), (21, 15), (22, 15), (23, 15),
               (20, 19), (21, 19), (22, 19), (23, 19)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 36, 2),
            O("key", 3, 2, key_id="blue"), O("door", 19, 5, key_id="blue"),
            O("note", 16, 8), O("note", 30, 8),
            O("enemy", 15, 7, mode=1), O("enemy", 30, 7, mode=1),
            O("enemy", 25, 7, mode=1),
            O("bishop", 30, 2),
            O("turret", 33, 2, mode=1), O("chest", 36, 8, loot=4, amount=2),
            O("lever", 36, 9, link_id="secret8"),
            O("hidden_door", 29, 10, link_id="secret8", secret_id="S08",
              secret_name="Smuggler's room"),
            O("vendor", 34, 15, vendor_name="The Smuggler"),
            O("collectible", 30, 16, item_id="R05", label="Ash Crown"),
            # Bone key sold by the smuggler opens this strongbox in his own room.
            O("hidden_door", 23, 17, needs_key=True, key_id="bone",
              secret_id="S08B", secret_name="The smuggler's strongbox"),
            O("secret_cover", 21, 17, secret_id="S08B"),
            O("accessory", 21, 16, accessory_id="ring_echo"),
            O("chest", 36, 16, loot=6, amount=1),
            O("decor", 24, 15, kind=3), O("decor", 36, 18, kind=0),
        ],
    ),
    dict(
        file="09", title="Antechamber", rooms=(2, 1), start_dial=1, max_dial=11,
        doorways=[(19, 5)],
        walls=[(4, 1), (4, 2), (4, 3), (1, 3), (2, 3), (3, 3),
               (26, 1), (26, 2), (26, 3), (26, 4), (26, 6), (26, 7), (26, 8), (26, 9),
               (32, 1), (32, 2), (33, 3), (34, 3), (35, 3), (36, 1), (36, 2),
               (32, 7), (32, 8), (32, 9), (33, 6), (34, 6), (35, 6), (36, 6), (37, 6),
               (38, 7), (38, 8), (38, 9)],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 38, 2),
            # Main path: leave the boulder on the plate to hold the gate across the rooms.
            O("plate", 8, 8, link_id="gate9"),
            O("door", 19, 5, link_id="gate9"),
            O("lever", 2, 8, link_id="relic9"),
            O("hidden_door", 4, 2, link_id="relic9", secret_id="S09",
              secret_name="The flooded reliquary"),
            O("secret_cover", 2, 2, secret_id="S09"),
            O("collectible", 1, 1, item_id="R06", label="Moon Dial"),
            O("water", 26, 5),
            # Silver key (bought in the Cellar) opens the ember necklace vault.
            O("hidden_door", 32, 1, needs_key=True, key_id="silver",
              secret_id="S09B", secret_name="The silver vault"),
            O("secret_cover", 34, 2, secret_id="S09B"),
            O("accessory", 34, 1, accessory_id="neck_ember"),
            # A hidden subordinate keeps the late-run coin economy alive.
            O("lever", 22, 2, link_id="sub9"),
            O("hidden_door", 32, 8, link_id="sub9", secret_id="S09C",
              secret_name="The fence's nook"),
            O("secret_cover", 34, 7, secret_id="S09C"),
            O("secret_cover", 37, 8, secret_id="S09C"),
            O("secret_cover", 34, 9, secret_id="S09C"),
            O("vendor", 35, 8, vendor_name="The Fence", subordinate=True),
            O("enemy", 10, 2, mode=1), O("enemy", 22, 7, mode=1),
            O("elite", 30, 2, max_hp=36, attack=1),
            O("turret", 29, 5, mode=1),
            O("note", 16, 2),
            O("chest", 36, 9, loot=6, amount=1),
            O("decor", 18, 1, kind=0),
        ],
    ),
    dict(
        file="10", title="The Vault", rooms=(2, 1), start_dial=1, max_dial=10,
        doorways=[(19, 5)],
        walls=[(23, 7), (23, 8), (23, 9),
               (20, 6), (21, 6), (22, 6), (23, 6),
               (32, 1), (32, 2), (33, 3), (34, 3), (35, 3), (36, 1), (36, 2),
               (32, 7), (32, 8), (32, 9), (33, 6), (34, 6), (35, 6), (36, 6), (37, 6),
               (38, 7), (38, 8), (38, 9)],
        objects=[
            O("player", 4, 7), O("boulder", 7, 7), O("exit", 38, 2),
            O("key", 3, 8, key_id="green"), O("door", 19, 5, key_id="green"),
            O("note", 16, 2), O("note", 30, 8),
            O("enemy", 15, 7, mode=1), O("enemy", 30, 7, mode=1),
            O("elite", 33, 5, max_hp=40, mode=3, attack=2),
            O("bishop", 30, 2),
            O("turret", 36, 4, mode=1),
            O("chest", 3, 2, loot=4, amount=2), O("chest", 34, 8, loot=5, amount=2),
            # Strongroom held open by the boulder.
            O("plate", 26, 8, link_id="vault10"),
            O("hidden_door", 23, 8, link_id="vault10", secret_id="S10",
              secret_name="The sealed strongroom"),
            O("collectible", 21, 9, item_id="R07", label="Grave Ward"),
            O("chest", 20, 7, loot=6, amount=1),
            # Ember key vault.
            O("hidden_door", 32, 2, needs_key=True, key_id="ember",
              secret_id="S10B", secret_name="The ember vault"),
            O("secret_cover", 34, 2, secret_id="S10B"),
            O("accessory", 34, 1, accessory_id="ring_ward"),
            # Hidden subordinate in the lower vault.
            O("lever", 24, 2, link_id="sub10"),
            O("hidden_door", 32, 8, link_id="sub10", secret_id="S10C",
              secret_name="The quartermaster's nook"),
            O("secret_cover", 34, 7, secret_id="S10C"),
            O("secret_cover", 37, 8, secret_id="S10C"),
            O("secret_cover", 34, 9, secret_id="S10C"),
            O("vendor", 36, 8, vendor_name="The Quartermaster", subordinate=True),
            O("decor", 1, 2, kind=2), O("decor", 3, 3, kind=4),
        ],
    ),
    dict(
        file="11", title="The Gauntlet", rooms=(1, 1), start_dial=6, max_dial=11,
        walls=[(6, y) for y in range(1, 10) if y != 5]
               + [(13, y) for y in range(1, 10) if y != 5]
               + [(x, 7) for x in range(14, 19)]
               + [(10, 1), (10, 2), (7, 3), (8, 3), (9, 3), (10, 3)],
        objects=[
            O("player", 2, 7), O("boulder", 3, 7), O("exit", 18, 2),
            O("breakable", 6, 5), O("breakable", 13, 5),
            O("key", 11, 6, key_id="blue"), O("door", 16, 7, key_id="blue"),
            O("enemy", 8, 4, mode=1), O("enemy", 8, 7, mode=1),
            O("bishop", 16, 3), O("enemy", 17, 6, mode=1),
            O("turret", 11, 2, mode=1), O("turret", 12, 8, mode=1),
            # The gauntlet's reliquary: boulder plate holds the hidden door open.
            O("plate", 10, 8, link_id="vault11"),
            O("hidden_door", 10, 1, link_id="vault11", secret_id="S11",
              secret_name="The gauntlet reliquary"),
            O("secret_cover", 8, 2, secret_id="S11"),
            O("collectible", 7, 1, item_id="R08", label="Titan's Heart"),
            O("accessory", 9, 1, accessory_id="neck_vigil"),
            O("note", 18, 8), O("chest", 2, 2, loot=4, amount=2),
            O("chest", 17, 9, loot=6, amount=1),
            O("chest", 14, 8, loot=5, amount=1),
            O("decor", 18, 9, kind=0),
        ],
    ),
    dict(
        file="12", title="The Furnace", rooms=(1, 1), start_dial=3, max_dial=11,
        walls=[(8, 3), (8, 7), (12, 3), (12, 7),
               (3, 1), (3, 2), (3, 3), (1, 3), (2, 3)],
        objects=[
            O("player", 3, 7), O("boulder", 5, 7), O("exit", 16, 1, require_clear=True),
            O("boss", 14, 4, boss_hp=60),
            O("turret", 4, 1, mode=1), O("turret", 16, 8, mode=1),
            O("note", 3, 8),
            # The last hidden subordinate, behind the furnace's wall.
            O("lever", 2, 8, link_id="final12"),
            O("hidden_door", 3, 2, link_id="final12", secret_id="S12",
              secret_name="The quartermaster's last stop"),
            O("secret_cover", 2, 2, secret_id="S12"),
            O("vendor", 1, 2, vendor_name="The Quartermaster's Girl", subordinate=True),
            O("chest", 1, 1, loot=6, amount=1),
            O("decor", 18, 1, kind=0),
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
# Normal enemies are melee-only: attack 0 none, 1 melee, 2 charge.
# `elite` uses the same scene with elite=true and a larger max_hp.
# mode: 0 patrol, 1 hunter, 2 ambush, 3 guard.
REINFORCEMENTS = {}

# Wall torches: three per room, on the first free spots from this list. They are the light
# sources the darkness overlay uses, so every room needs a few. They are generated as
# wall-mounted decor so they snap onto the wall face above/below them.
TORCH_SPOTS = [(3, 1), (16, 1), (3, 9), (16, 9), (9, 1), (9, 9), (12, 1), (12, 9)]

# Decor kinds that hang on a wall by default: shield and torch.
WALL_KINDS = {0, 1}

META = {
    "player": ("PackedScene", "res://scenes/player.tscn", "Player"),
    "boulder": ("PackedScene", "res://scenes/boulder.tscn", "boulder"),
    "exit": ("PackedScene", "res://scenes/exit.tscn", "exit"),
    "door": ("PackedScene", "res://scenes/door.tscn", "door"),
    "lever": ("PackedScene", "res://scenes/lever.tscn", "lever"),
    "enemy": ("PackedScene", "res://scenes/enemy.tscn", "enemy"),
    "elite": ("PackedScene", "res://scenes/enemy.tscn", "elite"),
    "bishop": ("PackedScene", "res://scenes/bishop.tscn", "bishop"),
    "turret": ("PackedScene", "res://scenes/turret.tscn", "turret"),
    "chest": ("PackedScene", "res://scenes/chest.tscn", "chest"),
    "key": ("PackedScene", "res://scenes/key_pickup.tscn", "key"),
    "note": ("PackedScene", "res://scenes/lore_note.tscn", "note"),
    "breakable": ("PackedScene", "res://scenes/breakable_wall.tscn", "breakable"),
    "boss": ("PackedScene", "res://scenes/boss.tscn", "boss"),
    "collectible": ("PackedScene", "res://scenes/collectible.tscn", "collectible"),
    "accessory": ("PackedScene", "res://scenes/accessory.tscn", "accessory"),
    "decor": ("PackedScene", "res://scenes/decor.tscn", "decor"),
    "hidden_door": ("PackedScene", "res://scenes/hidden_door.tscn", "hidden_door"),
    "secret_cover": ("PackedScene", "res://scenes/secret_cover.tscn", "secret_cover"),
    "plate": ("PackedScene", "res://scenes/pressure_plate.tscn", "plate"),
    "water": ("PackedScene", "res://scenes/water.tscn", "water"),
    "vendor": ("PackedScene", "res://scenes/vendor.tscn", "vendor"),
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
        if (x, y) in walls and not (ob["t"] == "decor" and ob.get("wall")):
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
    # Never light a secret pocket from the inside: the darkness overlay ignores walls,
    # so a torch behind a secret cover would give the hiding place away.
    covered = set()
    for ob in lv["objects"]:
        if ob["t"] != "secret_cover":
            continue
        cx, cy = ob["x"], ob["y"]
        for dx in range(-1, 2):
            for dy in range(-1, 2):
                covered.add((cx + dx, cy + dy))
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
                if (x, y) in walls or (x, y) in occupied or (x, y) in covered:
                    continue
                lv["objects"].append(O("decor", x, y, kind=1, wall=True))
                occupied.add((x, y))
                placed += 1


# Free CraftPix dungeon-pack dressing. The pack's wall faces and floor are not used
# (the walls use another projection and the game keeps its original checkerboard).
# Solid props are crates, barrels, pots and clay pots. They are only placed against a wall
# and never beside a door, lever, plate, chest, secret or the player/boulder.
# Gold piles and rubble are floor dressing and stay walk-through.
PACK_SOLID_PROPS = [5, 6, 7, 3]
PACK_FLOOR_PROPS = [8]
WALL_EDGE_SPOTS = [
    (1, 1), (18, 1), (1, 9), (18, 9),
    (1, 5), (18, 5),
    (5, 1), (14, 1), (5, 9), (14, 9),
]
FLOOR_SPOTS = [
    (8, 2), (11, 2), (8, 8), (11, 8),
    (6, 3), (13, 3), (6, 7), (13, 7),
]
KEY_ADJACENT_TYPES = {
    "player", "boulder", "exit", "door", "breakable", "hidden_door",
    "secret_cover", "plate", "lever", "chest", "key", "collectible",
    "accessory", "vendor", "boss", "note", "water",
}


def add_pack_dressing(lv, walls, w, h):
    """Scatter a few pack props in every room, deterministically and safely."""
    occupied = {(ob["x"], ob["y"]) for ob in lv["objects"]}
    blocked = set()
    for ob in lv["objects"]:
        if ob["t"] not in KEY_ADJACENT_TYPES:
            continue
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                blocked.add((ob["x"] + dx, ob["y"] + dy))

    def free(x, y):
        return (0 <= x < w and 0 <= y < h and (x, y) not in walls
                and (x, y) not in occupied)

    def near_wall(x, y):
        return any((x + dx, y + dy) in walls for dx, dy in
                   ((1, 0), (-1, 0), (0, 1), (0, -1)))

    rx, ry = lv["rooms"]
    level_hash = sum(ord(c) for c in lv["file"])
    for room_y in range(ry):
        for room_x in range(rx):
            ox, oy = room_x * 20, room_y * 11
            room_index = room_y * rx + room_x

            # Two solid props, always against a wall and away from anything interactive.
            for i in range(2):
                kind = PACK_SOLID_PROPS[(level_hash + room_index + i) % len(PACK_SOLID_PROPS)]
                for j in range(len(WALL_EDGE_SPOTS)):
                    dx, dy = WALL_EDGE_SPOTS[(room_index * 2 + i + j) % len(WALL_EDGE_SPOTS)]
                    x, y = ox + dx, oy + dy
                    if not free(x, y) or not near_wall(x, y) or (x, y) in blocked:
                        continue
                    lv["objects"].append(O("decor", x, y, kind=kind))
                    occupied.add((x, y))
                    break

            # One non-colliding floor prop in the open part of the room.
            for i in range(1):
                kind = PACK_FLOOR_PROPS[(level_hash + room_index * 2 + i) % len(PACK_FLOOR_PROPS)]
                for j in range(len(FLOOR_SPOTS)):
                    dx, dy = FLOOR_SPOTS[(room_index * 2 + i + j) % len(FLOOR_SPOTS)]
                    x, y = ox + dx, oy + dy
                    if not free(x, y):
                        continue
                    lv["objects"].append(O("decor", x, y, kind=kind))
                    occupied.add((x, y))
                    break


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
    elif t in ("enemy", "elite"):
        if t == "elite":
            props.append("elite = true")
        props.append(f'mode = {ob.get("mode", 1)}')
        if t == "elite":
            props.append(f'attack = {ob.get("attack", 1)}')   # elites default to melee
        elif ob.get("attack"):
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
    elif t == "accessory":
        props.append(f'accessory_id = "{ob["accessory_id"]}"')
    elif t == "decor":
        props.append(f'kind = {ob.get("kind", 0)}')
        if ob.get("flip"):
            props.append("flip = true")
        if ob.get("wall"):
            props.append("wall_mounted = true")
        if ob.get("wall_side"):
            props.append(f'wall_side = {ob["wall_side"]}')
    elif t == "hidden_door":
        props.append(f'link_id = "{ob.get("link_id", "secret")}"')
        props.append(f'secret_id = "{ob["secret_id"]}"')
        props.append("secret_name = " + json.dumps(ob.get("secret_name", "Hidden chamber")))
        if ob.get("needs_key"):
            props.append("needs_key = true")
            props.append(f'key_id = "{ob.get("key_id", "bone")}"')
    elif t == "secret_cover":
        props.append(f'secret_id = "{ob["secret_id"]}"')
        props.append("size_tiles = Vector2i(3, 3)")
    elif t == "plate":
        props.append(f'link_id = "{ob.get("link_id", "a")}"')
        if not ob.get("boulder_only", True):
            props.append("boulder_only = false")
    return props


def write_level(lv, note_index):
    w = lv["rooms"][0] * 20
    h = lv["rooms"][1] * 11
    if not lv.get("_prepared"):
        lv["objects"].extend(REINFORCEMENTS.get(lv["file"], []))
        lv["_prepared"] = True
    # Wall-friendly props snap to the nearest wall face unless the designer opts out.
    for ob in lv["objects"]:
        if ob["t"] == "decor" and ob.get("kind", 0) in WALL_KINDS:
            ob.setdefault("wall", True)
    walls = build_walls(lv, w, h)
    if not lv.get("_torched"):
        add_torches(lv, walls, w, h)
        lv["_torched"] = True
    if not lv.get("_dressed"):
        add_pack_dressing(lv, walls, w, h)
        lv["_dressed"] = True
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
        "z_index = -2",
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
