extends Control
# Rebindable controls overlay. Opened from the Settings menu.
# Click a key button, then press the key you want. Esc cancels the capture.
#
# Arrow keys stay bound to the movement actions and Shift stays bound to the kick as
# fixed second bindings, so a bad rebind can never leave the player stuck.

signal closed

var rows := {}
var listening := ""
var reset_button: Button
var back_button: Button
var hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.82)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(430, 322)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16, 0.99)
	style.border_color = Color(0.45, 0.45, 0.52)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var title := Label.new()
	title.text = "CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	root.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)

	for entry in Settings.BINDABLE_ACTIONS:
		var action: String = entry[0]
		var label_text: String = entry[1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var label := Label.new()
		label.text = label_text
		label.custom_minimum_size = Vector2(150, 24)
		row.add_child(label)

		var button := Button.new()
		button.custom_minimum_size = Vector2(120, 24)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_start_listening.bind(action))
		row.add_child(button)

		list.add_child(row)
		rows[action] = button

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(buttons)

	reset_button = Button.new()
	reset_button.text = "Reset controls"
	reset_button.custom_minimum_size = Vector2(150, 28)
	reset_button.pressed.connect(func():
		Settings.reset_bindings()
		listening = ""
		_refresh())
	buttons.add_child(reset_button)

	back_button = Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(110, 28)
	back_button.pressed.connect(close)
	buttons.add_child(back_button)

	hint = Label.new()
	hint.text = "Arrow keys and Shift always stay bound as second options."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.55)
	hint.add_theme_font_size_override("font_size", 10)
	root.add_child(hint)


func _start_listening(action: String) -> void:
	listening = action
	_refresh()


func _refresh() -> void:
	for action in rows.keys():
		var button: Button = rows[action]
		if action == listening:
			button.text = "Press a key…"
		else:
			button.text = Settings.binding_name(action)


func open() -> void:
	listening = ""
	_refresh()
	visible = true
	back_button.grab_focus()


func close() -> void:
	if not visible:
		return
	listening = ""
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or listening.is_empty():
		return
	if not (event is InputEventKey):
		return
	if not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode == KEY_ESCAPE:
		listening = ""
		_refresh()
		return
	if event.physical_keycode == KEY_NONE:
		return
	Settings.set_binding(listening, int(event.physical_keycode))
	listening = ""
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and listening.is_empty() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
