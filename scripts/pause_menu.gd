extends Control
# Pause overlay. The HUD owns the tree pause/unpause; this only shows the buttons.

signal resume_pressed
signal inventory_pressed
signal journal_pressed
signal settings_pressed
signal menu_pressed
signal quit_pressed

var resume_button: Button
var inventory_button: Button
var journal_button: Button
var settings_button: Button
var menu_button: Button
var quit_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(280, 340)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16, 0.98)
	style.border_color = Color(0.45, 0.45, 0.52)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	box.add_child(spacer)

	resume_button = _button(box, "Resume", "resume_pressed")
	inventory_button = _button(box, "Inventory", "inventory_pressed")
	journal_button = _button(box, "Journal", "journal_pressed")
	settings_button = _button(box, "Settings", "settings_pressed")
	menu_button = _button(box, "Main Menu", "menu_pressed")
	quit_button = _button(box, "Quit", "quit_pressed")

	var hint := Label.new()
	hint.text = "Esc resume | Tab bag | L journal | R rotate | X restart"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.55)
	hint.add_theme_font_size_override("font_size", 9)
	box.add_child(hint)

func _button(parent: VBoxContainer, text: String, signal_name: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(210, 32)
	b.pressed.connect(func(): emit_signal(signal_name))
	parent.add_child(b)
	return b


func open() -> void:
	visible = true
	resume_button.grab_focus()


func close() -> void:
	visible = false
