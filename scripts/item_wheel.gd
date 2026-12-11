extends Control
# Hold C: the item wheel (hotbar). A semi-transparent donut cut into six equal sectors.
# Point at a sector and release C to use it. A locked item only arms itself and waits for
# a left click or Enter. The contents are managed in the Inventory.

signal committed(index: int)

const SECTORS := 6
const INNER_RATIO := 0.47

var selected := 0
var keyboard_mode := false   # arrows picked the sector; ignore the mouse until it moves


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open() -> void:
	selected = clampi(GameState.wheel_selected, 0, SECTORS - 1)
	keyboard_mode = false
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func commit() -> void:
	visible = false
	GameState.commit_wheel_selection(selected)
	committed.emit(selected)


func sector_for_offset(offset: Vector2) -> int:
	if offset.length() < 0.001:
		return selected
	# Degrees measured clockwise from straight up, so sector 0 is the top sector.
	var degrees := rad_to_deg(atan2(offset.x, -offset.y))
	return clampi(int(floor(fposmod(degrees + 30.0, 360.0) / 60.0)), 0, SECTORS - 1)


func _process(_delta: float) -> void:
	if not visible:
		return
	if keyboard_mode:
		queue_redraw()
		return
	var center := size / 2.0
	var offset := get_local_mouse_position() - center
	if offset.length() > _inner_radius():
		selected = sector_for_offset(offset)
	queue_redraw()


# Arrow keys step through the assigned items (empty sectors are skipped). Moving the mouse
# takes control back, so both input styles work without fighting each other.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		keyboard_mode = false
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var step := 0
	if key.keycode == KEY_LEFT or key.keycode == KEY_UP \
			or key.physical_keycode == KEY_LEFT or key.physical_keycode == KEY_UP:
		step = -1
	elif key.keycode == KEY_RIGHT or key.keycode == KEY_DOWN \
			or key.physical_keycode == KEY_RIGHT or key.physical_keycode == KEY_DOWN:
		step = 1
	if step == 0:
		return
	keyboard_mode = true
	_cycle(step)
	get_viewport().set_input_as_handled()


func _cycle(step: int) -> void:
	var filled: Array = []
	for i in SECTORS:
		if not GameState.wheel_slot_item(i).is_empty():
			filled.append(i)
	if filled.is_empty():
		return
	var pos: int = filled.find(selected)
	if pos < 0:
		pos = 0 if step > 0 else filled.size() - 1
	else:
		pos = posmod(pos + step, filled.size())
	selected = int(filled[pos])
	queue_redraw()


func _outer_radius() -> float:
	return minf(size.x, size.y) * 0.345


func _inner_radius() -> float:
	return _outer_radius() * INNER_RATIO


func _draw() -> void:
	var center := size / 2.0
	var outer := _outer_radius()
	var inner := _inner_radius()
	var mid := (outer + inner) * 0.5
	var font := ThemeDB.fallback_font

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.018, 0.44))

	# six equal donut sectors, semi-transparent so the room shows through
	for i in SECTORS:
		var start := deg_to_rad(-120.0 + i * 60.0)
		var end := start + deg_to_rad(60.0)
		var hot := i == selected
		var fill := Color(0.16, 0.13, 0.09, 0.62) if hot else Color(0.045, 0.05, 0.065, 0.56)
		draw_colored_polygon(_sector_points(center, inner, outer, start, end), fill)
		if hot:
			draw_colored_polygon(_sector_points(center, inner, outer, start, end),
				Color(1.0, 0.82, 0.38, 0.10))

	# dividing spokes and the two rims of the donut
	for i in SECTORS:
		var dir := Vector2.from_angle(deg_to_rad(-120.0 + i * 60.0))
		draw_line(center + dir * inner, center + dir * outer,
			Color(0.62, 0.56, 0.44, 0.85), 1.6)
	var ring_col := Color(0.62, 0.56, 0.44, 0.9)
	draw_arc(center, outer, 0.0, TAU, 96, ring_col, 2.0)
	draw_arc(center, inner, 0.0, TAU, 96, Color(0.5, 0.46, 0.38, 0.8), 1.5)

	for i in SECTORS:
		var angle := -90.0 + i * 60.0
		var dir := Vector2.from_angle(deg_to_rad(angle))
		var item_id := GameState.wheel_slot_item(i)
		var icon_pos := center + dir * (mid - 10.0)
		var label_pos := center + dir * (mid + 27.0)
		var hot := i == selected
		var col := Color(1.0, 0.86, 0.5) if hot else Color(0.72, 0.72, 0.78)
		if item_id.is_empty():
			draw_string(font, label_pos + Vector2(-45, 3), "EMPTY",
				HORIZONTAL_ALIGNMENT_CENTER, 90, 8,
				Color(1, 1, 1, 0.22 if not hot else 0.4))
			continue
		_draw_item_icon(item_id, icon_pos, 1.45, Color(1, 1, 1, 1) if not item_id == "torch"
			else Color(1.0, 0.95, 0.82) if GameState.torch_lit else Color(0.72, 0.72, 0.78))
		draw_string(font, label_pos + Vector2(-46, 3), _short_label(item_id),
			HORIZONTAL_ALIGNMENT_CENTER, 92, 8, col)
		var locked := GameState.wheel_item_locked(item_id)
		if locked:
			_draw_lock(icon_pos + Vector2(15, -16), Color(1.0, 0.62, 0.3))
		_draw_count(item_id, icon_pos, font)

	# the donut hole in the middle
	draw_circle(center, inner - 1.0, Color(0.015, 0.017, 0.024, 0.55))
	draw_arc(center, inner, 0.0, TAU, 96, Color(0.5, 0.46, 0.38, 0.75), 1.5)
	_draw_center_readout(center, inner, font)

	draw_string(font, center + Vector2(-190, -outer - 18.0), "HOLD C  ·  POINT  ·  RELEASE",
		HORIZONTAL_ALIGNMENT_CENTER, 380, 11, Color(0.9, 0.86, 0.74, 0.92))
	draw_string(font, center + Vector2(-190, -outer - 3.0),
		"ITEM WHEEL  ·  MANAGE IN INVENTORY (TAB)",
		HORIZONTAL_ALIGNMENT_CENTER, 380, 8, Color(1, 1, 1, 0.42))
	draw_string(font, center + Vector2(-190, outer + 30.0),
		"ARROWS SELECT ITEM  ·  CLICK / ENTER ON A LOCKED ITEM USES IT",
		HORIZONTAL_ALIGNMENT_CENTER, 380, 8, Color(1, 1, 1, 0.42))


