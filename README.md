# Rock & Brock

A 12-room puzzle-action game about dragging a cranked-up boulder through a prison.

The game runs at an 800×450 internal resolution and opens in a 1600×900 window (a crisp 2× scale). The 640×352 room is rendered top-left. The bottom-left corner holds a segmented **HP bar** (3 base cells, up to 7 with all relics) and a **key ring** of coloured and smuggler-key icons with counts; stamina, grab mode, **level/XP**, **coins** and the dial readout run along the bottom where the player already looks. There is no icon hotbar and no rotary dial gauge: the **C wheel** is the hotbar, and the dial is read as text. The right sidebar holds the room title, PA/lore messages, **HOSTILES / ROOM CLEAR** gate readout, boss bar and timer. The **Inventory (Tab)** holds consumables, keys, enemy loot, jewellery and the relic collection, with a Dark Souls-style character panel for equipping a necklace and two rings. Lore notes and discovered secrets live in the **Journal (L)**, where every note is a clickable page. Picking a note up opens the same reading overlay and pauses the game. Settings can change the window resolution, fullscreen, VSync, difficulty, master volume, and screen-shake strength; changes save to `user://settings.cfg`.

## Controls

- **WASD / arrows** — move one tile per tap; hold to run
- **Q** — grab the boulder (any dial). Dragging and pulling are free: a grabbed rock moves one tile and costs no stamina, whatever the dial is set to. Holding Q auto-grabs the moment the rock is in reach, and catches a boulder mid-slide (including ricochets). If a caught rock would stop nose-to-nose with you, it settles one tile back along its slide.
- **Ctrl** — toggle Q reach between corners + sides (8-way) and sides only (4-way)
- **R** — rotate the boulder 90° around you, instantly. Pure repositioning: no damage, no stamina, no animation. The turn is applied on whole tiles, so an R tapped while running fires at the end of that step and always orbits the tile you are actually standing on (never one you have already left). The rock lands on a slot you can still grab; if clockwise is blocked it tries the other side, and if both sides are blocked it stays put.
- **Shift / E** — power kick: fixed 2-tile launch and 3 damage, costs 18 stamina. Works from a side or a corner tip, so diagonal kicks are allowed. A kick also smashes cracked/breakable walls.
- **Hold F** — power dial: slow-motion wheel; **Up/Down = ±5**, **Left/Right = ∓1**, hover or release to lock in
- **Hold C** — item wheel (hotbar): six sectors; point at one and release to use it. **Arrow keys** step through the assigned items. Locked sectors only arm the item and wait for a **left click / Enter** (clicking a locked sector while the wheel is open uses it immediately)
- **T** — remote targeting: press T, then a direction. The boulder moves using the current dial and its stamina cost (10s cooldown); right-click also aims while held
- **Tab / I** — inventory, where items are dragged between free backpack slots, the six wheel sectors and the character slots, and wheel sectors are locked
- **Esc** — pause
- **L** — journal
- **X** — restart the room

## Power dial and stamina

There are no crank charges anymore. Hold **F** to slow the game and open the power dial
wheel. Hover a number with the mouse, or use the arrow keys (up/down jump ±5, left/right step
±1), then release F to lock it in. Higher dials hit **much** harder and unlock more boulder
abilities, but cost more stamina.

**Stamina capacity comes from room progression and hidden relics only.** You start room 1
with **20 max stamina**; the room floor raises the base (20 → 22 → 25 → 28 → 32 → 36 → 42 →
48 → 54 → 60 → 66 → 72). Every one of the **eight hidden relics** also adds **+3 max
stamina**, and two of them add more on top. Levelling up no longer grants stamina or max HP:
it heals 1 HP and refills 20 stamina, then gets out of the way. Accessory necklaces and rings
can raise the cap further. Every room starts at full stamina, and the HUD, power wheel and
inventory all show the current cap.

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
3 damage. It also **smashes cracked walls**, so a masonry puzzle can be opened even when the
dial is too low for a dial-5 push. Use the dial when you need reach, room control or real
damage; use the kick for instant positioning, breaking a wall, or finishing off a weakened
enemy when stamina is short.

