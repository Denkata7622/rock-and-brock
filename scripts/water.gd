extends Node2D
# Deep water tile. Blocks the player and enemy pathing, but the boulder can be pushed
# through it. A thrown Rock Jr. floats on it and registers a one-tile bridge.
#
# The animated surface and ripple details are sliced from the free CraftPix dungeon
# pack (Water_coasts_animation + water_detilazation_v2). The pack's coastline sheet is
# laid out as six 11x9-tile animation frames (2 across, 3 down); we only borrow the
# plain-water cells, because this game renders one tile at a time.

const PACK_WATER := "Water_coasts_animation"
const PACK_DETAIL := "water_detilazation_v2"
const FRAME_W := 11 * 16
const FRAME_H := 9 * 16

var _t := 0.0
var _tile := Vector2i(-999, -999)
var _seed := 0


func _ready() -> void:
	z_index = -4
	_tile = GameState.tile_of(global_position)
	_seed = absi((_tile.x * 73856093) ^ (_tile.y * 19349663))
	GameState.register_water(_tile)
	queue_redraw()


func _exit_tree() -> void:
	GameState.unregister_water(_tile)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var half := GameState.TILE / 2.0
	var px := -half
	var py := -half

	# Blue underlay keeps the pool readable under the darkness shader, then the pack's
	# animated surface sits on top with a slight lift.
	var full := Rect2(px, py, GameState.TILE, GameState.TILE)
	draw_rect(full, Color(0.035, 0.13, 0.25, 0.98))
	var frame := int(_t * 6.0) % 6
	var fx := frame % 2
	var fy := int(frame / 2)
	var base_region := Rect2(fx * FRAME_W + 16, fy * FRAME_H + 16, 16, 16)
	Art.draw_pack(self, PACK_WATER, base_region, full, Color(1.45, 1.55, 1.75, 0.9))

	# Ripple highlights: one small 16x16 window of the pack's water-detail sheet,
	# animated independently and dotted around so the surface does not pulse in sync.
	var ripple_frame := int(_t * 8.0 + float(_seed % 7) * 0.07) % 6
	if _seed % 3 != 0:
		var rcol := 2 + int(_seed / 3) % 3
		Art.draw_pack(self, PACK_DETAIL,
			Rect2(rcol * 16, ripple_frame * 16, 16, 16),
			Rect2(px, py + 5, GameState.TILE, GameState.TILE - 10),
			Color(0.8, 1.15, 1.3, 0.75))
	# Two very light, slow wave strokes so even a one-tile pool reads as liquid.
	for i in 2:
		var y := py + 10.0 + i * 11.0
		var pts := PackedVector2Array()
		for sx in range(0, GameState.TILE + 1, 4):
			pts.append(Vector2(px + sx, y + sin(_t * 2.2 + sx * 0.28 + i * 2.1) * 1.4))
		draw_polyline(pts, Color(0.55, 0.86, 1.0, 0.28), 1.0)

	# Cyan rim where the water meets stone, using the pack's water palette.
	var rim := Color(0.36, 0.76, 0.92, 0.72)
	var deep := Color(0.03, 0.11, 0.2, 0.85)
	if not _water_at(_tile + Vector2i.UP):
		draw_rect(Rect2(px, py, GameState.TILE, 4), deep)
		draw_line(Vector2(px, py + 1), Vector2(px + GameState.TILE, py + 1), rim, 1.0)
	if not _water_at(_tile + Vector2i.DOWN):
		draw_rect(Rect2(px, py + GameState.TILE - 4, GameState.TILE, 4), deep)
		draw_line(Vector2(px, py + GameState.TILE - 2),
			Vector2(px + GameState.TILE, py + GameState.TILE - 2), rim, 1.0)
	if not _water_at(_tile + Vector2i.LEFT):
		draw_rect(Rect2(px, py, 4, GameState.TILE), deep)
		draw_line(Vector2(px + 1, py), Vector2(px + 1, py + GameState.TILE), rim, 1.0)
	if not _water_at(_tile + Vector2i.RIGHT):
		draw_rect(Rect2(px + GameState.TILE - 4, py, 4, GameState.TILE), deep)
		draw_line(Vector2(px + GameState.TILE - 2, py),
			Vector2(px + GameState.TILE - 2, py + GameState.TILE), rim, 1.0)


func _water_at(tile: Vector2i) -> bool:
	return GameState.is_water(tile)
