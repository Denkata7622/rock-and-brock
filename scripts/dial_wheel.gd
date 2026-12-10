extends Control
# Hold F: slow-motion power wheel. Pick a dial with the mouse or movement keys.

signal committed(value: int)

const START_ANGLE := 135.0
const END_ANGLE := 405.0

var selected := 1
var keyboard_mode := false   # arrows picked the dial; ignore the mouse until it moves


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = get_viewport().get_visible_rect().size
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open() -> void:
	selected = clampi(GameState.dial, 1, GameState.max_dial)
	keyboard_mode = false
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func commit() -> void:
	GameState.set_dial(selected)
	committed.emit(selected)
	visible = false


func _process(_delta: float) -> void:
	if not visible:
		return
	if keyboard_mode:
		queue_redraw()
		return
	var center := size / 2.0
	var mouse := get_local_mouse_position()
	var offset := mouse - center
	if offset.length() > 24.0:
		var deg := rad_to_deg(atan2(offset.y, offset.x))
		if deg < START_ANGLE:
			deg += 360.0
		var t := clampf((deg - START_ANGLE) / (END_ANGLE - START_ANGLE), 0.0, 1.0)
		selected = clampi(roundi(t * 10.0) + 1, 1, GameState.max_dial)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		keyboard_mode = false
	var step := 0
	if event.is_action_pressed("move_up"):
		step = 5
	elif event.is_action_pressed("move_down"):
		step = -5
	elif event.is_action_pressed("move_right"):
		step = 1
	elif event.is_action_pressed("move_left"):
		step = -1
	if step == 0:
		return
	keyboard_mode = true
	selected = clampi(selected + step, 1, GameState.max_dial)
	get_viewport().set_input_as_handled()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var center := size / 2.0
	var radius: float = minf(size.x, size.y) * 0.40
	var font := ThemeDB.fallback_font
	var afford := GameState.can_afford_value(selected)
	var hot := Color(1.0, 0.95, 0.55) if afford else Color(1.0, 0.25, 0.2)
	if selected == GameState.MAX_DIAL:
		hot = Color(1.0, 0.18, 0.1)

	draw_circle(center, radius + 18.0, Color(0.03, 0.03, 0.05, 0.92))
	draw_circle(center, radius + 10.0, Color(0.10, 0.10, 0.14, 0.96))
	draw_arc(center, radius + 4.0, deg_to_rad(START_ANGLE), deg_to_rad(END_ANGLE),
		96, Color(0.55, 0.5, 0.4, 0.8), 2.0)

	for i in 11:
		var f := float(i) / 10.0
		var a := deg_to_rad(lerpf(START_ANGLE, END_ANGLE, f))
		var dir := Vector2.from_angle(a)
		var num := i + 1
		var allowed := num <= GameState.max_dial
		var value_afford := allowed and GameState.can_afford_value(num)
		var col := Color(0.45, 0.45, 0.5) if not allowed else (
			Color(1, 0.95, 0.55) if value_afford else Color(0.95, 0.28, 0.22))
		if num == GameState.MAX_DIAL:
			col = Color(1.0, 0.2, 0.12)
		if num == selected:
			col = hot
		draw_line(center + dir * (radius - 5.0), center + dir * radius,
			col, 3.0 if num == selected else 1.5)
		var pos := center + dir * (radius - 34.0)
		if num == selected:
			draw_circle(pos, 22.0, Color(hot, 0.18))
			draw_arc(pos, 22.0, 0.0, TAU, 24, hot, 2.0)
		draw_string(font, pos + Vector2(-9 if num < 10 else -14, 7), str(num),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20 if num == selected else 13, col)

	var cost := GameState.dial_stamina_cost(selected)
	var cost_text := "ALL STAMINA + 5s LOCK" if selected == GameState.MAX_DIAL else "COST %d STAMINA" % int(cost)
	cost_text += "   DMG %d" % GameState.dial_damage(selected)
	var bonus := GameState.dial_bonus(selected)
	if bonus > 0:
		cost_text += "   BONUS +%d" % bonus
	draw_string(font, center + Vector2(-92, -10), "POWER DIAL",
		HORIZONTAL_ALIGNMENT_CENTER, 184, 15, Color(0.85, 0.8, 0.68))
	draw_string(font, center + Vector2(-30, 30), str(selected),
		HORIZONTAL_ALIGNMENT_CENTER, 60, 42, hot)
	draw_string(font, center + Vector2(-140, 50), cost_text,
		HORIZONTAL_ALIGNMENT_CENTER, 280, 10,
		Color(1.0, 0.42, 0.32) if selected == GameState.MAX_DIAL else Color(0.85, 0.85, 0.9))
	draw_string(font, center + Vector2(-160, 68),
		"%s \u2014 %s" % [GameState.dial_ability(selected), GameState.dial_ability_note(selected)],
		HORIZONTAL_ALIGNMENT_CENTER, 320, 10,
		Color(1.0, 0.38, 0.26) if selected == GameState.MAX_DIAL else Color(1.0, 0.82, 0.45))
	draw_string(font, center + Vector2(-110, 88),
		"STAMINA %d / %d" % [int(GameState.stamina), int(GameState.max_stamina())],
		HORIZONTAL_ALIGNMENT_CENTER, 220, 10, Color(0.7, 0.8, 0.9))
	if GameState.stamina_lock > 0.0:
		draw_string(font, center + Vector2(-100, 106),
			"EXHAUSTED %.1fs" % GameState.stamina_lock,
			HORIZONTAL_ALIGNMENT_CENTER, 200, 11, Color(1.0, 0.35, 0.25))
	if selected == GameState.MAX_DIAL:
		draw_string(font, center + Vector2(-150, 124),
			"The forbidden technique stops time. The screen burns red.",
			HORIZONTAL_ALIGNMENT_CENTER, 300, 9, Color(1.0, 0.32, 0.24))
	else:
		draw_string(font, center + Vector2(-160, 124),
			"Grab (Q) drags the rock for free at any dial  |  Ctrl changes Q reach",
			HORIZONTAL_ALIGNMENT_CENTER, 340, 9, Color(0.72, 0.72, 0.8))
	draw_string(font, center + Vector2(-190, -radius - 8),
		"UP/DOWN \u00b15  \u00b7  LEFT/RIGHT \u00b11  \u00b7  hover or release F to lock in",
		HORIZONTAL_ALIGNMENT_CENTER, 380, 10, Color(0.8, 0.8, 0.86))
