# Rock & Brock

A 12-room puzzle-action game about dragging a cranked-up boulder through a prison.

The game runs at a 640×360 internal resolution and opens in a 1280×720 window. Settings can change the window resolution, fullscreen, VSync, master volume, and screen-shake strength; changes save to `user://settings.cfg`.

## Controls

- **WASD / arrows** — move one tile per tap; hold to run
- **Q** — grab the boulder (any dial)
- **Shift / E** — power kick: fixed 2-tile launch and 3 damage, costs 18 stamina
- **Hold F** — power dial: slow-motion wheel; release to lock in a strength
- **Right-click + direction** — remote: move the boulder one tile (10s cooldown)
- **1** — select Remote
- **2** — throw Rock Jr.
- **3** — use a bandage
- **Esc** — pause
- **Tab / I** — inventory
- **L** — journal
- **R** — restart the room

## Power dial and stamina

There are no crank charges anymore. Hold **F** to slow the game and open the power dial
wheel. Hover a number with the mouse, or use the movement/arrow keys, then release F to lock
it in. Higher dials hit harder and unlock more boulder abilities, but cost more stamina:

| Dial | Stamina | Notes |
|---|---|---|
| 1 | 0 | Sustainable forever |
| 2–4 | 3–9 | Basic pushes/slides |
| 5–6 | 12–15 | Smashes breakable walls |
| 7–8 | 18–21 | Ricochet pushes |
| 9–10 | 24–30 | Heavy damage; 9+ triggers screen shake |
| 11 | all | Exhausts you and locks stamina for 5 seconds |

Stamina regenerates after a short pause. The **power kick** is separate: it always costs
18 stamina, ignores the selected dial, always launches the boulder 2 tiles, and deals a flat
3 damage. Use the dial for room control and its special abilities; use the kick for instant
positioning or a reliable finisher at any dial.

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

- **Easy** — 4 HP, weaker enemies (75% HP), slower movement, longer telegraphs, faster stamina recovery.
- **Normal** — the baseline.
- **Hard** — tougher enemies (140% HP), 20% faster movement, 25% shorter attack cooldowns, 20% shorter telegraphs, 20% shorter invulnerability, and slower stamina recovery. Bishops gain +2 range.

Difficulty changes to enemy HP apply to newly spawned enemies; player HP, speed, telegraphs, and cooldowns update immediately.

## Content

- 12 levels, including multi-room camera transitions, locked rooms, secret chambers, levers, breakable walls, turrets, a diagonal-sniping bishop enemy, and a final boss.
- 17 collectible lore notes plus hidden collectible relics, all tracked in the Journal (`L`).
- Discoverable secret rooms and hidden wall doors opened by levers.
- Colored keys (gold, red, blue, green) for locked doors.
- Hotbar: Remote (10s cooldown), Rock Jr. (throw for 1 damage; blocks one projectile while held), Bandage (heal 1).
- Inventory consumables: Bandage and Stamina Flask (restores 50 stamina).
- Decorative props for level designers: banners, torches, bones, crates, statues, cobwebs, chains, rugs, and pillars.

Levels are generated from `tools/generate_levels.py`; edit that file and re-run it to rebuild `scenes/levels/level_01.tscn` … `level_12.tscn`. Existing lore files are not overwritten.

## Custom art and music

- **Art:** drop PNGs into `assets/art/` — `wall.png`, `floor_dark.png`,
  `floor_light.png`, `items/*.png`, and `decor/*.png`. Missing files use the built-in
  placeholder drawings. See [assets/art/README.md](assets/art/README.md).
- **Music:** drop OGG, MP3, or WAV files into `assets/audio/` using the `stem_1…4` names,
  or a single `main` track. FLAC is not decoded by Godot 4.7; keep the FLAC masters and run
  `python tools/convert_audio.py` (requires ffmpeg) to create OGG files. See
  [assets/audio/README.md](assets/audio/README.md).
- **Characters/enemies:** assign your own textures in the matching `.tscn` scenes; see
  [docs/ART_AUDIO.md](docs/ART_AUDIO.md).

## For the team

- Level design: [docs/LEVEL_DESIGN.md](docs/LEVEL_DESIGN.md)
- Art and audio: [docs/ART_AUDIO.md](docs/ART_AUDIO.md)
- Soundtracks: drop files into `assets/audio/`; see [assets/audio/README.md](assets/audio/README.md).
