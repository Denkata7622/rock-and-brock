# Rock & Brock

A 12-room puzzle-action game about dragging a cranked-up boulder through a prison.

The game runs at an 800×450 internal resolution and opens in a 1600×900 window (a crisp 2× scale). The 640×352 room is rendered top-left. The bottom-left corner holds a segmented **HP bar** (with the current/max readout inside it) and a **key ring** of coloured key icons with counts; stamina, grab mode, hotbar, **level/XP**, **coins** and the dial readout/gauge run along the bottom where the player already looks. The right sidebar holds the room title, PA/lore messages, **HOSTILES / ROOM CLEAR** gate readout, boss bar and timer. The inventory holds consumables, keys and enemy loot; lore notes, relics and secrets live in the **Journal (L)**. Settings can change the window resolution, fullscreen, VSync, master volume, and screen-shake strength; changes save to `user://settings.cfg`.

## Controls

- **WASD / arrows** — move one tile per tap; hold to run
- **Q** — grab the boulder (any dial). Dragging and pulling are free: a grabbed rock moves one tile and costs no stamina, whatever the dial is set to. Holding Q auto-grabs the moment the rock is in reach, and catches a boulder mid-slide (including ricochets).
- **Ctrl** — toggle Q reach between corners + sides (8-way) and sides only (4-way)
- **Shift / E** — power kick: fixed 2-tile launch and 3 damage, costs 18 stamina. Works from a side or a corner tip, so diagonal kicks are allowed
- **Hold F** — power dial: slow-motion wheel; release to lock in a strength
- **T** — remote targeting: press T, then a direction. The boulder moves using the current dial and its stamina cost (10s cooldown); right-click also aims while held
- **1** — select Remote
- **2** — throw Rock Jr.
- **3** — use a bandage
- **4** — light or put out the carried torch (you start with it; it widens light but lets enemies spot you from farther)
- **Esc** — pause
- **Tab / I** — inventory
- **L** — journal
- **R** — restart the room

## Power dial and stamina

There are no crank charges anymore. Hold **F** to slow the game and open the power dial
wheel. Hover a number with the mouse, or use the movement/arrow keys, then release F to lock
it in. Higher dials hit **much** harder and unlock more boulder abilities, but cost more
stamina.

**Stamina capacity grows with the run.** You start room 1 with **20 max stamina**, then gain
more at each room (20 → 25 → 30 → 35 → 45 → 55 → 65 → 72 → 80 → 88 → 94 → 100). Early rooms
therefore favour the free grab and the cheap dials; the expensive dials become affordable as
the run progresses. Every room starts at full stamina, and the HUD, power wheel and inventory
all show the current cap.

| Dial | Stamina | Damage | Ability | Notes |
|---|---|---|---|---|
| 1 | 0 | 1 | PUSH | One tile per push, never costs anything |
| 2 | 3 | 3 | PUSH+ | One tile, +2 bonus damage |
| 3 | 30 | 5 | SLIDE | Slides until it hits something |
| 4 | 40 | 8 | SLIDE+ | Slide, +3 bonus damage |
| 5 | 30 | 12 | RICOCHET | Turns 90° at walls, twice |
| 6 | 40 | 16 | RICOCHET+ | Ricochet, +4 bonus damage |
| 7 | 30 | 20 | IMPACT | Hurls the boulder in an arc; impact shockwave |
| 8 | 40 | 25 | IMPACT+ | Impact, +5 bonus damage |
| 9 | 70 | 30 | BONE BREAKER | Surviving enemies move 20% slower for 3s |
| 10 | 100 | 40 | BONE BREAKER+ | Bone breaker, +10 bonus damage |
| 11 | all + 5s | 50 | FORBIDDEN | Time stops; slides until it hits something; screen burns red |

Every odd dial is a clean technique; every even dial is the same technique with bonus
damage. Dial 11's forbidden technique drains **all** stamina and locks it for 5 seconds.
The world freezes while the boulder charges before the 50-damage hit; the 60 HP final boss
survives it and must be finished. The dial never makes enemies move faster or turrets fire
faster; their speed is the same at every dial.

The dial is only charged when you **push** the rock with it. Grabbing (Q) always behaves like
dial 1 and is free, even when you move into the boulder while holding Q: a grabbed push is
one tile and never triggers the dial's slide or shot. The dial is a deliberate choice: pay
stamina for reach, damage and hard walls, or spend nothing and shove one tile at a time. The
HUD shows the ability your current dial unlocks, and the power wheel shows the cost and what
the selected dial does. **Ctrl** switches Q between grabbing from any of the eight
surrounding tiles (corners + sides) and only the four side tiles.

Your chosen dial carries between rooms, restarts, and saves. If a room's `max_dial` is
lower than the dial you are carrying, the HUD says so and lowers it to that room's highest
dial.

