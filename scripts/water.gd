extends Node2D
# Deep water tile. Blocks the player and enemy pathing, but the boulder can be pushed
# through it. A thrown Rock Jr. floats on it and registers a one-tile bridge.

var _t := 0.0
var _tile := Vector2i(-999, -999)


func _ready() -> void:
	z_index = -4
	_tile = GameState.tile_of(global_position)
	GameState.register_water(_tile)
	queue_redraw()


func _exit_tree() -> void:
	GameState.unregister_water(_tile)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var half := GameState.TILE / 2.0
	var r := Rect2(Vector2(-half, -half), Vector2(GameState.TILE, GameState.TILE))
	draw_rect(r, Color(0.05, 0.16, 0.28, 0.96))
	# slow, offset wave lines give the surface a readable direction
	for i in 3:
		var y := -half + 8.0 + i * 8.0
		var pts := PackedVector2Array()
		for x in range(0, GameState.TILE + 1, 4):
			var py := y + sin(_t * 2.2 + x * 0.32 + i * 1.7) * 1.5
			pts.append(Vector2(-half + x, py))
		draw_polyline(pts, Color(0.35, 0.62, 0.9, 0.32 + i * 0.08), 1.0)
	# a lighter rim so pools read against the checkerboard floor
	draw_rect(r, Color(0.22, 0.4, 0.62, 0.45), false, 1.0)
