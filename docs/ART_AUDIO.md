# Art and audio guide

## Art pipeline

The game loads optional PNG overrides from `assets/art/`. Missing item icons fall back to
simple drawings. See `assets/art/README.md` for exact file names and sizes.

The free CraftPix dungeon pack in
`assets/free-2d-top-down-pixel-dungeon-asset-pack/` is integrated through
`tools/build_pack_art.py`: props, doors, chests, levers, water, fire and the
breakable-wall crack decal are sliced from it. Its wall faces and floor tiles are
not used for the level map: the walls use a different projection than the flat
TileMapLayer, and the original checkerboard floor is kept. One wall-column region
from the pack is used for the pillar decor. Run
`python tools/build_pack_art.py` after changing the crop table.

The free **Raven Fantasy Icons** pack in `assets/Free - Raven Fantasy Icons/` supplies
every inventory and shop icon — loot, tools, keys, jewellery and the eight relics. It is
sliced by `tools/build_raven_icons.py`. Run the Raven slicer **after** the CraftPix one,
because it deliberately overrides the older CraftPix key and consumable icons so the
whole inventory shares one style.

### Replacing the wall and floor

- The shared wall TileSet is `scenes/levels/tileset.tres`.
- It references **`assets/art/wall.png`**, a 32 × 32 pixel-art tile at atlas **(0,0)**.
- `scenes/hidden_door.tscn` and `scripts/secret_cover.gd` use the same `wall.png` region
  `Rect2(0, 0, 32, 32)`, so secret doors blend into the border.
- The floor uses `assets/art/floor_dark.png` and `floor_light.png` (32 × 32).
- If you change the texture size, update `tileset.tres`, the hidden-door region, and the
  generator's wall tile coordinate.

### Items and decor

- `scripts/item_slot.gd`, `key_pickup.gd`, `lore_note.gd`, and `collectible.gd` look for
  `assets/art/items/<id>.png`. Relics use `relic_<id>.png`, accessories use
  `accessory_<id>.png`, and the lit/unlit torch uses `torch.png` / `torch_unlit.png`.
- The vendor shop reuses the same item textures, so a new shop item only needs one PNG to
  appear correctly in the Buy, Sell and Barter tabs.
- `decor.gd` uses `assets/art/decor/<kind>.png` for shield, crate, barrel, pot, clay pot,
  gold and ladder. Torch and pillar are drawn from CraftPix sheet regions, and rubble
  is the gold-pile sprite with a grey tint. Wall-mounted decor rotates with the wall,
  except shields and torches, which stay upright.
- Solid decor blocks the player, enemies, projectiles and the boulder. Both pot kinds break
  when hit by the boulder or a projectile, and spill coins plus a chance of loot.

### Enemy sprites and animations

Normal enemies and the final boss use the Orc from the free **Tiny RPG Character Asset
Pack 01** in `assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/`. The pack
frames are 100 × 100 with the orc itself only about 22 × 16 px, so the raw sheets are never
used directly. `tools/build_enemy_art.py` slices them into
`assets/art/enemies/orc/`:

| Strip | Frames | Use |
|---|---|---|
| `orc_idle.png` | 6 | standing still |
| `orc_walk.png` | 8 | each tile step |
| `orc_attack01.png` | 6 | melee windup / swing |
| `orc_attack02.png` | 6 | charge windup and dash |
| `orc_hurt.png` | 4 | a landed hit (includes the pack's own red flash) |
| `orc_death.png` | 4 | death, held on the last frame while the body fades |

Every frame is cropped to the same 40 × 35 source stage and scaled **2×** with nearest
resampling, giving 80 × 70 cells. That shared stage keeps the feet and body aligned between
animations, and the 2× scale matches the 32 px tiles and the already-integrated CraftPix
props. The no-shadow folder is used on purpose: a baked shadow would fight the darkness
overlay and would be tinted by the archetype colour.

`scripts/enemy.gd` drives a `Sprite2D` by swapping the strip texture and stepping `frame`
via its `hframes`; `scripts/boss.gd` reuses the same strips and scales them to `visual_size`.
The sprite is mirrored for left/right movement. The per-archetype `modulate` tint
(hunter red, ambusher purple, guard yellow, elite gold) is still applied on top.

To rebuild after changing the crop table:

```bash
python tools/build_enemy_art.py
```

Re-import the PNGs in Godot afterwards. The pack's arrow projectile, Soldier sheets and
"Aseprite file" folder are not used.

### Sprites and scenes

| Scene | Art hook |
|---|---|
| `player.tscn` | `Sprite2D` texture |
| `boulder.tscn` | `Sprite2D` texture |
| `enemy.tscn` | Orc strips in `assets/art/enemies/orc/`, animated by `enemy.gd` |
| `boss.tscn` | The same Orc strips, scaled up by `boss.gd` |
| `bishop.tscn` | Soldier sprite region from the Tiny RPG pack |
| `turret.tscn` | `Sprite2D` texture |
| `door.tscn` | `Sprite2D` texture |
| `key_pickup.tscn` | Optional `assets/art/items/key_*.png`, else drawn |
| `lore_note.tscn` | Optional `assets/art/items/note.png`, else drawn |
| `collectible.tscn` | Optional `assets/art/items/relic_<id>.png`, else drawn |
| `decor.tscn` | Pack-backed decor sprites |
| `breakable_wall.tscn` | `Sprite2D` texture |
| `chest.tscn` | `Sprite2D` texture |

To use your own character art, assign textures in the scenes above. The project uses
**Nearest** texture filtering, so pixel art stays crisp.

### UI

- HUD: `scripts/hud.gd` (health bar in `health_bar.gd`, key ring in `key_icons.gd`,
  shared icon drawing in `ui_icons.gd`)
- Settings: `scripts/settings_menu.gd`
- Inventory: `scripts/inventory_ui.gd` + `scripts/item_slot.gd`
- Carried torch: `scripts/carried_torch.gd` (light pool in `scripts/darkness.gd`)
- Journal: `scripts/journal_ui.gd`
- Pause: `scripts/pause_menu.gd`
- Item wheel (C hotbar): `scripts/item_wheel.gd`
- Power wheel: `scripts/dial_wheel.gd`

The UI is built in code to keep it easy to tweak from one place. Colours are inline
`Color(...)` values. The game viewport is 800 × 450, with the 640 × 352 room in the
top-left and the HUD in the sidebar/bottom strip; the default window is 1600 × 900.
The Settings menu can change resolution/fullscreen.

## Music

Drop audio into `assets/audio/`:

- **Adaptive:** `stem_1`, `stem_2`, `stem_3`, `stem_4` — same length and tempo; OGG, MP3,
  or WAV. Layers fade in at dial 1, 4, 7, and 10.
- **Single track:** `main`, `soundtrack`, or `music` (any supported extension) loops if no
  stems are present.

**FLAC:** Godot 4.7 does not decode FLAC. Keep FLAC masters in the folder and run
`python tools/convert_audio.py` (requires ffmpeg) to create OGG files. MP3/WAV/OGG are read
directly.

Music starts when **Play** is pressed. See `assets/audio/README.md` for the full notes.
Master volume is controlled from Settings.

## Audio hooks for SFX

There is no SFX system yet. Add an `AudioStreamPlayer` node to the relevant scene or a
small helper autoload, and trigger it from the existing signals (`GameState.shake`,
`GameState.note_collected`, enemy death, etc.).

## Settings and persistence

Settings are stored in `user://settings.cfg` via `scripts/settings.gd`. The game name is
**Rock & Brock** in `project.godot` and the main menu.
