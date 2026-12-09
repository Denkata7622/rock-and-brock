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
| `vendor` | the smuggler's trade counter; walk into it to open Buy/Sell/Barter |
| `key` | `key_id` |
| `note` | ID and text are generated into `lore/` |
| `collectible` | `item_id`, `label` |
| `decor` | `kind=0..8` (see below), `flip=True`, `wall=True`, `wall_side=0..4` |
| `enemy` | `mode` (0 patrol, 1 hunter, 2 ambush, 3 guard), `attack` (0 none, 1 melee, 2 charge), `max_hp`, `telegraph` |
| `elite` | same as `enemy` plus `max_hp=14..48`; gold aura and larger sprite |
| `bishop` | stationary diagonal sniper (special ranged threat) |
| `turret` | `mode`, `direction` for fixed turrets |
| `chest` | `loot` (0 stamina, 1 heal, 2 key, 3 max HP, 4 bandage, 5 stamina flask, 6 secret cache), `amount` |
| `breakable` | cracked wall the boulder smashes |
| `hidden_door` | `link_id`, `secret_id`, `secret_name` |
| `secret_cover` | `secret_id`; hides a secret alcove with wall tiles |
| `boss` | `boss_hp` |

The `vendor` is best placed inside a secret room or safe pocket; it is a solid counter, so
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
  or from a corner tip, so it can launch the boulder diagonally.
- Dial abilities (shown on the HUD and in the power wheel):
  1 push, 2 push + bonus damage, 3 slide, 4 slide + bonus, 5 ricochet, 6 ricochet + bonus,
  7 airborne impact shockwave, 8 impact + bonus, 9 bone breaker (20% slow for 3s),
  10 bone breaker + bonus, 11 forbidden technique (all stamina, 5s lock, 50 damage,
  time stop, then slides until it hits something).
- Stamina costs are `GameState.STAMINA_COST`: dials 3/5/7 cost 30, 4/6/8 cost 40, 9 costs
  70 and 10 costs 100. Dial 11 drains everything and locks stamina for 5s.
- Dial damage is `GameState.DIAL_DAMAGE`: 1, 3, 5, 8, 12, 16, 20, 25, 30, 40, 50. The dial
  never changes enemy movement speed or turret fire rate; those stay static.
- Even dials are the same ability as the odd dial below them, plus
  `GameState.DIAL_BONUS_DAMAGE`: 2, 3, 4, 5 and 10 extra damage at dials 2, 4, 6, 8 and 10.
- The boss has 60 HP, so dial 11's 50 damage is a huge opener, not an instant win. Dial 11
  pauses the whole SceneTree for its charge animation, so do not trigger anything else
  during it.

Keep `max_dial` at 6 for early rooms, 8–10 for the middle, and 11 for the late rooms.

## Extra enemies and torches

- `REINFORCEMENTS` in `tools/generate_levels.py` adds enemies on top of the hand-placed ones.
  Each entry is keyed by level file, so the difficulty curve can be tuned without touching
  the room layouts above it.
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

`scenes/decor.tscn` is a non-colliding set-dressing node. Add it to any level and choose
**Kind** in the Inspector:

| Value | Kind |
|---|---|
| 0 | Banner |
| 1 | Torch |
| 2 | Bones |
| 3 | Crate |
| 4 | Statue |
| 5 | Cobweb |
| 6 | Chains |
| 7 | Rug (drawn under everything) |
| 8 | Pillar |

`Tint` multiplies the colours and `Flip` mirrors the decor. Decor is drawn behind
characters. Use the generator (`O("decor", x, y, kind=N)`) or drag `decor.tscn` into a scene.

### Wall-mounted decor

Open the **Wall mounting** group in the Inspector:

- **Wall Mounted** — snap to the nearest wall face and rotate flush with it.
- **Wall Side** — `Auto`, `Top wall`, `Bottom wall`, `Left wall` or `Right wall`.
- **Wall Inset** — pixels kept from the wall face (default 4).
- **Rotate With Wall** — turn off if a custom drawing must stay upright. Torches always
  stay upright so their flames keep pointing up; only their bracket moves onto the wall.
- **Attach to nearest wall** — inspector button that re-snaps after you move the node.

You can place the decor on a floor tile next to a wall, or directly on a wall tile. On a
wall tile it finds the open room side automatically. Kinds 0 (banner), 1 (torch), 5
(cobweb) and 6 (chains) default to wall-mounted in the generator, so existing torches now
sit on the wall face. The generator accepts wall decor on wall tiles when `wall=True`:

```python
O("decor", 0, 3, kind=0, wall=True),
O("decor", 9, 0, kind=5, wall=True),
O("decor", 12, 5, kind=1, wall=True, wall_side=1),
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
  strongroom behind it contains a relic and a cache.
- `level_07`: plate at `(9, 12)` opens the debtor's cell in the bottom-left room.
- `level_11`: a blue key at `(11, 6)` unlocks the lower-right vault door at `(16, 7)`.

Give every new vault a unique relic (`collectible`), and use `loot=6` for a one-time
secret cache (2 bandages, 1 flask, 40 stamina). Relics feed the permanent relic blessing:
every 3 relics raises max HP, so optional rooms are worth the detour.

## Water

`water` tiles are impassable for the player and for enemy pathing, but the boulder can be
pushed through them. Throwing **Rock Jr.** at water makes him float and registers that tile
as a one-tile bridge for the rest of the room (Rock Jr. is spent as a bridge until the room
restarts). Use water to gate optional pickups or to make a boulder route that the player
cannot follow directly.

`level_09` demonstrates it: the Antechamber relic at `(1, 9)` is enclosed by water at
`(1, 8)` and `(2, 9)`. Throw Rock Jr. onto `(2, 9)` from the open floor at `(3, 9)`.

## Secret rooms

Three patterns are supported.

### Alcove hidden by a wall cover

1. Build a small pocket with walls.
2. Put a `hidden_door` in the wall, with `link_id="secret"` and a unique `secret_id`.
3. Put a `secret_cover` over the pocket with the same `secret_id`.
4. Add a `lever` with `link_id="secret"`.

Before the lever is pulled, the cover draws the same wall texture as the border, so the
pocket reads as solid wall. The lever opens the hidden door and fades the cover; the
journal records the discovery.

Examples: levels 5 and 10.

### Pressure-plate vault

1. Carve a pocket with walls.
2. Put a `hidden_door` in the pocket wall (no `secret_cover` needed for an interior wall).
3. Put a `plate` with the same `link_id` outside the pocket.

The boulder must stay on the plate to keep the door open. Use this for optional relic/cache
rooms. Examples: levels 7 and 10.

### Full secret camera room

The hidden door can also sit on a room boundary. The secret room is simply off-camera until
the player walks in. Example: level 8's bottom-right room.

Always give each secret a unique `secret_id` (for example `S05`) and a readable
`secret_name`, because the Journal lists it.

## Collectibles and notes

- `collectible` pickups are tracked in the Journal and persist across rooms.
- Use a unique `item_id` and a short `label`.
- Notes are still one text file per note in `lore/`; edit the file content directly.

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
