# Rock & Brock

A 12-room puzzle-action game about dragging a cranked-up boulder through a prison.

The game runs at a 640×360 internal resolution and opens in a 1280×720 window. Settings can change the window resolution, fullscreen, VSync, master volume, and screen-shake strength; changes save to `user://settings.cfg`.

## Controls

- **WASD / arrows** — move one tile per tap; hold to run
- **Q** — grab the boulder (any dial). Dragging and pulling are free: a grabbed rock moves one tile and costs no stamina, whatever the dial is set to.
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
it in. Higher dials hit **much** harder and unlock more boulder abilities, but cost more
stamina:

| Dial | Stamina | Damage | Ability | Notes |
|---|---|---|---|---|
| 1 | 0 | 1 | PUSH | One tile per push, never costs anything |
| 2 | 3 | 2 | PUSH | One tile per push |
| 3–4 | 6–9 | 3–5 | SLIDE | Slides until it hits something |
| 5–6 | 12–15 | 7–9 | SMASH | Slides and breaks cracked walls |
| 7–8 | 18–21 | 12–15 | RICOCHET | Turns 90° at a wall, twice |
| 9–10 | 24–30 | 18–21 | SHOCK | Shockwave when it stops, flips levers |
| 11 | all | 23 | BREAK | Unstoppable: destroys doors and levers too |

Dial damage is its main payoff: dial 11 hits roughly 23× as hard as dial 1, and the final
boss has just enough HP (24) that even the top dial needs two hits. The dial never makes
enemies move faster or turrets fire faster; their speed is the same at every dial.

The dial is only charged when you **push** the rock with it. Grabbing (Q) always behaves like
dial 1 and is free, so the dial is a deliberate choice: pay stamina for reach, damage and
hard walls, or spend nothing and shove one tile at a time. The HUD shows the ability your
current dial unlocks, and the power wheel shows the cost and what the selected dial does.

Stamina regenerates after a short pause. The **power kick** is separate: it always costs
18 stamina, ignores the selected dial, always launches the boulder 2 tiles, and deals a flat
3 damage. Use the dial when you need reach, room control or real damage; use the kick for
instant positioning or to finish off a weakened enemy when stamina is short.

## Settings

Open **Settings** from the main menu or the pause menu:

- Display: Windowed / Fullscreen
- Resolution: 1024×576, 1280×720, 1600×900, 1920×1080, 2560×1440
- Difficulty: Easy / Normal / Hard
- VSync
- Mood lighting: the cinematic darkness overlay (torches and the player are the light sources)
- Master volume
- Screen-shake strength
- **Controls**: click a key, press the key you want. Arrow keys stay bound as movement
  secondaries and Shift as a second kick, so a bad rebind can never lock you out. One key
  drives one action: rebinding a key that is already in use takes it from the other action.

Settings apply immediately and are stored in `user://settings.cfg`.

## Saves

The run saves itself every time a room starts — one slot, `user://save.cfg`. It stores the
room you reached, permanent Max-HP pickups, lore notes, collectibles, secrets, items and which
chests are already open. The main menu then shows **Continue (room N of 12)**; **New game**
starts over. Rooms always begin at full HP, so health is not part of the save. Finishing room
12 clears the slot.

## Darkness

Every room is dimmed by a shader overlay with a soft vignette. Light pools come from the
player and from wall torches (`decor` kind 1, three per room), so rooms read as lit islands in
the dark and the dial raises a faint red heat in the shade. Turn it off with **Mood lighting**
in Settings for a flat, fully readable map.

### Difficulty

- **Easy** — 4 HP, weaker enemies (75% HP), slower movement, longer telegraphs, faster stamina recovery.
- **Normal** — the baseline.
- **Hard** — tougher enemies (140% HP), 20% faster movement, 25% shorter attack cooldowns, 20% shorter telegraphs, 20% shorter invulnerability, and slower stamina recovery. Bishops gain +2 range.

Difficulty changes to enemy HP apply to newly spawned enemies; player HP, speed, telegraphs, and cooldowns update immediately.

## Content

- 12 levels, including multi-room camera transitions, locked rooms, secret chambers, levers, breakable walls, turrets, a diagonal-sniping bishop enemy, and a final boss.
- Extra enemies in every room, tuned in `REINFORCEMENTS` in `tools/generate_levels.py`: hunters, ambushers and guards, with melee, charge and ranged attackers appearing as the run goes on.
- Three wall torches per room (`TORCH_SPOTS` in the generator) feeding the darkness overlay.
- 17 collectible lore notes plus hidden collectible relics, all tracked in the Journal (`L`).
- A gods' PA line in every room: set `pa_speaker` and `pa_line` on a level, and the HUD shows it as a subtitle when the room starts. The table lives in `tools/generate_levels.py` (`PA_LINES`).
- Discoverable secret rooms and hidden wall doors opened by levers.
- Colored keys (gold, red, blue, green) for locked doors.
- Hotbar: Remote (10s cooldown), Rock Jr. (throw for 1 damage; blocks one projectile while held), Bandage (heal 1).
- Inventory consumables: Bandage and Stamina Flask (restores 50 stamina).
- Decorative props for level designers: banners, torches, bones, crates, statues, cobwebs, chains, rugs, and pillars.

Levels are generated from `tools/generate_levels.py`; edit that file and re-run it to rebuild `scenes/levels/level_01.tscn` … `level_12.tscn`. Existing lore files are not overwritten. `python tools/preview_levels.py` prints an ASCII map of every room (and its free tiles) for placing objects. To only refresh the PA lines in scenes that already exist, run `python tools/apply_pa_lines.py`.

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

- Story and naming: [docs/ROCK_AND_BROCK_Lore_Bible.docx](docs/ROCK_AND_BROCK_Lore_Bible.docx). Brock is the man, Rock is the boulder, Rock Jr. is the pebble, Lithos is the Titan inside the Stone.
- Lore notes: edit `lore/*.txt`, or `tools/write_lore_notes.py` for a bulk pass.
- Level design: [docs/LEVEL_DESIGN.md](docs/LEVEL_DESIGN.md)
- Art and audio: [docs/ART_AUDIO.md](docs/ART_AUDIO.md)
- Soundtracks: drop files into `assets/audio/`; see [assets/audio/README.md](assets/audio/README.md).