Stamina regenerates after a short pause. The **power kick** is separate: it always costs
18 stamina, ignores the selected dial, always launches the boulder 2 tiles, and deals a flat
3 damage. Use the dial when you need reach, room control or real damage; use the kick for
instant positioning or to finish off a weakened enemy when stamina is short.

## XP, loot and the smuggler

Every enemy you kill grants **XP**. The bottom bar tracks your level; each level-up gives
**+2 permanent max stamina** for the rest of the run, heals a little, and every second level
also grants **+1 permanent max HP**. Difficulty modifiers and elite brutes give more XP.
Levels and XP are saved with the run.

Enemies drop **coins** and sometimes random loot: **scrap metal**, **bone charms**,
**relic shards**, bandages and stamina flasks. Walk over a drop to collect it. The loot
appears in the backpack and can be **sold** to the **Smuggler** in the Cellar's secret
room (level 8, behind the hidden door opened by the lever in the top-right room). Walk into
the counter to open the trade window:

- **Buy** — bandages, flasks, coloured keys, and a one-time **Stone Heart** (+1 permanent max HP).
- **Sell** — scrap, bone charms, relic shards, spare bandages and flasks for coins.
- **Barter** — item-for-item deals (for example 2 scrap → 1 bandage, or a relic shard →
  20 coins) that work even when you have no coins.

The shop pauses the world. Esc or Tab closes it. The first time you deal with the smuggler
he unlocks his **ledger**, which lets you sell loot directly from the backpack anywhere in
the run — so coins and materials found after level 8 are never dead weight. Buying and
bartering still require the shop. Nothing in the base game requires buying anything: the
smuggler is an optional sink for the loot you collect.

## Room clear and the exit

The exit is **sealed until every enemy in the level is dead**. The sidebar shows
`HOSTILES n (exit sealed)` while anything is alive and `ROOM CLEAR (exit open)` when the
room is safe. Standing on a sealed exit pops up a live count of enemies left. Bishops,
guards, elites and the boss all count; indestructible turrets are hazards, not kills, and
do not gate the exit. Room-clear is enforced in `GameState.next_level()` as well as by
the exit itself, so no door or script can skip it.

## Grabbing feel and screen shake

Holding **Q** now refreshes the grab every frame: if the rock comes into reach while you
are running, it snap-grabs on the first possible frame. A ricocheting boulder can also be
**caught mid-slide** by holding Q next to it — the slide stops, the rock settles on the
nearest tile, and it becomes a normal grabbed rock. Screen shake uses a smooth
trauma-style decay instead of per-frame random jitter: light Q bumps are subtle, while
heavy dial 9/10/11 impacts, kicks, player damage and boss deaths move the camera
noticeably. The **Screen-shake strength** setting scales all of it.

## Settings

Open **Settings** from the main menu or the pause menu:

- Display: Windowed / Fullscreen
- Resolution: 1600×900, 1920×1080, 2560×1440, 1280×720, 1024×576
- Difficulty: Easy / Normal / Hard
- VSync
- Mood lighting: the cinematic darkness overlay (torches and the player are the light sources)
- **Hardcore mode**: dying wipes the run, clears the save, and restarts at room 1
- Master volume
- Screen-shake strength
- **Controls**: click a key, press the key you want. Arrow keys stay bound as movement
  secondaries and Shift as a second kick, so a bad rebind can never lock you out. One key
  drives one action: rebinding a key that is already in use takes it from the other action.

Settings apply immediately and are stored in `user://settings.cfg`.

## Saves

The run saves itself every time a room starts — one slot, `user://save.cfg`. It stores the
room you reached, permanent Max-HP pickups, lore notes, collectibles, secrets, items,
coins, XP/level, purchases from the smuggler, whether the smuggler's ledger is unlocked,
whether your torch is lit, and which chests are already open. The main menu then shows **Continue (room N of 12)**; **New game** starts
over. Rooms always begin at full HP, so health is not part of the save. Finishing room 12
clears the slot. In **Hardcore mode**, dying clears the slot and starts a fresh run at
room 1.

## Darkness

Every room is dimmed by a shader overlay with a soft vignette. Light pools come from the
player, the player's carried torch (press **4** to light or put it out), and from wall
torches (`decor` kind 1, three per room), so rooms read as lit islands in the dark and the
dial raises a faint red heat in the shade. **A lit torch is also a beacon:** guards and
tracking turrets spot you from 1.8× farther away, so putting it out is sometimes the safer
play. Turn the overlay off with **Mood lighting** in Settings for a flat, fully readable map.

### Difficulty

- **Easy** — 4 HP, weaker enemies (75% HP), slower movement, longer telegraphs, faster stamina recovery.
- **Normal** — the baseline.
- **Hard** — tougher enemies (140% HP), 20% faster movement, 25% shorter attack cooldowns, 20% shorter telegraphs, 20% shorter invulnerability, and slower stamina recovery. Bishops gain +2 range.