## XP, loot and the smuggler

Every enemy you kill grants **XP**. The bottom bar tracks your level; each level-up heals
1 HP and restores 20 stamina, but it does **not** raise max stamina or max HP any more. Those
come from room progression, the eight hidden relics, and the necklaces/rings you equip.
Difficulty modifiers and elite brutes give more XP. Levels and XP are saved with the run.

Enemies drop **coins** and sometimes random loot: **scrap metal**, **soul charms**,
**relic shards**, bandages and stamina flasks. Walk over a drop to collect it. The loot
appears in the backpack and can be **sold** to the **Smuggler** in the Cellar's secret
room (level 8, behind the hidden door opened by the lever in the top-right room). Walk into
the smuggler to open the trade window:

- **Buy** — bandages, flasks, **Deepdraughts** (+100 stamina), **Ward Runes** (absorb the
  next hit this room, up to 3), **Ember Tonics** (heal 2 HP), and **three real smuggler
  keys**: Bone, Silver and Ember. Each key opens a **hidden locked door** later in the run
  (the strongbox in the Cellar, the silver vault in the Antechamber, and the ember vault in
  the Vault). The keys persist between rooms. The smuggler also sells a **Ring of the
  Miser** (+50% coin drops).
- **Sell** — scrap, soul charms, relic shards, spare bandages and flasks for coins.
- **Barter** — item-for-item deals (for example 2 scrap → 1 bandage, or a relic shard →
  20 coins) that work even when you have no coins.

The shop pauses the world. Esc or Tab closes it. The first time you deal with the smuggler
he unlocks his **ledger**, which lets you sell loot directly from the backpack anywhere in
the run. Because coins keep dropping after level 8, the smuggler has **hidden subordinates**
in the Antechamber, the Vault and the Furnace, so late-run coins are never dead weight.
Buying and bartering still require a shop. Nothing in the base game requires buying anything:
the smuggler is an optional sink (and the keys are optional secrets).

## Relics, necklaces and rings

The eight hidden relics are spread across levels 2, 4, 5, 7, 8, 9, 10 and 11. Each grants
**+3 max stamina** and a named power (boulder damage, kick damage, regeneration, a flat
stamina bonus, a shorter dial-11 exhaustion, a faster remote, a room ward, or a bigger
stamina bonus). Every **2 relics** also adds +1 permanent max HP, capped at +4: all eight
relics turn the health bar into its full **7-cell** form. The bar always shows all seven
cells; the ones above your current cap stay locked and hatched until the relics unlock them.

The late vaults hide **necklaces and rings**; equip one necklace and two rings in the
Inventory. Its character panel shows a full-figure doll with a necklace slot and two ring
slots, and the eight relic slots beneath it. Drag an accessory from the backpack onto the
character slot you want it in; drag it back to the backpack to take it off.
They stack with relics:

| Jewellery | Slot | Power |
|---|---|---|
| Necklace of the Deep | Necklace | +12 max stamina |
| Necklace of Embers | Necklace | +20% boulder damage |
| Necklace of the Vigil | Necklace | +35% stamina regeneration |
| Ring of the Ram | Ring | +2 power-kick damage |
| Ring of Echoes | Ring | Remote recharges 4s faster |
| Ring of the Second Wind | Ring | One fatal hit per room leaves you at 1 HP |
| Ring of the Miser | Ring | +50% coins from enemy drops (sold by the smuggler) |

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
**caught mid-slide** by holding Q next to it — the slide stops and the rock settles on the
nearest tile. If the catch would leave it nose-to-nose with you (for example a ricochet
coming back down the lane you are standing in), it **settles one tile back along its
slide** instead of stopping in your hands. Screen shake uses a smooth trauma-style decay
instead of per-frame random jitter: light Q bumps are subtle, while heavy dial 9/10/11
impacts, kicks, player damage and boss deaths move the camera noticeably. The
**Screen-shake strength** setting scales all of it.

## Settings

Open **Settings** from the main menu or the pause menu:

