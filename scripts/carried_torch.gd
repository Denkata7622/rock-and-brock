extends Node2D
# The torch Brock carries in his free hand. It is always visible; the flame only burns
# while GameState.torch_lit is true. The darkness overlay widens the light pool around the
# player when this torch is lit (scripts/darkness.gd), and 4 toggles it from the hotbar.

var lit := true
var _t := 0.0


func _ready() -> void:
	z_index = 2
	lit = GameState.has_torch and GameState.torch_lit
	GameState.torch_changed.connect(_on_torch_changed)
	queue_redraw()


func _on_torch_changed(is_lit: bool) -> void:
	lit = is_lit
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	# a small sway so the torch feels hand-held rather than glued to the sprite
	rotation = -0.12 + sin(_t * 2.1) * 0.06
	queue_redraw()


func _draw() -> void:
	# wooden handle and wrapped head
	draw_line(Vector2(0, 5), Vector2(1, -7), Color(0.3, 0.19, 0.1), 4.0)
	draw_line(Vector2(0, 5), Vector2(1, -7), Color(0.55, 0.36, 0.18), 2.0)
	draw_line(Vector2(-2, -6), Vector2(4, -6), Color(0.2, 0.13, 0.07), 2.0)

	if not lit:
		# charred wick and a thin wisp of smoke
		draw_circle(Vector2(1, -9), 2.0, Color(0.16, 0.13, 0.12))
		var smoke_y := -14.0 - fmod(_t * 8.0, 12.0)
		draw_circle(Vector2(2.0 + sin(_t * 1.7) * 2.0, smoke_y), 2.4,
			Color(0.55, 0.55, 0.6, 0.09))
		draw_circle(Vector2(3.0 + sin(_t * 1.7 + 1.0) * 2.0, smoke_y - 6.0), 3.0,
			Color(0.55, 0.55, 0.6, 0.05))
		return

	var flicker := 1.0 + 0.16 * sin(_t * 13.0) + 0.07 * sin(_t * 29.0 + 1.3)
	var tip := Vector2(1, -12)
	# warm halo; the real lighting is the shader light pool
	draw_circle(tip, 12.0 * flicker, Color(1.0, 0.6, 0.18, 0.07))
	draw_circle(tip, 7.0 * flicker, Color(1.0, 0.72, 0.28, 0.12))
	# outer and inner flame, leaning with the sway
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-4.5, 2), tip + Vector2(-1.0, -11.0 * flicker),
		tip + Vector2(4.5, 1), tip + Vector2(1.0, 3),
	]), Color(1.0, 0.43, 0.08, 0.95))
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-2.2, 1), tip + Vector2(0.0, -7.0 * flicker),
		tip + Vector2(2.2, 1),
	]), Color(1.0, 0.88, 0.45))
