extends Control
# HUD key ring. Always shows the four room-key colours, and adds a slot for every
# smuggler key (bone / silver / ember) the player is carrying. Counts come from
# GameState.all_key_counts(), so permanent keys survive between rooms.

const KEY_ORDER := ["gold", "red", "blue", "green"]

var counts := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	counts = {}


func set_counts(new_counts: Dictionary) -> void:
	counts = new_counts.duplicate()
	queue_redraw()


func _visible_order() -> Array:
	var order: Array = KEY_ORDER.duplicate()
	for id in GameState.SPECIAL_KEYS:
		if int(counts.get(id, 0)) > 0:
			order.append(id)
	return order


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var order := _visible_order()
	var slot_w := size.x / float(maxi(order.size(), 1))
	var icon_scale := clampf(slot_w / 26.0, 0.45, 1.0)
	for i in order.size():
		var id: String = order[i]
		var n := int(counts.get(id, 0))
		var rect := Rect2(Vector2(i * slot_w, 0.0), Vector2(slot_w - 2.0, size.y))
		draw_rect(rect, Color(0.065, 0.07, 0.09, 0.94))
		draw_rect(rect, Color(0.26, 0.27, 0.33, 0.85), false, 1.0)

		var col: Color = GameState.KEY_COLORS.get(id, Color(1, 0.85, 0.3))
		if n <= 0:
			col = col.darkened(0.5)
			col.a = 0.65
		var icon := Art.item_texture("key_" + id)
		if icon != null:
			var s := 20.0 * icon_scale
			draw_texture_rect(icon, Rect2(rect.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)),
				false, Color(1, 1, 1, 0.7 if n <= 0 else 1.0))
		else:
			UIIcons.draw_key(self, rect.get_center() + Vector2(0, -1), col, icon_scale)

		if n > 0:
			var text := "x%d" % n
			var font := ThemeDB.fallback_font
			var pos := Vector2(rect.position.x + 2.0, rect.end.y - 2.0)
			draw_string(font, pos + Vector2(1, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0, 0, 0, 0.9))
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(1, 0.96, 0.82))
