# Art and audio guide

## Art pipeline

The game loads optional PNG overrides from `assets/art/`. Missing files fall back to the
procedural placeholder drawings. See `assets/art/README.md` for exact file names and sizes.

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
  `assets/art/items/<id>.png`.
- `decor.gd` looks for `assets/art/decor/<kind>.png`. Wall-mounted decor rotates the
  whole node, so author wall pieces with their top edge as the wall attachment point.
- If a file is missing, the original procedural drawing is used.

### Sprites and scenes

| Scene | Art hook |
|---|---|
| `player.tscn` | `Sprite2D` texture |
| `boulder.tscn` | `Sprite2D` texture |
| `enemy.tscn` | `Sprite2D` texture |
| `bishop.tscn` | Drawn in `bishop.gd`; replace with a scene/Sprite2D if you want |
| `turret.tscn` | `Sprite2D` texture |
| `door.tscn` | `Sprite2D` texture |
| `key_pickup.tscn` | Optional `assets/art/items/key_*.png`, else drawn |
| `lore_note.tscn` | Optional `assets/art/items/note.png`, else drawn |
| `collectible.tscn` | Optional `assets/art/items/collectible.png`, else drawn |
| `decor.tscn` | Optional `assets/art/decor/*.png`, else drawn |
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
