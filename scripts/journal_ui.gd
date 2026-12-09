extends Control
# Journal overlay: collected lore, collectibles, and discovered secrets.

signal closed

var tabs: TabContainer
var lore_box: VBoxContainer
var collectible_box: VBoxContainer
var secret_box: VBoxContainer
var close_button: Button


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
	panel.custom_minimum_size = Vector2(600, 340)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.1, 0.13, 0.99)
	style.border_color = Color(0.5, 0.43, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	root.add_child(title_row)
	var title := Label.new()
	title.text = "JOURNAL"
	title.add_theme_font_size_override("font_size", 22)
	title_row.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(80, 28)
	close_button.pressed.connect(func(): close())
	title_row.add_child(close_button)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)

	lore_box = _make_tab("Lore")
	collectible_box = _make_tab("Collectibles")
	secret_box = _make_tab("Secrets")

	var footer := Label.new()
	footer.text = "L / Esc to close  |  Lore notes, relics, and secret chambers"
	footer.modulate = Color(1, 1, 1, 0.55)
	footer.add_theme_font_size_override("font_size", 10)
	root.add_child(footer)


func _make_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func open() -> void:
	_refresh()
	visible = true
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	visible = false
	if not silent:
		closed.emit()


func _refresh() -> void:
	_clear(lore_box)
	_clear(collectible_box)
	_clear(secret_box)

	if GameState.notes.is_empty():
		_add_line(lore_box, "No lore notes collected yet.", Color(1, 1, 1, 0.55))
	for note in GameState.notes:
		_add_line(lore_box, "— " + str(note.get("text", "")), Color(0.9, 0.86, 0.74))

	var relic_bonus := GameState.relic_hp_bonus()
	_add_line(collectible_box, "Relic blessing: +%d max HP" % relic_bonus,
		Color(0.98, 0.84, 0.42))
	var until := GameState.relics_until_blessing()
	if until > 0:
		_add_line(collectible_box, "%d more relic%s for the next +1 max HP" % [
			until, "" if until == 1 else "s"], Color(1, 1, 1, 0.58))
	else:
		_add_line(collectible_box, "Maximum relic blessing reached.",
			Color(1, 1, 1, 0.58))
	if GameState.collectibles.is_empty():
		_add_line(collectible_box, "No collectibles found yet.", Color(1, 1, 1, 0.55))
	for item in GameState.collectibles:
		_add_line(collectible_box, "◆ " + str(item.get("label", "Relic")),
			Color(0.95, 0.78, 0.35))

	_add_line(secret_box, "Secrets discovered: %d" % GameState.secrets.size(),
		Color(0.7, 0.9, 1.0))
	_add_line(secret_box, "Every sealed chamber hides a relic or a cache.",
		Color(1, 1, 1, 0.58))
	if GameState.secrets.is_empty():
		_add_line(secret_box, "No secret chambers discovered yet.", Color(1, 1, 1, 0.55))
	for secret in GameState.secrets:
		_add_line(secret_box, "✦ " + str(secret.get("name", "Hidden chamber")),
			Color(0.65, 0.85, 1.0))


func _clear(box: VBoxContainer) -> void:
	for c in box.get_children():
		c.queue_free()


func _add_line(box: VBoxContainer, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 12)
	label.modulate = color
	box.add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
