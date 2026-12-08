# Art and audio guide

## Art pipeline

The game currently uses `icon.svg` as a placeholder for walls, boulders, doors, turrets,
and other props. The checkerboard floor is drawn procedurally, and the HUD/journal/dial
are drawn in code.

### Replacing the wall tiles

- The shared wall TileSet is `scenes/levels/tileset.tres`.
- It references `scenes/levels/icon.svg` with 32 × 32 regions.
- The wall tile used by the maps is atlas **(3,1)**.
- A new wall atlas needs at least a 32 × 32 wall cell at that coordinate, or update
  `tileset.tres` and the generator's wall tile coordinate.
- `scenes/hidden_door.tscn` uses the same texture region `Rect2(96, 32, 32, 32)` so the
  secret door blends into the border. Update it if the wall cell moves.

### Sprites and scenes

| Scene | Art hook |
|---|---|
| `player.tscn` | `Sprite2D` texture |
| `boulder.tscn` | `Sprite2D` texture |
| `enemy.tscn` | `Sprite2D` texture |
| `bishop.tscn` | Drawn in `bishop.gd`; replace with a scene/Sprite2D if you want |
| `turret.tscn` | `Sprite2D` texture |
| `door.tscn` | `Sprite2D` texture |
| `key_pickup.tscn` | Drawn in `key_pickup.gd` |
| `lore_note.tscn` | Drawn in `lore_note.gd` |
| `collectible.tscn` | Drawn in `collectible.gd` |
| `decor.tscn` | Drawn in `decor.gd` |
| `breakable_wall.tscn` | `Sprite2D` texture |
| `chest.tscn` | `Sprite2D` texture |

To use your own art, put files under `assets/art/` and assign them in the scenes, or
replace the drawing code in the small prop scripts with a `Sprite2D`.

### UI

- HUD: `scripts/hud.gd`
- Settings: `scripts/settings_menu.gd`
- Inventory: `scripts/inventory_ui.gd` + `scripts/item_slot.gd`
- Journal: `scripts/journal_ui.gd`
- Pause: `scripts/pause_menu.gd`
- Rotary dial: `scripts/dial_view.gd`

The UI is built in code to keep it easy to tweak from one place. Colours are inline
`Color(...)` values. The game viewport is 640 × 360 at 1280 × 720 by default; the Settings
menu can change resolution/fullscreen.

## Music

Drop audio into `assets/audio/`:

- **Adaptive:** `stem_1.ogg`, `stem_2.ogg`, `stem_3.ogg`, `stem_4.ogg` — same length and
  tempo. Layers fade in at dial 1, 4, 7, and 10.
- **Single track:** `main.ogg` loops if no stems are present.

Music starts when **Play** is pressed. See `assets/audio/README.md` for the full notes.
Master volume is controlled from Settings.

## Audio hooks for SFX

There is no SFX system yet. Add an `AudioStreamPlayer` node to the relevant scene or a
small helper autoload, and trigger it from the existing signals (`GameState.shake`,
`GameState.note_collected`, enemy death, etc.).

## Settings and persistence

Settings are stored in `user://settings.cfg` via `scripts/settings.gd`. The game name is
**Rock & Brock** in `project.godot` and the main menu.
