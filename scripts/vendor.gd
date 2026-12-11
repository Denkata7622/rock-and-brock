extends StaticBody2D
# Walk into the vendor to open the shop.

@export var vendor_name := "The Smuggler"
@export var subordinate := false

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


func open_shop() -> void:
	GameState.request_vendor(self)


func _draw() -> void:
	var bob := roundf(sin(t * 2.0))
	var color := Color(0.82, 1.0, 0.86) if subordinate else Color(1, 1, 1)
	# The smuggler is a one-tile prop: feet on the tile edge, nothing spilling into the
	# tile below (he used to be drawn two tiles tall on a chest-like counter).
	Art.draw_soldier(self, Rect2(-12.5, -16.0 + bob, 25, 32), color)
	draw_string(ThemeDB.fallback_font, Vector2(-15, -22), "TRADE",
		HORIZONTAL_ALIGNMENT_CENTER, 30, 9, Color(1.0, 0.86, 0.42, 0.95))
