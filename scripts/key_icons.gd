extends Control
# HUD key ring: four coloured key icons (gold, red, blue, green) with how many of each
# colour the player carries. This replaces the old "Keys 2 (gold 1, red 1)" text.
# Un-held colours stay visible as dim silhouettes so the player learns the colour set.

const KEY_ORDER := ["gold", "red", "blue", "green"]

var counts := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	counts = {}


func set_counts(new_counts: Dictionary) -> void:
	counts = new_counts.duplicate()
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var slot_w := size.x / float(KEY_ORDER.size())
	for i in KEY_ORDER.size():
		var id: String = KEY_ORDER[i]
		var n := int(counts.get(id, 0))
		var rect := Rect2(Vector2(i * slot_w, 0.0), Vector2(slot_w - 2.0, size.y))
		draw_rect(rect, Color(0.065, 0.07, 0.09, 0.94))
		draw_rect(rect, Color(0.26, 0.27, 0.33, 0.85), false, 1.0)

		var col: Color = GameState.KEY_COLORS.get(id, Color(1, 0.85, 0.3))
		if n <= 0:
			col = col.darkened(0.5)
			col.a = 0.65
		UIIcons.draw_key(self, rect.get_center() + Vector2(0, -1), col, 0.72)

		if n > 0:
			var text := "x%d" % n
			var font := ThemeDB.fallback_font
			var pos := Vector2(rect.position.x + 3.0, rect.end.y - 2.0)
			draw_string(font, pos + Vector2(1, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
				Color(0, 0, 0, 0.9))
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
				Color(1, 0.96, 0.82))