- Display: Windowed / Fullscreen
- Resolution: 1600×900, 1920×1080, 2560×1440, 1280×720, 1024×576
- Difficulty: Easy / Normal / Hard / Ultra Hard / Hardcore
- VSync
- Mood lighting: the cinematic darkness overlay (torches and the player are the light sources)
- **Hardcore** is the fifth difficulty: Ultra Hard combat with no respawn — one death wipes
  the run, clears the save, and restarts at room 1
- Master volume
- Screen-shake strength
- **Controls**: click a key, press the key you want. Arrow keys stay bound as movement
  secondaries and Shift as a second kick, so a bad rebind can never lock you out. One key
  drives one action: rebinding a key that is already in use takes it from the other action.

Settings apply immediately and are stored in `user://settings.cfg`.

## Saves

The run saves itself every time a room starts — one slot, `user://save.cfg`. It stores the
room you reached, lore notes, relics, discovered secrets, items, coins, XP/level, purchases
from the smuggler, equipped jewellery, **persistent smuggler keys**, whether the smuggler's
ledger is unlocked, whether your torch is lit, and which chests are already open. The main
menu then shows **Continue (room N of 12)**; **New game** starts over. Rooms always begin at
full HP, so health is not part of the save. Finishing room 12 clears the slot. On the
**Hardcore** difficulty, dying clears the slot and starts a fresh run at room 1.

Version 1 saves are migrated: room, coins, notes, XP and backpack progress are kept, while
the redesigned hidden relics, secrets and chest flags reset. Old settings files with the
standalone Hardcore checkbox enabled are migrated to the Hardcore difficulty.

## Darkness

Every room is dimmed by a shader overlay with a soft vignette. Light pools come from the
player, the player's carried torch (use the **C wheel** to light or put it out), and from wall
torches (`decor` kind 1, three per room), so rooms read as lit islands in the dark and the
dial raises a faint red heat in the shade. **A lit torch is also a beacon:** guards and
tracking turrets spot you from 1.8× farther away, so putting it out is sometimes the safer
play. Turn the overlay off with **Mood lighting** in Settings for a flat, fully readable map.

### Difficulty

- **Easy** — weaker enemies (75% HP), slower movement, longer telegraphs, faster stamina recovery. The HP cap is still 7.
- **Normal** — the baseline.
- **Hard** — tougher enemies (140% HP), 20% faster movement, 25% shorter attack cooldowns, 20% shorter telegraphs, 20% shorter invulnerability, and slower stamina recovery. Bishops gain +2 range.
- **Ultra Hard** — brutal enemies and bosses (185% HP), roughly 43% faster movement, 40% shorter attack cooldowns, 38% shorter telegraphs and invulnerability, and 40% slower stamina recovery. Bishops gain +3 range.
- **Hardcore** — uses every Ultra Hard combat multiplier and adds **no respawn**: death clears the save and restarts the run at room 1.

Hardcore is a difficulty choice just like Easy, Normal, Hard and Ultra Hard. Switching to it
mid-run does not reset anything by itself; the next death does.

No single enemy hit can remove more than **1 HP**, even from bosses, bishops, charges or
bolts, so every hit is one readable cell on the health bar.

Difficulty changes to enemy HP apply to newly spawned enemies; player invulnerability, speed, telegraphs, and cooldowns update immediately. The 7-cell HP cap never changes.

## Content

