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

- A room is **20 × 11 tiles** (640 × 352 px). The camera shows it with a border margin.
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
| `exit` | `require_clear=True` for a boss exit |
| `door` | `link_id="a"` (lever) or `key_id="gold"/"red"/"blue"/"green"` |
| `lever` | `link_id`, `hold_time` |
| `key` | `key_id` |
| `note` | ID and text are generated into `lore/` |
| `collectible` | `item_id`, `label` |
| `decor` | `kind=0..8` (see below), `flip=True` |
| `enemy` | `mode` (0 patrol, 1 hunter, 2 ambush, 3 guard), `attack` (0 none, 1 melee, 2 charge, 3 shoot, 4 mortar), `max_hp`, `telegraph` |
| `bishop` | stationary diagonal sniper |
| `turret` | `mode`, `direction` for fixed turrets |
| `chest` | `loot` (0 stamina, 1 heal, 2 key, 3 max HP, 4 bandage, 5 stamina flask), `amount` |
| `breakable` | cracked wall the boulder smashes |
| `hidden_door` | `link_id`, `secret_id`, `secret_name` |
| `secret_cover` | `secret_id`; hides a secret alcove with wall tiles |
| `boss` | `boss_hp` |

## Dial and stamina

- `start_dial` is the dial selected when the room loads.
- `max_dial` is the highest number available on the F power wheel in that room.
- There are no crank charges. Pushing the boulder spends stamina based on the selected
  dial; dial 1 is free, dial 11 drains all stamina and locks it for 5 seconds.
- Grabbing (hold Q) is always free and always behaves like dial 1: one tile, no stamina,
  whatever the dial is set to. The dial only charges for a push.
- The power kick is a fixed 18-stamina burst and ignores the dial.
- Dial abilities (shown on the HUD and in the power wheel): 1–2 push, 3–4 slide, 5–6 smash,
  7–8 ricochet, 9–10 shockwave, 11 breaks doors and levers.
- Dial damage is `GameState.DIAL_DAMAGE`: 1, 2, 3, 5, 7, 9, 12, 15, 18, 21, 23. The dial
  never changes enemy movement speed or turret fire rate; those stay static.

Keep `max_dial` at 6 for early rooms, 8–10 for the middle, and 11 for the late rooms.

## Extra enemies and torches

- `REINFORCEMENTS` in `tools/generate_levels.py` adds enemies on top of the hand-placed ones.
  Each entry is keyed by level file, so the difficulty curve can be tuned without touching
  the room layouts above it.
- `TORCH_SPOTS` places three wall torches per room on the first free spots from that list.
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

## Secret rooms

Two patterns are supported.

### Alcove hidden by a wall cover

1. Build a small pocket with walls.
2. Put a `hidden_door` in the wall, with `link_id="secret"` and a unique `secret_id`.
3. Put a `secret_cover` over the pocket with the same `secret_id`.
4. Add a `lever` with `link_id="secret"`.

Before the lever is pulled, the cover draws the same wall texture as the border, so the
pocket reads as solid wall. The lever opens the hidden door and fades the cover; the
journal records the discovery.

Examples: levels 5 and 10.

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
20 × 11 grid.

## Testing

- The generator validates all object positions.
- Run each level with F6 after regeneration.
- Check that the exit is reachable, keys are on the player's side of their locked door, and
  secret levers are reachable before the hidden door.
