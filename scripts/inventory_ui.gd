extends Control
# Minecraft-style inventory: 27 storage slots + 9 hotbar slots, no crafting block.
# Keys and collected lore notes fill the slots; click one to read it.

signal closed

const SlotScript := preload("res://scripts/item_slot.gd")

var slots: Array = []
var selected_slot = null
var storage_grid: GridContainer
var hotbar_grid: GridContainer
var detail_title: Label
var detail_text: Label
var close_button: Button
var use_button: Button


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
	panel.custom_minimum_size = Vector2(620, 340)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16, 0.98)
	style.border_color = Color(0.45, 0.45, 0.52)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	root.add_child(title_row)
	var title := Label.new()
	title.text = "INVENTORY"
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

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	content.add_child(left)

	var backpack_label := Label.new()
	backpack_label.text = "Backpack"
	backpack_label.modulate = Color(1, 1, 1, 0.7)
	left.add_child(backpack_label)

	storage_grid = GridContainer.new()
	storage_grid.columns = 9
	storage_grid.add_theme_constant_override("h_separation", 4)
	storage_grid.add_theme_constant_override("v_separation", 4)
	left.add_child(storage_grid)
	for i in 27:
		_add_slot(storage_grid)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 8)
	left.add_child(spacer2)

	var hotbar_label := Label.new()
	hotbar_label.text = "Hotbar"
	hotbar_label.modulate = Color(1, 1, 1, 0.7)
	left.add_child(hotbar_label)

	hotbar_grid = GridContainer.new()
	hotbar_grid.columns = 9
	hotbar_grid.add_theme_constant_override("h_separation", 4)
	hotbar_grid.add_theme_constant_override("v_separation", 4)
	left.add_child(hotbar_grid)
	for i in 9:
		_add_slot(hotbar_grid)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(172, 0)
	right.add_theme_constant_override("separation", 6)
	content.add_child(right)

	var details_label := Label.new()
	details_label.text = "Details"
	details_label.modulate = Color(1, 1, 1, 0.7)
	right.add_child(details_label)

	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 16)
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(detail_title)

	detail_text = Label.new()
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_text.add_theme_font_size_override("font_size", 12)
	detail_text.custom_minimum_size = Vector2(172, 170)
	detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(detail_text)

	use_button = Button.new()
	use_button.text = "Use"
	use_button.custom_minimum_size = Vector2(120, 28)
	use_button.visible = false
	use_button.pressed.connect(_use_selected)
	right.add_child(use_button)

	var footer := Label.new()
	footer.text = "Esc / Tab / I to close  |  click an item to inspect"
	footer.modulate = Color(1, 1, 1, 0.55)
	footer.add_theme_font_size_override("font_size", 11)
	root.add_child(footer)


func _add_slot(grid: GridContainer) -> void:
	var slot := SlotScript.new()
	slot.pressed.connect(_on_slot_pressed)
	grid.add_child(slot)
	slots.append(slot)


func open() -> void:
	visible = true
	_refresh()
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	visible = false
	if not silent:
		closed.emit()


func _refresh() -> void:
	var storage_items: Array = []
	var hotbar_items: Array = []
	if GameState.has_remote:
		hotbar_items.append({"kind": "remote", "id": "remote", "count": 1, "text": ""})
	hotbar_items.append({"kind": "rock_jr", "id": "rock_jr",
		"count": 1 if GameState.rock_jr_ready else 0, "text": ""})
	var bandages := GameState.item_count("bandage")
	if bandages > 0:
		hotbar_items.append({"kind": "bandage", "id": "bandage", "count": bandages, "text": ""})

	var flasks := GameState.item_count("flask")
	if flasks > 0:
		storage_items.append({"kind": "flask", "id": "flask", "count": flasks, "text": ""})
	for c in ["gold", "red", "blue", "green"]:
		var n := GameState.key_count(c)
		if n > 0:
			storage_items.append({"kind": "key", "id": c, "count": n, "text": ""})
	for note in GameState.notes:
		storage_items.append({
			"kind": "note",
			"id": str(note.get("id", "")),
			"count": 1,
			"text": str(note.get("text", "")),
		})

	for i in slots.size():
		var slot = slots[i]
		var item = null
		if i < 27:
			if i < storage_items.size():
				item = storage_items[i]
		else:
			var hi := i - 27
			if hi < hotbar_items.size():
				item = hotbar_items[hi]
		if item != null:
			slot.set_item(item["kind"], item["id"], item["count"], item["text"])
			slot.set_selected(false)
		else:
			slot.clear_item()

	selected_slot = null
	if not storage_items.is_empty():
		_select_slot(slots[0])
	elif not hotbar_items.is_empty():
		_select_slot(slots[27])
	else:
		use_button.visible = false
		detail_title.text = "Empty"
		detail_text.text = "Nothing collected yet.\n\nKeys open locked doors. Lore notes are scattered around the prison."


func _on_slot_pressed(slot) -> void:
	if slot.kind.is_empty():
		return
	_select_slot(slot)


func _select_slot(slot) -> void:
	for s in slots:
		s.set_selected(s == slot)
	selected_slot = slot
	use_button.visible = false
	if slot.kind == "key":
		detail_title.text = "%s Key" % slot.item_id.capitalize()
		detail_text.text = "Opens doors marked %s.\n\nCarrying: %d" % [slot.item_id, slot.count]
	elif slot.kind == "note":
		detail_title.text = "Lore Note"
		detail_text.text = slot.note_text
	elif slot.kind == "remote":
		detail_title.text = "Remote"
		detail_text.text = "Moves the boulder one tile.\n\nHold right-click, then a direction.\n\nRecharges in 10s."
	elif slot.kind == "rock_jr":
		detail_title.text = "Rock Jr."
		detail_text.text = ("Throw with 2. Deals 1 damage.\n\n"
			+ "Blocks one projectile while held, then drops.\n\nWalk over it to pick it up.")
		if not GameState.rock_jr_ready:
			detail_text.text = "Currently on the ground.\n\nWalk over it to pick it up."
	elif slot.kind == "bandage":
		detail_title.text = "Bandage"
		detail_text.text = "Heals 1 HP.\n\nPress 3 or Use."
		use_button.visible = true
	elif slot.kind == "flask":
		detail_title.text = "Stamina Flask"
		detail_text.text = "Restores 50 stamina.\n\nUse this button."
		use_button.visible = true
	else:
		detail_title.text = "Empty"
		detail_text.text = ""


func _use_selected() -> void:
	if selected_slot == null:
		return
	if selected_slot.kind == "bandage":
		if not GameState.use_bandage():
			detail_text.text = "Heals 1 HP.\n\nHP is already full."
			return
	elif selected_slot.kind == "flask":
		if not GameState.use_flask():
			return
	else:
		return
	_refresh()