func _draw_center_readout(center: Vector2, inner: float, font: Font) -> void:
	var item_id := GameState.wheel_slot_item(selected)
	var width := inner * 1.7
	draw_string(font, center + Vector2(-width * 0.5, -inner * 0.32), "SECTOR %d / %d" % [
		selected + 1, SECTORS], HORIZONTAL_ALIGNMENT_CENTER, width, 8,
		Color(1, 1, 1, 0.5))
	if item_id.is_empty():
		draw_string(font, center + Vector2(-width * 0.5, 6), "EMPTY",
			HORIZONTAL_ALIGNMENT_CENTER, width, 16, Color(1, 1, 1, 0.55))
		draw_string(font, center + Vector2(-width * 0.5, 24), "assign it in the Inventory",
			HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(1, 1, 1, 0.4))
		return
	draw_string(font, center + Vector2(-width * 0.5, 6), GameState.wheel_item_label(item_id),
		HORIZONTAL_ALIGNMENT_CENTER, width, 15, Color(1.0, 0.9, 0.62))
	if GameState.wheel_item_locked(item_id):
		draw_string(font, center + Vector2(-width * 0.5, 24), "LOCKED · CLICK / ENTER TO USE",
			HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(1.0, 0.55, 0.32))
	else:
		draw_string(font, center + Vector2(-width * 0.5, 24), "RELEASE C TO USE",
			HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(0.6, 0.9, 0.72))
	var note := _item_note(item_id)
	if not note.is_empty():
		draw_string(font, center + Vector2(-width * 0.5, 39), note,
			HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(1, 1, 1, 0.55))


func _item_note(item_id: String) -> String:
	match item_id:
		"remote":
			return "READY" if GameState.remote_ready() else "RECHARGING %.1fs" % GameState.remote_cd
		"rock_jr":
			return "READY" if GameState.rock_jr_ready else "OUT · use again to call back"
		"bandage":
			return "HEALS 1 HP  ·  %d LEFT" % GameState.item_count("bandage")
		"flask":
			return "RESTORES STAMINA  ·  %d LEFT" % GameState.item_count("flask")
		"torch":
			return "LIT" if GameState.torch_lit else "OUT"
		"deep_flask":
			return "+100 STAMINA  ·  %d LEFT" % GameState.item_count("deep_flask")
		"ward_rune":
			return "NEXT HIT BLOCKED  ·  %d LEFT" % GameState.item_count("ward_rune")
		"ember_tonic":
			return "HEALS 2 HP  ·  %d LEFT" % GameState.item_count("ember_tonic")
		_:
			return ""


