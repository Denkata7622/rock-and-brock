extends Control
# Inventory: 27 storage slots + 9 quick slots. Holds consumables and keys; lore notes
# and relics live in the Journal (L). Every usable item can be activated from here.

signal closed

const SlotScript := preload("res://scripts/item_slot.gd")

var slots: Array = []
var selected_slot = null
var storage_grid: GridContainer
var hotbar_grid: GridContainer
var detail_title: Label
var detail_text: Label
var stats_label: Label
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
	panel.custom_minimum_size = Vector2(640, 390)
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
	hotbar_label.text = "Quick slots"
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
	right.custom_minimum_size = Vector2(190, 0)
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
	detail_text.custom_minimum_size = Vector2(190, 128)
	detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(detail_text)

	stats_label = Label.new()
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.add_theme_font_size_override("font_size", 10)
	stats_label.custom_minimum_size = Vector2(190, 78)
	stats_label.modulate = Color(0.82, 0.88, 0.95, 0.9)
	right.add_child(stats_label)

	use_button = Button.new()
	use_button.text = "Use"
	use_button.custom_minimum_size = Vector2(120, 28)
	use_button.visible = false
	use_button.pressed.connect(_use_selected)
	right.add_child(use_button)

	var footer := Label.new()
	footer.text = ("Esc / Tab / I to close  |  select an item, then Use  |  "
		+ "Lore notes and relics live in the Journal (L)")
	footer.modulate = Color(1, 1, 1, 0.55)
	footer.add_theme_font_size_override("font_size", 10)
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
	if GameState.has_torch:
		hotbar_items.append({"kind": "torch", "id": "torch", "count": 1,
			"text": "", "lit": GameState.torch_lit})

	var flasks := GameState.item_count("flask")
	if flasks > 0:
		storage_items.append({"kind": "flask", "id": "flask", "count": flasks, "text": ""})
	# Enemy loot: everything in the backpack that is not a consumable/key above.
	var loot_ids: Array = []
	for id in GameState.item_counts.keys():
		var item_id := str(id)
		if item_id in ["bandage", "flask"]:
			continue
		if GameState.item_count(item_id) > 0:
			loot_ids.append(item_id)
	loot_ids.sort()
	for item_id in loot_ids:
		storage_items.append({"kind": "loot", "id": item_id,
			"count": GameState.item_count(item_id), "text": ""})
	for c in ["gold", "red", "blue", "green"]:
		var n := GameState.key_count(c)
		if n > 0:
			storage_items.append({"kind": "key", "id": c, "count": n, "text": ""})

	_refresh_stats()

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
			slot.set_lit(bool(item.get("lit", true)))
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
		detail_text.text = ("Nothing collected yet.\n\nFlasks and keys appear here. "
			+ "Lore notes, relics and secrets are in the Journal (L).")


func _refresh_stats() -> void:
	var relics := GameState.collectibles.size()
	var bonus := GameState.relic_hp_bonus()
	var until := GameState.relics_until_blessing()
	var next_text := "MAX" if until == 0 else "%d more relic%s" % [
		until, "" if until == 1 else "s"]
	var key_total := 0
	for c in ["gold", "red", "blue", "green"]:
		key_total += GameState.key_count(c)
	var remote_text := "READY"
	if not GameState.has_remote:
		remote_text = "none"
	elif GameState.remote_cd > 0.0:
		remote_text = "%.0fs" % ceili(GameState.remote_cd)
	stats_label.text = ("HP %d/%d    STA %d/%d\n" % [
		GameState.hp, GameState.hp_max(), int(GameState.stamina), int(GameState.max_stamina())]
		+ "LV %d    XP %d/%d\n" % [GameState.xp_level, GameState.xp, GameState.xp_next()]
		+ "Relics %d    +%d max HP\n" % [relics, bonus]
		+ "Next blessing: %s\n" % next_text
		+ "Secrets %d    Keys %d\n" % [GameState.secrets.size(), key_total]
		+ "Coins %d\n" % GameState.coins
		+ "Remote: %s" % remote_text)


func _on_slot_pressed(slot) -> void:
	if slot.kind.is_empty():
		return
	_select_slot(slot)


