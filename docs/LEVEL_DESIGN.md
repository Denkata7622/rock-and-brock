# Level design guide

## Quick workflow

1. Open `tools/generate_levels.py`.
2. Edit a level entry (`LEVELS` near the top).
3. Run:
   ```bash
   python tools/generate_levels.py
   ```
4. Open the project in Godot and run any `scenes/levels/level_XX.tscn` with F6, or play from the menu.

The generator writes the `.tscn` files and validates that objects are on the floor. Existing
`lore/*.txt` files are never overwritten.

## Layout rules

- A room is **20 × 11 tiles** (640 × 352 px). The 800 × 450 game viewport shows it in the
  top-left map area; the right sidebar and bottom strip are the HUD, outside the room.
- Levels are a grid of equal rooms: `rooms=(2,2)` gives a 40 × 22 tile map.
- Internal room boundaries are added automatically. Add `doorways=[(x,y)]` to cut a doorway.
- `walls=[(x,y), ...]` adds extra interior wall tiles.
- Doors, breakables, and hidden doors automatically remove the wall tile underneath them.

## Object cheatsheet

Inside a level's `objects=[...]`, use `O(type, x, y, **properties)`:

| Type | Useful properties |
|---|---|
| `player` | one per level |
| `boulder` | one per level |
| `exit` | every exit is sealed until all enemies are dead (enforced by `GameState.next_level()`) |
| `door` | `link_id="a"` (lever) or `key_id="gold"/"red"/"blue"/"green"` |
| `lever` | `link_id`, `hold_time` |
| `plate` | `link_id`; boulder-weighted by default, `boulder_only=False` lets the player press it |
| `water` | deep-water tile: blocks the player and enemies, boulder can cross; floating Rock Jr. bridges one tile |
| `vendor` | the smuggler (one tile); walk into him to open Buy/Sell/Barter |
| `key` | `key_id` |
| `note` | ID and text are generated into `lore/` |
| `collectible` | `item_id`, `label` |
| `decor` | `kind=0..9` (see below), `flip=True`, `wall=True`, `wall_side=0..4` |
| `enemy` | `mode` (0 patrol, 1 hunter, 2 ambush, 3 guard), `attack` (0 none, 1 melee, 2 charge), `max_hp`, `telegraph` |
| `elite` | same as `enemy` plus `max_hp=14..48`; gold aura and larger sprite |
| `bishop` | stationary diagonal sniper (special ranged threat) |
| `turret` | `mode`, `direction` for fixed turrets |
| `chest` | `loot` (0 stamina, 1 heal, 2 key, 3 max HP, 4 bandage, 5 stamina flask, 6 secret cache), `amount` |
| `breakable` | cracked wall the boulder smashes |
| `hidden_door` | `link_id`, `secret_id`, `secret_name`; add `needs_key=True, key_id="bone"/"silver"/"ember"` for a smuggler-key secret |
| `secret_cover` | `secret_id`; hides a secret alcove with wall tiles |
| `accessory` | `accessory_id` for a necklace/ring (see `GameState.ACCESSORY_DEFS`) |
| `boss` | `boss_hp` |

The `vendor` is best placed inside a secret room or safe pocket; he fills one solid tile, so
leave at least one adjacent floor tile for the player to walk in from. Enemy loot and XP are
handled globally by `enemy.gd`/`GameState`, so new enemy placements automatically drop coins,
random material items and XP. Every exit is gated on `GameState.enemies_remaining()`, so do
not place enemies inside unreachable sealed pockets unless the room also provides the lever,
plate or key that opens them.

## Dial and stamina

- `start_dial` is the dial selected the first time a room is entered directly (or at the
  start of a run). On later rooms the chosen dial carries over.
- `max_dial` is the highest number available on the F power wheel in that room. If the
  carried dial is higher, the HUD shows a notice and lowers it to `max_dial`.
- The chosen dial is saved with the run and restored on Continue.
- There are no crank charges. Pushing the boulder spends stamina based on the selected
  dial; dial 1 is free, dial 11 drains all stamina and locks it for 5 seconds.