No single enemy hit can remove more than **1 HP**, even from bosses, bishops, charges or
bolts, so every hit is one readable cell on the health bar.

Difficulty changes to enemy HP apply to newly spawned enemies; player HP, speed, telegraphs, and cooldowns update immediately.

## Content

- 12 levels, including multi-room camera transitions, locked rooms, secret chambers, levers, boulder pressure plates, breakable walls, turrets, a diagonal-sniping bishop enemy, and a final boss.
- Extra enemies in every room, tuned in `REINFORCEMENTS` in `tools/generate_levels.py`: hunters, ambushers and guards. Normal enemies are now melee/charge only; their old ranged attacks are gone.
- Elite brutes from room 3 onward: gold aura, larger sprite, always-visible health bar and 14-48 HP. They are normal melee archetypes with a much bigger health pool.
- **XP levels and enemy loot:** kills grant XP, every level raises max stamina (and every second level raises max HP), and enemies drop coins plus random scrap/bone charms/relic shards. The **Smuggler's Den** vendor sits in the Cellar's secret room with Buy/Sell/Barter tabs.
- **Exits are sealed until every enemy is dead**, with a HOSTILES/ROOM CLEAR readout in the sidebar.
- Bishops, turrets and the final boss keep their special ranged patterns; only the normal enemy archetypes lost ranged attacks.
- Three wall torches per room (`TORCH_SPOTS` in the generator) feeding the darkness overlay.
- 17 collectible lore notes plus 15 hidden relics, all tracked in the Journal (`L`); relics feed the permanent blessing track.
- A gods' PA line in every room: set `pa_speaker` and `pa_line` on a level, and the HUD shows it as a subtitle when the room starts. The table lives in `tools/generate_levels.py` (`PA_LINES`).
- Discoverable secret rooms and hidden wall doors opened by levers or boulder pressure plates, plus locked vaults opened with coloured keys.
- Colored keys (gold, red, blue, green) for locked doors.
- Hotbar: Remote (10s cooldown; moves the boulder with the current dial), Rock Jr. (throw for 1 damage; blocks one projectile while held), Bandage (heal 1), Torch (carried; lights a wide area and draws enemy attention, press 4 or click the slot to toggle).
- Inventory: holds flasks, keys and enemy loot, shows live HP/stamina/XP/coin/relic/secret stats, and can activate **every** tool — heal, drink, light/extinguish the torch, throw Rock Jr., or arm the remote. Lore notes are no longer mixed into it; they live in the Journal.
- **Water tiles:** deep water blocks the player and enemy pathing. The boulder can be pushed through it, and a thrown Rock Jr. floats on the surface to form a one-tile bridge for the rest of the room. The Antechamber's optional relic is on a water-locked island.
- **Pressure-plate vaults:** new boulder-weighted floor plates hold linked doors open. Leave the rock on the plate, walk into the vault.
- **New hidden/locked rooms:** a plate-sealed strongroom in The Vault, a debtor's cell in Crossroads, and a blue-key vault in The Gauntlet.
- **Secret caches:** each new vault contains a one-time cache chest (2 bandages, 1 flask, 40 stamina) plus a relic.
- **Relic blessing:** every 3 relics collected permanently raises max HP (up to +3). The Journal shows progress toward the next blessing.
- Decorative props for level designers: banners, torches, bones, crates, statues, cobwebs, chains, rugs, and pillars. Banners, torches, cobwebs and chains mount to walls automatically.

Levels are generated from `tools/generate_levels.py`; edit that file and re-run it to rebuild `scenes/levels/level_01.tscn` … `level_12.tscn`. Existing lore files are not overwritten. `python tools/preview_levels.py` prints an ASCII map of every room (and its free tiles) for placing objects. To only refresh the PA lines in scenes that already exist, run `python tools/apply_pa_lines.py`.

## Wall decoration

`scenes/decor.tscn` now has a **Wall mounting** section. Turn **Wall Mounted** on and the
prop snaps to the nearest wall face, rotating so it sits flush with the wall. Drop the decor
on a wall tile and it finds the open side by itself; use **Wall Side** to force Top, Bottom,
Left or Right, or click **Attach to nearest wall** in the Inspector after moving it.

In the generator, add `wall=True` to any decor object, including decor placed directly on
wall tiles:

```python
O("decor", 0, 3, kind=0, wall=True),          # banner on the left border wall
O("decor", 9, 0, kind=5, wall=True),          # cobweb on the top wall
O("decor", 12, 5, kind=1, wall=True, wall_side=1),
```

The generator and validator accept wall-mounted decor on wall tiles. Wall Side is
`0=Auto, 1=Top wall, 2=Bottom wall, 3=Left wall, 4=Right wall`.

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
