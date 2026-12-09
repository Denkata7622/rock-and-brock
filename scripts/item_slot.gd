extends Control
# One Minecraft-style inventory slot. Draws a key or a lore note.

signal pressed(slot)

var kind := ""
var item_id := ""
var count := 0
var note_text := ""
var selected := false
var cooldown_ratio := 0.0
var cooldown_text := ""
var hotkey := ""
var item_lit := true   # used by the carried torch icon


func _ready() -> void:
	custom_minimum_size = Vector2(40, 40)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func set_item(new_kind: String, id: String, amount: int, text: String = "") -> void:
	kind = new_kind
	item_id = id
	count = amount
	note_text = text
	queue_redraw()


func set_cooldown(ratio: float, text: String = "") -> void:
	cooldown_ratio = clampf(ratio, 0.0, 1.0)
	cooldown_text = text
	queue_redraw()


func set_lit(value: bool) -> void:
	if item_lit == value:
		return
	item_lit = value
	queue_redraw()


func clear_item() -> void:
	kind = ""
	item_id = ""
	count = 0
	note_text = ""
	selected = false
	item_lit = true
	queue_redraw()


func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(self)
		accept_event()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.11, 0.11, 0.13, 0.96))
	draw_rect(rect, Color(0.38, 0.38, 0.44), false, 1.0)
	if selected:
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(1.0, 0.82, 0.25), false, 2.0)

	var center := size / 2.0
	var art_id := item_id if kind == "key" else kind
	if kind == "key":
		art_id = "key_" + item_id
	elif kind == "loot":
		art_id = item_id
	var tex := Art.item_texture(art_id)
	if tex != null:
		draw_texture_rect(tex, Rect2(center - Vector2(13, 13), Vector2(26, 26)), false)
	elif kind == "key":
		var col: Color = GameState.KEY_COLORS.get(item_id, Color(1.0, 0.85, 0.3))
		UIIcons.draw_key(self, center, col)
	elif kind == "note":
		draw_rect(Rect2(center + Vector2(-9, -11), Vector2(18, 22)), Color(0.9, 0.86, 0.72))
		draw_rect(Rect2(center + Vector2(-9, -11), Vector2(18, 22)), Color(0.45, 0.38, 0.25), false, 1.0)
		for i in 4:
			draw_line(center + Vector2(-5, -6 + i * 4), center + Vector2(5, -6 + i * 4),
				Color(0.35, 0.3, 0.22), 1.0)
	elif kind == "remote":
		draw_rect(Rect2(center + Vector2(-6, -10), Vector2(12, 20)), Color(0.18, 0.18, 0.24))
		draw_rect(Rect2(center + Vector2(-5, -9), Vector2(10, 18)), Color(0.32, 0.32, 0.42))
		draw_rect(Rect2(center + Vector2(-2, -7), Vector2(4, 4)), Color(0.9, 0.2, 0.2))
		draw_line(center + Vector2(4, -9), center + Vector2(8, -15), Color(0.7, 0.7, 0.8), 1.0)
		draw_circle(center + Vector2(8, -16), 1.5, Color(1.0, 0.35, 0.35))
	elif kind == "rock_jr":
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-7, 4), center + Vector2(-5, -5), center + Vector2(2, -8),
			center + Vector2(8, -2), center + Vector2(7, 5), center + Vector2(0, 8),
		]), Color(0.6, 0.6, 0.66))
		draw_line(center + Vector2(-3, -3), center + Vector2(2, -5), Color(0.9, 0.9, 0.95), 1.0)
	elif kind == "bandage":
		draw_rect(Rect2(center + Vector2(-9, -8), Vector2(18, 16)), Color(0.85, 0.8, 0.7))
		draw_rect(Rect2(center + Vector2(-8, -7), Vector2(16, 14)), Color(0.95, 0.92, 0.84), false, 1.0)
		draw_rect(Rect2(center + Vector2(-2, -7), Vector2(4, 14)), Color(0.8, 0.15, 0.15))
		draw_rect(Rect2(center + Vector2(-7, -2), Vector2(14, 4)), Color(0.8, 0.15, 0.15))
	elif kind == "flask":
		draw_rect(Rect2(center + Vector2(-3, -11), Vector2(6, 5)), Color(0.45, 0.35, 0.3))
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-8, -6), center + Vector2(8, -6),
			center + Vector2(6, 10), center + Vector2(-6, 10),
		]), Color(0.35, 0.55, 0.35))
		draw_rect(Rect2(center + Vector2(-6, 2), Vector2(12, 7)), Color(0.45, 0.95, 0.45))
	elif kind == "torch":
		UIIcons.draw_torch(self, center, item_lit)
	elif kind == "loot":
		UIIcons.draw_loot(self, center, item_id)

	if hotkey != "":
		draw_string(ThemeDB.fallback_font, Vector2(3, 11), hotkey,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 0.8))

	if cooldown_ratio > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * cooldown_ratio)),
			Color(0, 0, 0, 0.62))
		if cooldown_text != "":
			draw_string(ThemeDB.fallback_font, Vector2(3, size.y - 5), cooldown_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.85, 0.5))

	if count > 1:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(size.x - 17, size.y - 4), str(count),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))