- Grabbing (hold Q) is always free and always behaves like dial 1: one tile, no stamina,
  whatever the dial is set to. The dial only charges for a push. Ctrl toggles Q between
  grabbing from the four sides + four corners, or only the four sides.
- The power kick is a fixed 18-stamina burst and ignores the dial. It works from a side
  or from a corner tip, so it can launch the boulder diagonally. It also smashes
  `breakable` walls, so a masonry route always has a low-dial fallback.
- Dial abilities (shown on the HUD and in the power wheel):
  1 push, 2 push + bonus damage, 3 slide, 4 slide + bonus, 5 ricochet, 6 ricochet + bonus,
  7 airborne impact shockwave, 8 impact + bonus, 9 bone breaker (20% slow for 3s),
  10 bone breaker + bonus, 11 forbidden technique (all stamina, 5s lock, 50 damage,
  time stop, then slides until it hits something).
- Stamina capacity is `GameState.STAMINA_BY_LEVEL[room]` plus relic bonuses (and any
  equipped necklace). Levelling up no longer adds max stamina or max HP. Early rooms are
  deliberately tight; the high dials become affordable through room progress and relics.
- Stamina costs are `GameState.STAMINA_COST`: dials 3/5/7 cost 30, 4/6/8 cost 40, 9 costs
  70 and 10 costs 100. Dial 11 drains everything and locks stamina for 5s (1.5s less with
  the Ash Crown relic).
- Dial damage is `GameState.DIAL_DAMAGE`: 1, 3, 5, 8, 12, 16, 20, 25, 30, 40, 50. The dial
  never changes enemy movement speed or turret fire rate; those stay static.
- Even dials are the same ability as the odd dial below them, plus
  `GameState.DIAL_BONUS_DAMAGE`: 2, 3, 4, 5 and 10 extra damage at dials 2, 4, 6, 8 and 10.
- The boss has 60 HP, so dial 11's 50 damage is a huge opener, not an instant win. Dial 11
  pauses the whole SceneTree for its charge animation, so do not trigger anything else
  during it.

Keep `max_dial` at 6 for early rooms, 8–10 for the middle, and 11 for the late rooms.

## Extra enemies and torches

- `REINFORCEMENTS` in `tools/generate_levels.py` can add enemies on top of the hand-placed
  ones. The current puzzle pass leaves it empty and hand-places enemies next to the puzzle
  routes, so every kill stays reachable before the exit opens.
- Normal enemies are melee/charge only; `attack=3` and `attack=4` were removed.
- `O("elite", x, y, max_hp=..., mode=..., attack=...)` spawns a tougher melee enemy. Elites
  use the enemy scene with `elite=true`, a gold aura, a larger sprite and an always-visible
  health bar. One elite is placed per level from room 3 onward.
- Bishops, turrets and the boss are special threats and keep their bespoke ranged attacks;
  they do not use the normal enemy `attack` enum.
- `TORCH_SPOTS` places three wall torches per room on the first free spots from that list.
  They are generated as wall-mounted decor, so they snap to the wall face above or below.
  Torches are the light sources of the darkness overlay, so a room without them is
  unreadably dark. Keep at least two light pools per room.
- `python tools/preview_levels.py [level]` prints an ASCII map with free floor tiles, which is
  the fastest way to pick coordinates that pass validation.

## Decor

`scenes/decor.tscn` is a set-dressing node. Add it to any level and choose
**Kind** in the Inspector:

| Value | Kind |
|---|---|
| 0 | Shield |
| 1 | Torch |
| 2 | Rubble |
| 3 | Crate |
| 4 | Pillar |
| 5 | Barrel |
| 6 | Pot |
| 7 | Clay Pot |
| 8 | Gold |
| 9 | Ladder |

