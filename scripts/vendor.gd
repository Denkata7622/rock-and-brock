extends StaticBody2D
# The smuggler: a shady merchant hidden in the Cellar's secret room.
# Walk into the counter to open the trade window (the player's movement code calls open_shop
# before the collision is tested, so you never need a separate interact key).

@export var vendor_name := "The Smuggler"
@export var subordinate := false   # a hidden agent of the smuggler in a later room

var t := 0.0


func _ready() -> void:
	add_to_group("vendor")
	global_position = GameState.snap(global_position)
	z_index = 1
	collision_layer = 1
	collision_mask = 0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


# Called by player.gd when the player tries to step into the vendor tile.
func open_shop() -> void:
	GameState.request_vendor(self)


func _draw() -> void:
	var bob := roundf(sin(t * 2.0) * 1.0)
	var o := Vector2(0, bob)

	# rug / stall shadow
	draw_ellipse_shape(Vector2(0, 10), Vector2(19, 6), Color(0.06, 0.04, 0.08, 0.55))

	# counter
	draw_rect(Rect2(-15, 2, 30, 12), Color(0.28, 0.19, 0.12))
	draw_rect(Rect2(-15, 2, 30, 3), Color(0.42, 0.3, 0.18))
	for i in 4:
		draw_line(Vector2(-13 + i * 8, 5), Vector2(-13 + i * 8, 13),
			Color(0.18, 0.12, 0.08), 1.0)

	# hooded smuggler
	var cloak := Color(0.2, 0.16, 0.2) if subordinate else Color(0.17, 0.14, 0.18)
	var eye := Color(0.5, 1.0, 0.62) if subordinate else Color(1.0, 0.78, 0.3)
	draw_circle(o + Vector2(0, -8), 9.0, Color(0.14, 0.11, 0.15))
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-11, 2), o + Vector2(-7, -10), o + Vector2(0, -15),
		o + Vector2(7, -10), o + Vector2(11, 2),
	]), cloak)
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-6, -8), o + Vector2(0, -14), o + Vector2(6, -8),
	]), Color(0.3, 0.24, 0.28))
	# eyes
	var glow := 0.55 + 0.45 * sin(t * 3.0)
	draw_circle(o + Vector2(-2.5, -7), 1.4, Color(eye, glow))
	draw_circle(o + Vector2(2.5, -7), 1.4, Color(eye, glow))

	# wares on the counter: a coin stack and a flask
	draw_circle(Vector2(-8, 0), 3.0, Color(0.95, 0.76, 0.22))
	draw_circle(Vector2(-8, -2), 3.0, Color(1.0, 0.88, 0.4))
	draw_rect(Rect2(5, -4, 5, 6), Color(0.4, 0.7, 0.45))
	draw_rect(Rect2(6, -7, 3, 3), Color(0.45, 0.35, 0.3))

	# speech hint
	draw_string(ThemeDB.fallback_font, Vector2(-15, -22), "TRADE",
		HORIZONTAL_ALIGNMENT_CENTER, 30, 9, Color(1.0, 0.86, 0.42, 0.95))


func draw_ellipse_shape(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(points, color)
