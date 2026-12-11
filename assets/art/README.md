# Art drop-in folder

Replace or add PNGs here. The game loads them at runtime. Missing item icons fall back
to simple drawings. Use **pixel art with transparent
backgrounds** and keep the files at the listed sizes (or a multiple), then let Godot
import them and restart the game.

The project uses **Nearest** texture filtering, so pixel art stays crisp.

The free CraftPix dungeon pack in
`assets/free-2d-top-down-pixel-dungeon-asset-pack/` is sliced into this folder by
`tools/build_pack_art.py`. Re-run it after changing the pack or the crop table:

```bash
python tools/build_pack_art.py
```

The **Raven Fantasy Icons** pack in `assets/Free - Raven Fantasy Icons/` supplies the
inventory and shop icons through `tools/build_raven_icons.py`. Run it after the CraftPix
slicer so its unified icon style wins:

```bash
python tools/build_raven_icons.py
```

Both slicers need Pillow (`pip install pillow`). The generated PNGs are already checked in,
so this is only needed when you change a pack or a crop table.

Only the CraftPix pack's props, doors, chests, levers, water, fire and one
wall-column region for the pillar decor are used. Its wall faces and floor tiles
are skipped for the level map: the walls are drawn for a faux-3D projection, and
the game keeps its original checkerboard floor. The existing `wall.png` bricks and
`floor_dark/light.png` squares stay in place.

## Tiles

| File | Size | Used for |
|---|---|---|
| `wall.png` | 32×32 | wall tiles, hidden doors, secret-wall covers |
| `floor_dark.png` | 32×32 | checkerboard dark square |
| `floor_light.png` | 32×32 | checkerboard light square |

`wall.png` is used by `scenes/levels/tileset.tres` at atlas cell **(0,0)**. If you change
its size, update the TileSet and the hidden-door/secret-cover sprite regions.

## Items and pickups

Put these in `items/` at **32×32**:

```
key_gold.png  key_red.png  key_blue.png  key_green.png
key_bone.png  key_silver.png  key_ember.png
note.png      collectible.png
remote.png    rock_jr.png   bandage.png   flask.png   torch.png   torch_unlit.png
deep_flask.png  ward_rune.png  ember_tonic.png
scrap.png     bone_charm.png  relic_shard.png
coins.png
accessory_neck_deep.png  accessory_neck_ember.png  accessory_neck_vigil.png
accessory_ring_ram.png   accessory_ring_echo.png   accessory_ring_ward.png
accessory_ring_miser.png
relic_R01.png ... relic_R08.png
```

They are used by the C item wheel, inventory, key pickups, notes, relic pickups, enemy
loot drops, the relic grid and the HUD key ring. Missing icons keep their simple drawings,
so the game still runs if you delete any of them.

## Decor

Put these in `decor/` at the listed size:

```
crate.png  barrel.png  pot.png  clay_pot.png  gold.png  shield.png  ladder.png
breakable_wall.png
```

`decor.gd` uses these sprites plus two regions from the CraftPix sheets:
the torch flame from `fire_animation` and the pillar from `walls_floor`.
Rubble reuses the gold-pile sprite with a grey tint. Decor kinds are matched
by their enum index in `scripts/decor.gd` and `scripts/art.gd`.

Crates, pillars, barrels and both pot kinds are solid for every actor and
projectile. Pots and clay pots also break when the boulder or a projectile hits
them, dropping coins and sometimes an item.

## Enemies

Enemy and boss animations are generated from the **Tiny RPG Character Asset Pack 01**
Orc into `enemies/orc/`. Do not draw these by hand; rebuild them from the source pack:

```bash
python tools/build_enemy_art.py
```

| File | Frames | Cell size | Use |
|---|---|---|---|
| `enemies/orc/orc_idle.png` | 6 | 80×70 | idle loop |
| `enemies/orc/orc_walk.png` | 8 | 80×70 | walking loop |
| `enemies/orc/orc_attack01.png` | 6 | 80×70 | melee swing |
| `enemies/orc/orc_attack02.png` | 6 | 80×70 | charge attack |
| `enemies/orc/orc_hurt.png` | 4 | 80×70 | hit reaction |
| `enemies/orc/orc_death.png` | 4 | 80×70 | death |

Each strip is one horizontal row. The source 100×100 frames are cropped to a shared
40×35 stage and scaled 2× with nearest resampling, so every animation keeps the orc's
feet on the same ground line and the sprite matches the 32 px tile art. The feet sit
14 px below the enemy origin, at the bottom of its 28×28 hitbox. `scripts/enemy.gd`
plays the strips on a `Sprite2D` through `hframes`; `scripts/boss.gd` reuses them at a
larger size.

## Characters and enemies

The main character, boulder, door, chest and turret scenes still use their scene sprites.
Open the matching `.tscn` and assign your texture to the `Sprite2D`:

- `scenes/player.tscn`
- `scenes/boulder.tscn`
- `scenes/enemy.tscn` — uses the generated Orc strips
- `scenes/boss.tscn` — uses the generated Orc strips
- `scenes/turret.tscn`
- `scenes/door.tscn`
- `scenes/chest.tscn`
- `scenes/breakable_wall.tscn`

Use the existing sprite scale as a size guide.