`Tint` multiplies the colours and `Flip` mirrors the decor. Crates, pillars, barrels
and both pot kinds are solid for every actor and projectile; pots and clay pots also
break and spill coins plus a chance of loot. Use the
generator (`O("decor", x, y, kind=N)`) or drag `decor.tscn` into a scene.

### Wall-mounted decor

Open the **Wall mounting** group in the Inspector:

- **Wall Mounted** — snap to the nearest wall face and rotate flush with it.
- **Wall Side** — `Auto`, `Top wall`, `Bottom wall`, `Left wall` or `Right wall`.
- **Wall Inset** — pixels kept from the wall face (default 4).
- **Rotate With Wall** — turn off if a custom drawing must stay upright. Torches always
  stay upright so their flames keep pointing up; only their bracket moves onto the wall.
- **Attach to nearest wall** — inspector button that re-snaps after you move the node.

You can place the decor on a floor tile next to a wall, or directly on a wall tile. On a
wall tile it finds the open room side automatically. Kinds 0 (shield) and 1 (torch)
default to wall-mounted in the generator, so existing torches now sit on the wall face.
The generator accepts wall decor on wall tiles when `wall=True`:

```python
O("decor", 0, 3, kind=0, wall=True),
O("decor", 9, 0, kind=1, wall=True),
O("decor", 12, 5, kind=0, wall=True, wall_side=1),
```

To put several props on the same wall tile, give them separate floor tiles on the same wall
or use the scene editor directly; the generator still expects one object per tile.

## Pressure plates and sealed vaults

`plate` is a floor switch that opens every door with the same `link_id` **while it is
weighted down**, and closes them when the weight leaves. By default only the boulder can
press it, which creates a positioning puzzle: park the rock on the plate, then walk through
the door it holds open. A key-locked door is a different puzzle: place a `key` on the
player's side of the route and give the door a matching `key_id`.

The generated levels use three examples:

- `level_10`: plate at `(26, 8)` holds a `hidden_door` at `(23, 8)` open. The sealed
  strongroom behind it contains relic R07 and a cache.
- `level_07`: plate at `(9, 12)` opens the debtor's cell in the bottom-left room.
- `level_11`: plate at `(10, 8)` holds the reliquary door at `(10, 1)` open; the blue key
  and door at `(16, 7)` guard an optional loot pocket instead.

Give every new vault a relic (`collectible`), a necklace/ring (`accessory`), or a cache; use
`loot=6` for a one-time secret cache (2 bandages, 1 flask, 40 stamina). Relics feed the
permanent relic blessing: every 2 relics raises max HP, so optional rooms are worth the
detour.

## Water

`water` tiles are impassable for the player and for enemy pathing, but the boulder can be
pushed through them. Throwing **Rock Jr.** at water makes him float and registers that tile
as a one-tile bridge. He is never spent: walking over the bridge and stepping off calls him
back automatically, and pressing **2** within a couple of tiles recalls him from the floor
or from the water (the bridge tile clears the moment he leaves). Use water to gate optional
pickups or to make a boulder route that the player cannot follow directly.

`level_06` hides the Necklace of the Deep on an island at `(1, 9)`, enclosed by water at
`(1, 8)`, `(2, 8)` and `(2, 9)`. Throw Rock Jr. onto one of the water tiles from the open
floor to make the crossing. `level_09` uses a single water tile at `(26, 5)` as the only
corridor between the two halves of the Antechamber; the same Rock Jr. bridge is mandatory
there. A room should still avoid requiring two *simultaneous* crossings, but Rock Jr. can
always be recalled and thrown again.

## Secret rooms

Four patterns are supported.

### Alcove hidden by a wall cover

1. Build a small pocket with walls.
2. Put a `hidden_door` in the wall, with `link_id="secret"` and a unique `secret_id`.
3. Put a `secret_cover` over the pocket with the same `secret_id`.
4. Add a `lever` with `link_id="secret"`.

Before the lever is pulled, the cover draws the same wall texture as the border, so the
pocket reads as solid wall. The lever opens the hidden door and fades the cover; the
journal records the discovery.