func _select_slot(slot) -> void:
	for s in slots:
		s.set_selected(s == slot)
	selected_slot = slot
	use_button.visible = false
	use_button.disabled = false
	use_button.text = "Use"
	match slot.kind:
		"key":
			detail_title.text = "%s Key" % slot.item_id.capitalize()
			detail_text.text = "Opens doors marked %s.\n\nCarrying: %d" % [
				slot.item_id, slot.count]
		"remote":
			detail_title.text = "Remote"
			detail_text.text = ("Moves the boulder with your current dial.\n\n"
				+ "Press T, then a direction. Use this button to arm it and close "
				+ "the inventory.\n\nRecharges in 10s.")
			use_button.visible = true
			use_button.text = "Aim remote"
			if GameState.remote_cd > 0.0:
				use_button.text = "Cooling %.0fs" % ceili(GameState.remote_cd)
				use_button.disabled = true
				detail_text.text = "Recharging: %.1fs." % GameState.remote_cd
		"rock_jr":
			detail_title.text = "Rock Jr."
			detail_text.text = ("Throw with 2. Deals 1 damage.\n\n"
				+ "Blocks one projectile while held, then drops.\n\n"
				+ "Use throws it in the direction you last moved.")
			if not GameState.rock_jr_ready:
				detail_text.text = "Currently on the ground.\n\nWalk over it to pick it up."
			else:
				use_button.visible = true
				use_button.text = "Throw"
		"bandage":
			detail_title.text = "Bandage"
			detail_text.text = "Heals 1 HP.\n\nPress 3 or use this button."
			use_button.visible = true
			use_button.text = "Heal"
		"flask":
			detail_title.text = "Stamina Flask"
			detail_text.text = "Restores 50 stamina.\n\nUse this button."
			use_button.visible = true
			use_button.text = "Drink"
		"torch":
			detail_title.text = "Carried Torch"
			detail_text.text = ("Lights a wide area around you in the dark.\n\n"
				+ "A lit torch lets enemies and tracking turrets see you from "
				+ "much farther.\n\nPress 4 or click its hotbar slot to toggle.")
			use_button.visible = true
			use_button.text = "Light" if not GameState.torch_lit else "Extinguish"
		"loot":
			detail_title.text = GameState.loot_item_name(slot.item_id)
			detail_text.text = ("%s\n\nCarrying: %d\n\nSell value: %d coins each.\n"
				% [GameState.loot_item_description(slot.item_id), slot.count,
					GameState.loot_item_value(slot.item_id)])
			if GameState.smuggler_known:
				use_button.visible = true
				use_button.text = "Sell 1 (%dc)" % GameState.loot_item_value(slot.item_id)
				detail_text.text += ("The smuggler's ledger lets you sell loot from the "
					+ "backpack anywhere.")
			else:
				detail_text.text += ("Take it to the smuggler in the Cellar's secret room "
					+ "(level 8) to sell it.")
		_:
			detail_title.text = "Empty"
			detail_text.text = ""


func _use_selected() -> void:
	if selected_slot == null:
		return
	match selected_slot.kind:
		"bandage":
			if not GameState.use_bandage():
				detail_text.text = "Heals 1 HP.\n\nHP is already full."
				return
			_refresh()
		"flask":
			if not GameState.use_flask():
				return
			_refresh()
		"torch":
			GameState.set_torch_lit(not GameState.torch_lit)
			selected_slot.set_lit(GameState.torch_lit)
			_select_slot(selected_slot)
			_refresh_stats()
		"rock_jr":
			if GameState.throw_rock(Vector2.ZERO):
				close()
			else:
				detail_text.text = "Currently on the ground.\n\nWalk over it to pick it up."
		"remote":
			if GameState.remote_cd > 0.0:
				detail_text.text = "Recharging: %.1fs." % GameState.remote_cd
				return
			GameState.remote_aim_active = true
			close()
		"loot":
			if not GameState.smuggler_known:
				detail_text.text = ("Sell this to the smuggler in the Cellar's secret "
					+ "room (level 8).")
				return
			if not GameState.sell_item(selected_slot.item_id, 1):
				detail_text.text = "Nothing left to sell."
				return
			_refresh()
