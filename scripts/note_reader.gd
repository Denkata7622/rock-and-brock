extends Control
# Shared "read a found note" overlay. Used both when a note is picked up and when the
# player clicks a note in the Journal, so the paper, type and framing always match.
# This control never touches get_tree().paused itself: the owning HUD/Journal decides
# whether the game should be frozen while it is open.

signal closed

const PAPER := Color(0.91, 0.86, 0.72)
const INK := Color(0.17, 0.13, 0.09)
const EDGE := Color(0.36, 0.28, 0.16)

var note_id := ""
var note_text := ""
var title_label: Label
var body_label: Label
var close_button: Button
var panel: Panel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.008, 0.006, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = Panel.new()
	panel.custom_minimum_size = Vector2(520, 320)
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = EDGE
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(2)
	paper.shadow_color = Color(0, 0, 0, 0.55)
	paper.shadow_size = 10
	panel.add_theme_stylebox_override("panel", paper)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	title_label = Label.new()
	title_label.text = "A NOTE, FOUND"
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.add_theme_color_override("font_color", Color(INK, 0.6))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	note_id_label(header)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(EDGE, 0.45)
	root.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.add_theme_font_size_override("font_size", 16)
	body_label.add_theme_color_override("font_color", INK)
	body_label.add_theme_constant_override("line_spacing", 6)
	scroll.add_child(body_label)

	var footer := HBoxContainer.new()
	root.add_child(footer)
	var hint := Label.new()
	hint.text = "Esc / click to put the note away"
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_color_override("font_color", Color(INK, 0.5))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	close_button = Button.new()
	close_button.text = "Put away"
	close_button.custom_minimum_size = Vector2(100, 28)
	close_button.pressed.connect(close)
	footer.add_child(close_button)


func note_id_label(parent: HBoxContainer) -> void:
	var id_label := Label.new()
	id_label.name = "NoteId"
	id_label.add_theme_font_size_override("font_size", 9)
	id_label.add_theme_color_override("font_color", Color(INK, 0.42))
	parent.add_child(id_label)


func open(id: String, text: String) -> void:
	note_id = id
	note_text = text.strip_edges()
	if note_text.is_empty():
		note_text = "The page is blank. Whatever it said has worn away."
	var id_label := find_child("NoteId", true, false) as Label
	if id_label != null:
		id_label.text = id.to_upper() if not id.is_empty() else ""
	body_label.text = note_text
	# Aim the scroll back at the start of a new note.
	var scroll := body_label.get_parent() as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0
	visible = true
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	if not visible:
		return
	visible = false
	if not silent:
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") \
			or event.is_action_pressed("inventory") or event.is_action_pressed("journal"):
		close()
		get_viewport().set_input_as_handled()