Examples: levels 2, 4, 5, 9, 11 and 12.

### Pressure-plate vault

1. Carve a pocket with walls.
2. Put a `hidden_door` in the pocket wall (no `secret_cover` needed for an interior wall).
3. Put a `plate` with the same `link_id` outside the pocket.

The boulder must stay on the plate to keep the door open. Use this for optional relic/cache
rooms. Examples: levels 4, 7, 10 and 11.

### Smuggler-key hidden door

1. Carve a pocket with walls, as above.
2. Put a `hidden_door` with `needs_key=True` and `key_id="bone"`, `"silver"` or `"ember"`.
3. Do **not** put it in a lever/plate group: a smuggler-key door ignores levers.
4. Sell the matching key at the Cellar vendor. Special keys persist across rooms and are
   consumed when the door opens.

Examples: the Cellar's strongbox (bone), the Antechamber's silver vault (silver), and the
Vault's ember vault (ember).

### Full secret camera room

The hidden door can also sit on a room boundary. The secret room is simply off-camera until
the player walks in. The Cellar's smuggler room and the late-game subordinate nooks use this.

Always give each secret a unique `secret_id` (for example `S05`) and a readable
`secret_name`, because the Journal lists it.

## Puzzle patterns used by the new levels

The 12 rooms are built as short puzzle chains rather than straight corridors. Reuse these
patterns when editing:

- **Timed gate run** — a lever with `hold_time` opens a gate, then closes. Pre-position the
  rock before pulling the lever (levels 3 and 5). Always add a permanent return door and a
  lever on the far side as well, so a player who crosses before clearing the first room can
  never be stranded by the closing gate.
- **Plate-held gate** — the boulder must stay on a plate while the player crosses. Bring the
  rock through the gate first, then park it (levels 9 and 10).
- **Two-stage plate + breakable** — smash the cracked wall with the boulder, then drag the
  same boulder back onto a plate to open the door you need to walk through (level 4).
- **Water chokepoint** — a single water tile is the only route; throw Rock Jr. onto it to
  form a one-tile bridge (level 9). Water islands hide optional pickups (level 6).
- **Off-path reliquary** — every relic lives in a pocket or side room away from the exit.
  The player must choose to detour; the main path never requires a relic.
- **Rotate the rock** — press `R` to pivot the boulder one quarter-turn around the player
  (instant, free, no damage). Use it to line the rock up with a plate or a lane you cannot
  push it into directly.

## Collectibles, notes and jewellery

- There are exactly **8 relics**, one in each of levels 2, 4, 5, 7, 8, 9, 10 and 11. Use the
  canonical ids `R01`…`R08`; names, powers and colours live in `GameState.RELIC_DEFS`.
  Every relic grants +3 max stamina; every 2 relics raises max HP by 1, capped at +4, so
  collecting all eight gives the **7 HP maximum**.
- Relics are tracked in the Journal and persist across rooms. Do not add more without
  updating `RELIC_HP_CAP`; the bar is deliberately capped at 7.
- Necklaces and rings use `O("accessory", x, y, accessory_id="...")`. See
  `GameState.ACCESSORY_DEFS`; the player equips one necklace and two rings from the
  Journal or Inventory. The late-game secret rooms hold six of them, and the vendor sells
  the Ring of the Miser.
- Notes are still one text file per note in `lore/`; edit the file content directly.
  Picking one up opens the full-page reading overlay and pauses the world. The Journal
  lore tab lists every collected note as a clickable card that opens the same overlay.

## Camera

`camera_rig.gd` automatically snaps to the room containing the player and transitions to a
new room when the player crosses a room boundary. Keep room interiors aligned to the
20 × 11 grid. The camera is offset so the current room starts at the top-left of the
800 × 450 viewport; the HUD's opaque sidebar and bottom strip cover the extra world view.

## Testing

- The generator validates all object positions.
- Run each level with F6 after regeneration.
- Check that the exit is reachable, keys are on the player's side of their locked door, and
  secret levers are reachable before the hidden door.
