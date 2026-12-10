# Art drop-in folder

Replace or add PNGs here. The game loads them at runtime and falls back to its
procedural placeholder art if a file is missing. Use **pixel art with transparent
backgrounds** and keep the files at the listed sizes (or a multiple), then let Godot
import them and restart the game.

The project uses **Nearest** texture filtering, so pixel art stays crisp.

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
note.png      collectible.png
remote.png    rock_jr.png   bandage.png   flask.png   torch.png
scrap.png     bone_charm.png  relic_shard.png
```

They are used by the C item wheel, inventory, key pickups, notes, relic pickups and enemy
loot drops.

## Decor

Put these in `decor/` at **32×32**:

```
banner.png  torch.png  bones.png  crate.png  statue.png
cobweb.png  chains.png  rug.png   pillar.png
```

## Characters and enemies

The main character/enemy/boulder/door/chest scenes still use their scene sprites.
Open the matching `.tscn` and assign your texture to the `Sprite2D`:

- `scenes/player.tscn`
- `scenes/boulder.tscn`
- `scenes/enemy.tscn`
- `scenes/boss.tscn`
- `scenes/turret.tscn`
- `scenes/door.tscn`
- `scenes/chest.tscn`
- `scenes/breakable_wall.tscn`

Use the existing sprite scale as a size guide.
