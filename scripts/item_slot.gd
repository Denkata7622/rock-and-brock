extends Control
# One Minecraft-style inventory slot. Draws a key, loot, an accessory, a relic or a note.
# Equipment slots also carry an `equip_key` (necklace / ring1 / ring2) and a placeholder.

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
var locked := false    # wheel sector: needs a click / Enter before it fires
var equip_key := ""    # "necklace" / "ring1" / "ring2" on character slots
var placeholder := ""  # dim caption for an empty equipment slot
var inventory = null   # inventory_ui.gd, used for drag-and-drop between slots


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


func set_locked(value: bool) -> void:
	if locked == value:
		return
	locked = value
	queue_redraw()


func clear_item() -> void:
	kind = ""
	item_id = ""
	count = 0
	note_text = ""
	selected = false
	item_lit = true
	locked = false
	cooldown_ratio = 0.0
	cooldown_text = ""
	placeholder = ""
	queue_redraw()


func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(self)
		accept_event()


# ---------- drag and drop ----------

func _get_drag_data(_at_position: Vector2) -> Variant:
	if kind.is_empty() or inventory == null:
		return null
	var preview = _make_drag_preview()
	set_drag_preview(preview)
	return {"source": self}


# Build a real slot with the same contents as this one and hang it under the cursor, so
# the icon itself is what the player drags around (Minecraft style).
func _make_drag_preview() -> Control:
	var slot_size := size if size.x > 0.0 and size.y > 0.0 else Vector2(40, 40)
	var preview := Control.new()
	preview.custom_minimum_size = slot_size
	preview.size = slot_size
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var ghost = get_script().new()
	ghost.custom_minimum_size = slot_size
	ghost.size = slot_size
	ghost.position = -slot_size * 0.5   # centre the icon on the cursor
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.kind = kind
	ghost.item_id = item_id
	ghost.count = count
	ghost.note_text = note_text
	ghost.equip_key = equip_key
	ghost.placeholder = placeholder
	ghost.hotkey = hotkey
	ghost.item_lit = item_lit
	ghost.locked = locked
	ghost.cooldown_ratio = cooldown_ratio
	ghost.cooldown_text = cooldown_text
	ghost.modulate = Color(1, 1, 1, 0.92)
	ghost.queue_redraw()
	# ItemSlot._ready() runs when the engine puts the preview in the tree; keep the ghost
	# transparent to the mouse and at the source slot's size.
	ghost.ready.connect(func():
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.custom_minimum_size = slot_size
		ghost.size = slot_size
	)
	preview.add_child(ghost)
	return preview


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if inventory == null or not (data is Dictionary) or not data.has("source"):
		return false
	return inventory.can_drop_item(data["source"], self)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data):
		return
	inventory.drop_item(data["source"], self)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.11, 0.11, 0.13, 0.96))
	if equip_key != "":
		# character equipment slot: warmer frame so it reads as a worn slot
		draw_rect(rect, Color(0.52, 0.42, 0.26, 0.65), false, 1.0)
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(0.3, 0.24, 0.16, 0.5), false, 1.0)
	else:
		draw_rect(rect, Color(0.38, 0.38, 0.44), false, 1.0)
	if selected:
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(1.0, 0.82, 0.25), false, 2.0)
	if locked:
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)),
			Color(1.0, 0.58, 0.24, 0.9), false, 1.0)
		_draw_lock(Vector2(size.x - 8.0, 9.0), Color(1.0, 0.68, 0.32))

	var center := size / 2.0
	if kind.is_empty() and placeholder != "":
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.5 + 3), placeholder,
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(1, 1, 1, 0.3))
	var art_id := kind
	match kind:
		"key":
			art_id = "key_" + item_id
		"loot", "consumable":
			art_id = item_id
		"torch":
			art_id = "torch" if item_lit else "torch_unlit"
		"relic":
			art_id = "relic_" + item_id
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
	elif kind == "accessory":
		var tex_acc := Art.item_texture("accessory_" + item_id)
		if tex_acc != null:
			draw_texture_rect(tex_acc, Rect2(center - Vector2(13, 13), Vector2(26, 26)), false)
		else:
			UIIcons.draw_accessory(self, center, item_id)
	elif kind == "relic":
		var rdef: Dictionary = GameState.relic_def(item_id)
		var rc := Color(rdef.get("color", Color(0.9, 0.72, 0.25)))
		draw_circle(center, 13.0, Color(rc, 0.14))
		var gem := PackedVector2Array([
			center + Vector2(0, -10), center + Vector2(8, -1),
			center + Vector2(1, 10), center + Vector2(-8, 2),
		])
		draw_colored_polygon(gem, rc)
		draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]),
			rc.darkened(0.45), 1.0)
		draw_line(center + Vector2(-3, 0), center + Vector2(3, 0), Color(1, 1, 1, 0.5), 1.0)
	elif kind == "relic_locked":
		# an undiscovered relic: a dark diamond with a question mark
		var shard := PackedVector2Array([
			center + Vector2(0, -10), center + Vector2(7, 0),
			center + Vector2(0, 10), center + Vector2(-7, 0),
		])
		draw_colored_polygon(shard, Color(0.16, 0.16, 0.2, 0.92))
		draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[0]]),
			Color(0.34, 0.34, 0.4), 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(0, center.y + 4), "?",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(1, 1, 1, 0.34))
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


func _draw_lock(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 6)), col)
	draw_arc(p + Vector2(0, 0), 3.0, PI, TAU, 8, col, 1.1)
	draw_rect(Rect2(p + Vector2(-1, 2), Vector2(2, 2)), Color(0.08, 0.06, 0.05))