- 12 levels built around multi-step puzzles: timed gate runs with permanent return doors, boulder-weighted plates that hold doors open, breakable walls that double as shortcuts (or can be power-kicked), water chokepoints bridged by Rock Jr., hidden wall doors, keyed hidden vaults, and multi-room camera transitions.
- Hand-placed enemies in every room, tuned in `tools/generate_levels.py`: hunters, ambushers and guards. Normal enemies are melee/charge only; their old ranged attacks are gone.
- Elite brutes from room 3 onward: gold aura, larger sprite, always-visible health bar and 14–48 HP. They are normal melee archetypes with a much bigger health pool.
- **XP levels and enemy loot:** kills grant XP, levels heal/refill stamina (no permanent stat growth), and enemies drop coins plus random scrap/soul charms/relic shards. The **Smuggler's Den** vendor sits in the Cellar's secret room with Buy/Sell/Barter tabs; hidden subordinates trade in later rooms.
- **Exits are sealed until every enemy is dead**, with a HOSTILES/ROOM CLEAR readout in the sidebar.
- Bishops, turrets and the final boss keep their special ranged patterns; only the normal enemy archetypes lost ranged attacks.
- Three wall torches per room (`TORCH_SPOTS` in the generator) feeding the darkness overlay.
- **8 hidden relics** (fewer than before, each with a named power) plus **7 necklaces and rings** with equip slots. Relics grant stamina and feed the permanent HP blessing: every 2 relics adds +1 max HP, capped at **4 bonus cells, for a 7 HP maximum**. Accessories are managed in the Inventory character panel.
- A gods' PA line in every room: set `pa_speaker` and `pa_line` on a level, and the HUD shows it as a subtitle when the room starts. The table lives in `tools/generate_levels.py` (`PA_LINES`).
- Discoverable secret rooms and hidden wall doors opened by levers or boulder pressure plates, plus **hidden locked doors** opened with the smuggler's Bone/Silver/Ember keys.
- Colored keys (gold, red, blue, green) for the main-path locked doors; the smuggler now sells keys for hidden doors instead.
- **C item wheel (hotbar):** hold **C** to open a semi-transparent six-sector donut, point the mouse at a sector and release to use it. The **arrow keys** cycle through the assigned items (empty sectors are skipped). Assign and lock the six sectors in the Inventory by dragging a usable item from the backpack onto a wheel sector. Locked sectors only arm the item, so a **left click or Enter** is needed before it fires — handy for bandages and flasks; clicking a locked sector while the wheel is still open fires it right away. Wheel items: Remote (10s cooldown, reduced by relics/rings; moves the boulder with the current dial), Rock Jr. (throw for 1 damage; floats on water as a bridge; blocks one projectile while held), Bandage (heal 1), Torch (carried; lights a wide area and draws enemy attention), Stamina Flask, Deepdraught, Ward Rune and Ember Tonic. The old bottom icon hotbar and the rotary dial gauge are gone.
- Inventory: holds flasks, keys, enemy loot, jewellery and the relic collection, shows live HP/stamina/XP/coin/relic/secret stats, and can activate **every** tool — heal, drink, light/extinguish the torch, throw Rock Jr., arm the remote. The backpack is a **free-form 27-slot grid**: any item can sit in any slot, empty slots stay empty, and clicking only selects/reads an item. **Drag and drop** is the only way to place things: drag the item icon onto any backpack slot to move or swap it, drag a usable item onto a sector to assign it, drag a sector onto another to swap them, drag a sector into a chosen backpack slot to clear it, drag a ring/necklace onto a character slot to wear it, and drag worn jewellery into a chosen backpack slot to unequip. Its character panel has a necklace slot and two ring slots around a full-figure doll. The **Item wheel** row is the six-sector C-wheel loadout; lock toggles per item. Lore notes live in the Journal.
- **Water tiles:** deep water blocks the player and enemy pathing. The boulder can be pushed through it, and a thrown Rock Jr. floats on the surface to form a one-tile bridge. Rock Jr. is never lost: walk over the bridge and step off, or use the C wheel near him, to call him back (the bridge clears when he leaves).
- **Pressure-plate vaults:** boulder-weighted floor plates hold linked doors open. Leave the rock on the plate, walk into the vault — take the rock off and the door closes again (it waits while something stands in the doorway).
- **Secret caches:** vaults contain one-time cache chests (2 bandages, 1 flask, 40 stamina) plus a relic or a ring/necklace.
- **Relic blessing:** every 2 relics collected permanently raises max HP (up to +4). The Inventory character panel shows every relic slot and progress toward the next blessing, including the 7 HP cap.
- Decorative props for level designers: shields, torches, rubble, crates, pillars, barrels, pots, clay pots, gold piles and ladders. Shields and torches mount to walls automatically. Solid props block the player, enemies, projectiles and the boulder; both pot kinds break when hit by the boulder or a projectile, dropping coins and sometimes an item.

