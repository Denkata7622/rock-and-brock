# Rock & Brock

A 12-room puzzle-action game about dragging a cranked-up boulder through a prison.

The game runs at a 640×360 internal resolution and opens in a 1280×720 window. Settings can change the window resolution, fullscreen, VSync, master volume, and screen-shake strength; changes save to `user://settings.cfg`.

## Controls

- **WASD / arrows** — move one tile per tap; hold to run
- **Q** — grab the boulder (any dial)
- **Shift / E** — kick the boulder (needs a whole side)
- **J / K** — crank the dial up / down
- **F / right-click + direction** — remote: move the boulder one tile (10s cooldown)
- **2** — throw Rock Jr.
- **3** — use a bandage
- **Esc** — pause
- **Tab / I** — inventory
- **L** — journal
- **R** — restart the room

## Settings

Open **Settings** from the main menu or the pause menu:

- Display: Windowed / Fullscreen
- Resolution: 1024×576, 1280×720, 1600×900, 1920×1080, 2560×1440
- Difficulty: Easy / Normal / Hard
- VSync
- Master volume
- Screen-shake strength

Settings apply immediately and are stored in `user://settings.cfg`.

### Difficulty

- **Easy** — 4 HP, weaker enemies (75% HP), slower movement, longer telegraphs, +2 starting charges.
- **Normal** — the baseline.
- **Hard** — tougher enemies (140% HP), 20% faster movement, 25% shorter attack cooldowns, 20% shorter telegraphs, 20% shorter invulnerability, and one fewer starting charge. Bishops gain +2 range.

Difficulty changes to enemy HP apply to newly spawned enemies; player HP, speed, telegraphs, and cooldowns update immediately.

## Content

- 12 levels, including multi-room camera transitions, locked rooms, secret chambers, levers, breakable walls, turrets, a diagonal-sniping bishop enemy, and a final boss.
- 17 collectible lore notes plus hidden collectible relics, all tracked in the Journal (`L`).
- Discoverable secret rooms and hidden wall doors opened by levers.
- Colored keys (gold, red, blue, green) for locked doors.
- Hotbar: Remote (10s cooldown), Rock Jr. (throw for 1 damage; blocks one projectile while held), Bandage (heal 1).
- Inventory consumables: Bandage and Crank Flask (+1 charge).
- Decorative props for level designers: banners, torches, bones, crates, statues, cobwebs, chains, rugs, and pillars.

Levels are generated from `tools/generate_levels.py`; edit that file and re-run it to rebuild `scenes/levels/level_01.tscn` … `level_12.tscn`. Existing lore files are not overwritten.

## For the team

- Level design: [docs/LEVEL_DESIGN.md](docs/LEVEL_DESIGN.md)
- Art and audio: [docs/ART_AUDIO.md](docs/ART_AUDIO.md)
- Soundtracks: drop files into `assets/audio/`; see [assets/audio/README.md](assets/audio/README.md).
