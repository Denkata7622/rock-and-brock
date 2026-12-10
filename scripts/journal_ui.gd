extends Control
# Journal overlay: readable lore notes and the secrets the player has discovered.
# Loadout (relics, necklaces and rings) lives in the Inventory character panel.

signal closed

const NoteReader := preload("res://scripts/note_reader.gd")

var tabs: TabContainer
var lore_box: VBoxContainer
var secret_box: VBoxContainer
var close_button: Button
var note_reader
var subtitle: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.01, 0.018, 0.84)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(710, 406)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.095, 0.085, 0.11, 0.995)
	style.border_color = Color(0.62, 0.5, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	root.add_child(title_row)
	var title := Label.new()
	title.text = "THE JOURNAL"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
	title_row.add_child(title)
	subtitle = Label.new()
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.modulate = Color(1, 1, 1, 0.5)
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(80, 28)
	close_button.pressed.connect(func(): close())
	title_row.add_child(close_button)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.62, 0.5, 0.3, 0.45)
	root.add_child(rule)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	lore_box = _make_tab("Lore")
	secret_box = _make_tab("Secrets")

	var footer := Label.new()
	footer.text = "L / Esc closes  |  click a note to read it  |  relics and jewellery are in the inventory (Tab)"
	footer.modulate = Color(1, 1, 1, 0.48)
	footer.add_theme_font_size_override("font_size", 9)
	root.add_child(footer)

	note_reader = NoteReader.new()
	add_child(note_reader)


func _make_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func open() -> void:
	_refresh()
	visible = true
	tabs.current_tab = 0
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	if note_reader != null:
		note_reader.close(true)
	visible = false
	if not silent:
		closed.emit()


func reading_note() -> bool:
	return note_reader != null and note_reader.visible


func close_note() -> void:
	if note_reader != null:
		note_reader.close()


func _refresh() -> void:
	_clear(lore_box)
	_clear(secret_box)
	subtitle.text = "NOTES %d   RELICS %d/%d   SECRETS %d" % [
		GameState.notes.size(), GameState.collectibles.size(),
		GameState.RELIC_DEFS.size(), GameState.secrets.size()]
	_build_lore()
	_build_secrets()


func _build_lore() -> void:
	var intro := Label.new()
	intro.text = ("Pages pulled out of the prison's walls and ledgers. Click one to read it; "
		+ "the game pauses while the page is open.")
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 10)
	intro.modulate = Color(1, 1, 1, 0.52)
	lore_box.add_child(intro)
	if GameState.notes.is_empty():
		_add_empty(lore_box, "No notes collected yet. They are scattered off the main path.")
		return
	for i in GameState.notes.size():
		_add_note_card(GameState.notes[i], i)


func _add_note_card(note: Dictionary, index: int) -> void:
	var text := str(note.get("text", "")).strip_edges()
	var title := GameState.note_title(note, index)
	var preview := text
	if preview.length() > 88:
		preview = preview.substr(0, 85).strip_edges() + "..."
	var button := Button.new()
	button.text = "NOTE %d   %s\n%s" % [index + 1, title, preview]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Color(0.96, 0.9, 0.76))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.82))
	var note_copy: Dictionary = note.duplicate()
	button.pressed.connect(func(): note_reader.open(str(note_copy.get("id", "")),
		str(note_copy.get("text", ""))))
	lore_box.add_child(button)


func _build_secrets() -> void:
	var head := Label.new()
	head.text = "SECRETS DISCOVERED: %d" % GameState.secrets.size()
	head.add_theme_font_size_override("font_size", 13)
	head.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	secret_box.add_child(head)
	var hint := Label.new()
	hint.text = ("Every sealed chamber hides a relic, a ring or a cache. Hidden doors are "
		+ "disguised as wall; some need the smuggler's bone, silver or ember keys.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 10)
	hint.modulate = Color(1, 1, 1, 0.55)
	secret_box.add_child(hint)
	if GameState.secrets.is_empty():
		_add_empty(secret_box, "No secret chambers discovered yet.")
		return
	for secret in GameState.secrets:
		var label := Label.new()
		label.text = "âœ¦ " + str(secret.get("name", "Hidden chamber"))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		secret_box.add_child(label)


func _add_empty(parent: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 11)
	label.modulate = Color(1, 1, 1, 0.5)
	parent.add_child(label)


func _clear(box: VBoxContainer) -> void:
	for c in box.get_children():
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if note_reader != null and note_reader.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
