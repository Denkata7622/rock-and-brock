extends Control
# Reusable settings overlay. Used by the main menu and by the pause menu.

signal closed

const ControlsMenu := preload("res://scripts/controls_menu.gd")

var display_option: OptionButton
var resolution_option: OptionButton
var difficulty_option: OptionButton
var difficulty_desc: Label
var vsync_check: CheckButton
var lighting_check: CheckButton
var hardcore_check: CheckButton
var volume_slider: HSlider
var volume_value: Label
var shake_slider: HSlider
var shake_value: Label
var controls_button: Button
var back_button: Button
var controls_menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.78)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(460, 340)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16, 0.99)
	style.border_color = Color(0.45, 0.45, 0.52)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	root.add_child(title)

	# everything below the title scrolls, so new options never push the buttons off screen
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	display_option = OptionButton.new()
	display_option.add_item("Windowed")
	display_option.add_item("Fullscreen")
	display_option.item_selected.connect(func(i: int):
		Settings.set_fullscreen(i == 1)
		_sync())
	box.add_child(_row("Display", display_option))

	resolution_option = OptionButton.new()
	for res in Settings.RESOLUTIONS:
		resolution_option.add_item("%d x %d" % [res.x, res.y])
	resolution_option.item_selected.connect(func(i: int):
		Settings.set_resolution(Settings.RESOLUTIONS[i])
		_sync())
	box.add_child(_row("Resolution", resolution_option))

	difficulty_option = OptionButton.new()
	for name in Settings.DIFFICULTY_NAMES:
		difficulty_option.add_item(name)
	difficulty_option.item_selected.connect(func(i: int):
		Settings.set_difficulty(i)
		_sync())
	box.add_child(_row("Difficulty", difficulty_option))

	difficulty_desc = Label.new()
	difficulty_desc.add_theme_font_size_override("font_size", 10)
	difficulty_desc.modulate = Color(1, 1, 1, 0.62)
	difficulty_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(difficulty_desc)

	vsync_check = CheckButton.new()
	vsync_check.text = "On"
	vsync_check.toggled.connect(func(on: bool): Settings.set_vsync(on))
	box.add_child(_row("VSync", vsync_check))

	lighting_check = CheckButton.new()
	lighting_check.text = "On"
	lighting_check.toggled.connect(func(on: bool): Settings.set_lighting(on))
	box.add_child(_row("Mood lighting", lighting_check))

	hardcore_check = CheckButton.new()
	hardcore_check.text = "Off"
	hardcore_check.toggled.connect(func(on: bool): Settings.set_hardcore(on))
	box.add_child(_row("Hardcore mode", hardcore_check))
	var hardcore_hint := Label.new()
	hardcore_hint.text = "Dying wipes the run and restarts at room 1."
	hardcore_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hardcore_hint.modulate = Color(1, 0.62, 0.55, 0.8)
	hardcore_hint.add_theme_font_size_override("font_size", 10)
	box.add_child(hardcore_hint)

	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.custom_minimum_size = Vector2(180, 24)
	volume_slider.value_changed.connect(func(v: float):
		Settings.set_volume(v)
		volume_value.text = "%d%%" % roundi(v * 100.0))
	volume_value = Label.new()
	volume_value.custom_minimum_size = Vector2(40, 0)
	volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_row("Master volume", _with_value(volume_slider, volume_value)))

	shake_slider = HSlider.new()
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.5
	shake_slider.step = 0.05
	shake_slider.custom_minimum_size = Vector2(180, 24)
	shake_slider.value_changed.connect(func(v: float):
		Settings.set_shake(v)
		shake_value.text = "%d%%" % roundi(v * 100.0))
	shake_value = Label.new()
	shake_value.custom_minimum_size = Vector2(40, 0)
	shake_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_row("Screen shake", _with_value(shake_slider, shake_value)))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(buttons)

	controls_button = Button.new()
	controls_button.text = "Controls"
	controls_button.custom_minimum_size = Vector2(110, 30)
	controls_button.pressed.connect(func(): controls_menu.open())
	buttons.add_child(controls_button)

	var reset := Button.new()
	reset.text = "Reset"
	reset.custom_minimum_size = Vector2(90, 30)
	reset.pressed.connect(func():
		Settings.reset_defaults()
		_sync())
	buttons.add_child(reset)

	back_button = Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(90, 30)
	back_button.pressed.connect(close)
	buttons.add_child(back_button)

	var hint := Label.new()
	hint.text = "Changes save automatically"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.add_theme_font_size_override("font_size", 10)
	root.add_child(hint)

	controls_menu = ControlsMenu.new()
	add_child(controls_menu)
	controls_menu.closed.connect(_sync)

	if OS.has_feature("web"):
		display_option.disabled = true
		resolution_option.disabled = true


func _row(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(118, 0)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


func _with_value(control: Control, value_label: Label) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(control)
	box.add_child(value_label)
	return box


func open() -> void:
	_sync()
	visible = true
	back_button.grab_focus()


func close(silent: bool = false) -> void:
	if controls_menu != null:
		controls_menu.close()
	visible = false
	if not silent:
		closed.emit()


func _sync() -> void:
	display_option.select(1 if Settings.fullscreen else 0)
	resolution_option.select(Settings.resolution_index())
	resolution_option.disabled = Settings.fullscreen or OS.has_feature("web")
	difficulty_option.select(Settings.difficulty)
	difficulty_desc.text = Settings.difficulty_description()
	vsync_check.set_pressed_no_signal(Settings.vsync)
	vsync_check.text = "On" if Settings.vsync else "Off"
	lighting_check.set_pressed_no_signal(Settings.lighting)
	lighting_check.text = "On" if Settings.lighting else "Off"
	hardcore_check.set_pressed_no_signal(Settings.hardcore)
	hardcore_check.text = "On" if Settings.hardcore else "Off"
	volume_slider.set_value_no_signal(Settings.volume)
	volume_value.text = "%d%%" % roundi(Settings.volume * 100.0)
	shake_slider.set_value_no_signal(Settings.shake_scale)
	shake_value.text = "%d%%" % roundi(Settings.shake_scale * 100.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if controls_menu != null and controls_menu.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