func _short_label(item_id: String) -> String:
	match item_id:
		"remote":
			return "REMOTE"
		"rock_jr":
			return "ROCK JR."
		"bandage":
			return "BANDAGE"
		"torch":
			return "TORCH"
		"flask":
			return "FLASK"
		"deep_flask":
			return "DEEP"
		"ward_rune":
			return "WARD"
		"ember_tonic":
			return "EMBER"
		_:
			return item_id.to_upper()


func _draw_count(item_id: String, pos: Vector2, font: Font) -> void:
	var text := ""
	match item_id:
		"remote":
			if GameState.remote_cd > 0.0:
				text = "%ds" % ceili(GameState.remote_cd)
		"rock_jr":
			if not GameState.rock_jr_ready:
				text = "OUT"
		"bandage", "flask", "deep_flask", "ward_rune", "ember_tonic":
			var n := GameState.item_count(item_id)
			if n > 1:
				text = str(n)
	if text.is_empty():
		return
	draw_string(font, pos + Vector2(4, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		Color(1.0, 0.9, 0.62, 0.95))


func _draw_item_icon(item_id: String, p: Vector2, s: float, tint: Color) -> void:
	var tex_id := item_id
	if item_id == "torch":
		tex_id = "torch" if GameState.torch_lit else "torch_unlit"
		tint = Color.WHITE
	var tex := Art.item_texture(tex_id)
	if tex != null:
		draw_texture_rect(tex, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false, tint)
		return
	match item_id:
		"remote":
			draw_rect(Rect2(p + Vector2(-6, -10) * s, Vector2(12, 20) * s),
				tint * Color(0.18, 0.18, 0.24, 1.0))
			draw_rect(Rect2(p + Vector2(-5, -9) * s, Vector2(10, 18) * s),
				tint * Color(0.32, 0.32, 0.42, 1.0))
			draw_rect(Rect2(p + Vector2(-2, -7) * s, Vector2(4, 4) * s),
				Color(0.9, 0.2, 0.2))
			draw_line(p + Vector2(4, -9) * s, p + Vector2(8, -15) * s,
				tint * Color(0.7, 0.7, 0.8, 1.0), 1.0 * s)
			draw_circle(p + Vector2(8, -16) * s, 1.5 * s, Color(1.0, 0.35, 0.35))
		"rock_jr":
			var rock := PackedVector2Array([
				p + Vector2(-7, 4) * s, p + Vector2(-5, -5) * s, p + Vector2(2, -8) * s,
				p + Vector2(8, -2) * s, p + Vector2(7, 5) * s, p + Vector2(0, 8) * s,
			])
			draw_colored_polygon(rock, tint * Color(0.6, 0.6, 0.66, 1.0))
			draw_line(p + Vector2(-3, -3) * s, p + Vector2(2, -5) * s,
				Color(0.9, 0.9, 0.95, 0.9), 1.0 * s)
		"bandage":
			draw_rect(Rect2(p + Vector2(-9, -7) * s, Vector2(18, 14) * s),
				Color(0.92, 0.88, 0.78))
			draw_rect(Rect2(p + Vector2(-8, -6) * s, Vector2(16, 12) * s),
				Color(0.96, 0.93, 0.84), false, 1.0)
			draw_rect(Rect2(p + Vector2(-2, -7) * s, Vector2(4, 14) * s),
				tint * Color(0.8, 0.15, 0.15, 1.0))
			draw_rect(Rect2(p + Vector2(-7, -2) * s, Vector2(14, 4) * s),
				tint * Color(0.8, 0.15, 0.15, 1.0))
		"flask":
			draw_rect(Rect2(p + Vector2(-3, -11) * s, Vector2(6, 5) * s),
				Color(0.45, 0.35, 0.3))
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(-8, -6) * s, p + Vector2(8, -6) * s,
				p + Vector2(6, 10) * s, p + Vector2(-6, 10) * s,
			]), Color(0.35, 0.55, 0.35))
			draw_rect(Rect2(p + Vector2(-6, 2) * s, Vector2(12, 7) * s),
				Color(0.45, 0.95, 0.45))
		"torch":
			UIIcons.draw_torch(self, p, GameState.torch_lit, 1.5)


func _draw_lock(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 6)), col)
	draw_arc(p + Vector2(0, -1), 3.0, PI, TAU, 8, col, 1.2)
	draw_rect(Rect2(p + Vector2(-1, 1), Vector2(2, 2)), Color(0.08, 0.06, 0.05))


func _sector_points(center: Vector2, inner: float, outer: float,
		start: float, end: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		var a := lerpf(start, end, float(i) / float(steps))
		points.append(center + Vector2.from_angle(a) * outer)
	for i in steps + 1:
		var a := lerpf(end, start, float(i) / float(steps))
		points.append(center + Vector2.from_angle(a) * inner)
	return points
