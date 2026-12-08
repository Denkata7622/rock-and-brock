extends Node2D
# Procedural checkerboard floor, drawn behind the Walls TileMapLayer.
# Uses the dark/light blue checker pattern from the floor reference.

const TILE := 32
const DARK := Color(0.12, 0.18, 0.27)
const LIGHT := Color(0.63, 0.73, 0.82)
const GROUT := Color(0.30, 0.38, 0.48)

var rect := Rect2i(0, 0, 20, 11)


func _ready() -> void:
	z_index = -10
	var walls := get_parent().get_node_or_null("Walls")
	if walls is TileMapLayer:
		var used: Rect2i = walls.get_used_rect()
		if used.size != Vector2i.ZERO:
			rect = used
	queue_redraw()


func _draw() -> void:
	for y in rect.size.y:
		for x in rect.size.x:
			var px := (rect.position.x + x) * TILE
			var py := (rect.position.y + y) * TILE
			var col := DARK if (x + y) % 2 == 0 else LIGHT
			draw_rect(Rect2(px, py, TILE, TILE), col)
			draw_rect(Rect2(px, py, TILE, TILE), GROUT, false, 1.0)