Levels are generated from `tools/generate_levels.py`; edit that file and re-run it to rebuild `scenes/levels/level_01.tscn` … `level_12.tscn`. Existing lore files are not overwritten. `python tools/preview_levels.py` prints an ASCII map of every room (and its free tiles) for placing objects. To only refresh the PA lines in scenes that already exist, run `python tools/apply_pa_lines.py`.

## Wall decoration

`scenes/decor.tscn` now has a **Wall mounting** section. Turn **Wall Mounted** on and the
prop snaps to the nearest wall face, rotating so it sits flush with the wall. Drop the decor
on a wall tile and it finds the open side by itself; use **Wall Side** to force Top, Bottom,
Left or Right, or click **Attach to nearest wall** in the Inspector after moving it.

In the generator, add `wall=True` to any decor object, including decor placed directly on
wall tiles:

```python
O("decor", 0, 3, kind=0, wall=True),          # shield on the left border wall
O("decor", 9, 0, kind=1, wall=True),          # torch on the top wall
O("decor", 12, 5, kind=0, wall=True, wall_side=1),
```

The generator and validator accept wall-mounted decor on wall tiles. Wall Side is
`0=Auto, 1=Top wall, 2=Bottom wall, 3=Left wall, 4=Right wall`.

## Custom art and music

- **Art:** drop PNGs into `assets/art/` — `wall.png`, `floor_dark.png`,
  `floor_light.png`, `items/*.png`, and `decor/*.png`. Missing files use the built-in
  placeholder drawings. See [assets/art/README.md](assets/art/README.md). The free
  CraftPix dungeon pack is sliced into these folders by `tools/build_pack_art.py`:
  props, doors, chests, levers, water, fire and some key/loot icons are used, while the
  pack's wall faces and floor tiles are intentionally skipped because the walls use a
  different projection than this game's flat TileMap and the original floor is kept.
  Pack credit: CraftPix free
  2D top-down pixel dungeon asset pack; its license sits in
  `assets/free-2d-top-down-pixel-dungeon-asset-pack/license.txt`. The **Raven Fantasy
  Icons** free pack supplies every inventory/shop icon (loot, tools, keys, jewellery and
  relics); `python tools/build_raven_icons.py` slices it into `assets/art/items/`. Run
  `build_pack_art.py` first and `build_raven_icons.py` last, because the Raven pass
  intentionally overrides the CraftPix key and consumable icons for one consistent style.
- **Music:** drop OGG, MP3, or WAV files into `assets/audio/` using the `stem_1…4` names,
  or a single `main` track. FLAC is not decoded by Godot 4.7; keep the FLAC masters and run
  `python tools/convert_audio.py` (requires ffmpeg) to create OGG files. See
  [assets/audio/README.md](assets/audio/README.md).
- **Characters/enemies:** enemies and the boss use the Tiny RPG Orc sheets sliced into
  `assets/art/enemies/orc/` by `python tools/build_enemy_art.py`; the slicer crops the
  padded 100×100 source frames, aligns every animation to one ground line and scales them
  2× for the 32 px tiles. Player, boulder, turret, door and chest art still comes from the
  matching `.tscn` scenes; see [docs/ART_AUDIO.md](docs/ART_AUDIO.md).

## For the team

- Story and naming: [docs/ROCK_AND_BROCK_Lore_Bible.docx](docs/ROCK_AND_BROCK_Lore_Bible.docx). Brock is the man, Rock is the boulder, Rock Jr. is the pebble, Lithos is the Titan inside the Stone.
- Lore notes: edit `lore/*.txt`, or `tools/write_lore_notes.py` for a bulk pass.
- Level design: [docs/LEVEL_DESIGN.md](docs/LEVEL_DESIGN.md)
- Art and audio: [docs/ART_AUDIO.md](docs/ART_AUDIO.md)
- Soundtracks: drop files into `assets/audio/`; see [assets/audio/README.md](assets/audio/README.md).
