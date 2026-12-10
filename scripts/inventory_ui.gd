extends Control
# Inventory: 27 backpack slots, 9 quick slots, and the character panel.
#
# The character panel is the loadout screen (Minecraft / Dark Souls style): a full-figure
# doll with the necklace and two ring slots around it, and the eight relic slots below.
# Everything the player owns lives here now - the Journal keeps only lore and secrets.
# Select a ring or necklace in the backpack, then click the slot you want it in.

signal closed

const SlotScript := preload("res://scripts/item_slot.gd")
const DollScript := preload("res://scripts/character_doll.gd")

const EQUIP_KEYS := ["necklace", "ring1", "ring2"]
const EQUIP_TITLES := {
	"necklace": "Necklace slot", "ring1": "Ring I slot", "ring2": "Ring II slot",
}

var backpack_slots: Array = []
var wheel_slots: Array = []
var equip_slots: Dictionary = {}
var relic_slots: Dictionary = {}
var all_slots: Array = []
var slot_keys: Dictionary = {}   # slot -> stable selection id

var selected_slot = null
var _sel_role := ""
var _sel_key := ""

var storage_grid: GridContainer
var wheel_grid: GridContainer
var relic_grid: GridContainer
var doll
var detail_title: Label
var detail_text: Label
var stats_label: Label
var close_button: Button
var use_button: Button
var lock_button: Button
var clear_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.74)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(756, 440)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.115, 0.115, 0.145, 0.99)
	style.border_color = Color(0.5, 0.44, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 12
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
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	root.add_child(title_row)
	var title := Label.new()
	title.text = "INVENTORY"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.9, 0.72))
	title_row.add_child(title)
	var title_hint := Label.new()
	title_hint.text = "backpack  ·  item wheel  ·  character"
	title_hint.add_theme_font_size_override("font_size", 10)
	title_hint.modulate = Color(1, 1, 1, 0.45)
	title_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(title_hint)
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
	rule.color = Color(0.5, 0.44, 0.3, 0.45)
	root.add_child(rule)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	# ---------- left: backpack + item wheel + details ----------
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(392, 0)
	left.add_theme_constant_override("separation", 3)
	columns.add_child(left)
	left.add_child(_section_label("Backpack"))
	storage_grid = _make_grid(9)
	left.add_child(storage_grid)
	for i in 27:
		_add_grid_slot(storage_grid, backpack_slots, "storage", i)
	left.add_child(_gap(2))
	left.add_child(_section_label("Item wheel  ·  C"))
	wheel_grid = _make_grid(6)
	left.add_child(wheel_grid)
	for i in 6:
		_add_grid_slot(wheel_grid, wheel_slots, "wheel", i)
	var wheel_tip := Label.new()
	wheel_tip.text = ("Select a usable item, then click a sector - or drag items between the "
		+ "backpack, wheel and character slots.  Locked sectors wait for "
		+ "a click / Enter instead of firing when C is released.")
	wheel_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wheel_tip.add_theme_font_size_override("font_size", 9)
	wheel_tip.modulate = Color(1, 1, 1, 0.5)
	left.add_child(wheel_tip)
	left.add_child(_gap(2))
	left.add_child(_section_label("Details"))
	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 14)
	detail_title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(detail_title)
	detail_text = Label.new()
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_text.add_theme_font_size_override("font_size", 11)
	detail_text.modulate = Color(1, 1, 1, 0.82)
	detail_text.custom_minimum_size = Vector2(392, 22)
	detail_text.clip_text = true      # never push the action buttons out of the panel
	detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(detail_text)
	var detail_buttons := HBoxContainer.new()
	detail_buttons.add_theme_constant_override("separation", 6)
	left.add_child(detail_buttons)
	use_button = Button.new()
	use_button.text = "Use"
	use_button.custom_minimum_size = Vector2(100, 26)
	use_button.visible = false
	use_button.pressed.connect(_use_selected)
	detail_buttons.add_child(use_button)
	lock_button = Button.new()
	lock_button.text = "Lock sector"
	lock_button.custom_minimum_size = Vector2(140, 26)
	lock_button.visible = false
	lock_button.pressed.connect(_toggle_wheel_lock)
	detail_buttons.add_child(lock_button)
	clear_button = Button.new()
	clear_button.text = "Remove"
	clear_button.custom_minimum_size = Vector2(90, 26)
	clear_button.visible = false
	clear_button.pressed.connect(_clear_wheel_sector)
	detail_buttons.add_child(clear_button)

	# ---------- right: character + relics + stats ----------
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(326, 0)
	right.add_theme_constant_override("separation", 4)
	columns.add_child(right)
	right.add_child(_section_label("Character"))

	var equip_box := HBoxContainer.new()
	equip_box.add_theme_constant_override("separation", 6)
	equip_box.custom_minimum_size = Vector2(0, 150)
	right.add_child(equip_box)

	var neck_col := VBoxContainer.new()
	neck_col.add_theme_constant_override("separation", 2)
	neck_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	equip_box.add_child(neck_col)
	neck_col.add_child(_make_equip_slot("necklace", "NECKLACE"))

	doll = DollScript.new()
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equip_box.add_child(doll)

	var rings_col := VBoxContainer.new()
	rings_col.add_theme_constant_override("separation", 2)
	rings_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	equip_box.add_child(rings_col)
	rings_col.add_child(_make_equip_slot("ring1", "RING I"))
	rings_col.add_child(_gap(2))
	rings_col.add_child(_make_equip_slot("ring2", "RING II"))

	right.add_child(_section_label("Relics"))
	relic_grid = _make_grid(8)
	relic_grid.add_theme_constant_override("h_separation", 3)
	relic_grid.add_theme_constant_override("v_separation", 3)
	right.add_child(relic_grid)
	for relic_id in GameState.RELIC_DEFS.keys():
		var slot = _new_slot("relic", "relic:" + str(relic_id))
		slot.custom_minimum_size = Vector2(30, 30)
		relic_grid.add_child(slot)
		relic_slots[str(relic_id)] = slot

	right.add_child(_gap(2))
	stats_label = Label.new()
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.add_theme_font_size_override("font_size", 10)
	stats_label.modulate = Color(0.82, 0.88, 0.95, 0.9)
	stats_label.custom_minimum_size = Vector2(326, 68)
	right.add_child(stats_label)

	var footer := Label.new()
	footer.text = ("Esc / Tab / I closes   |   drag items between backpack, wheel and "
		+ "character slots   |   lock a sector to require click / Enter   |   click a relic to read it")
	footer.modulate = Color(1, 1, 1, 0.5)
	footer.add_theme_font_size_override("font_size", 9)
	root.add_child(footer)


func _make_grid(column_count: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = column_count
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return grid


func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	label.modulate = Color(1, 1, 1, 0.6)
	return label


func _gap(height: int) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	return gap


func _new_slot(role: String, key: String):
	var slot = SlotScript.new()
	slot.pressed.connect(_on_slot_pressed.bind(role))
	slot.inventory = self
	all_slots.append(slot)
	slot_keys[slot] = key
	return slot


func _add_grid_slot(grid: GridContainer, into: Array, role: String, index: int) -> void:
	var slot = _new_slot(role, "%s:%d" % [role, index])
	grid.add_child(slot)
	into.append(slot)


func _make_equip_slot(key: String, caption: String):
	var slot = _new_slot("equip", "equip:" + key)
	slot.equip_key = key
	slot.custom_minimum_size = Vector2(46, 46)
	equip_slots[key] = slot
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 1)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(slot)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate = Color(1, 1, 1, 0.4)
	holder.add_child(label)
	return holder


func open() -> void:
	visible = true
	_sel_key = ""
	_refresh()
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	visible = false
	if not silent:
		closed.emit()


# ---------- data ----------

func _refresh() -> void:
	var storage_items := _storage_items()
	var wheel_items := _wheel_items()
	_fill(backpack_slots, storage_items)
	_fill(wheel_slots, wheel_items)
	for i in wheel_slots.size():
		var item_id := GameState.wheel_slot_item(i)
		var locked := not item_id.is_empty() and GameState.wheel_item_locked(item_id)
		wheel_slots[i].set_locked(locked)
		if item_id.is_empty() or item_id == "torch":
			wheel_slots[i].modulate.a = 1.0
		else:
			wheel_slots[i].modulate.a = 0.45 if GameState.item_count(item_id) <= 0 else 1.0
	_refresh_equipment()
	_refresh_relics()
	_refresh_stats()

	if _restore_selection():
		return
	if not storage_items.is_empty():
		_select(backpack_slots[0])
	elif not wheel_items.is_empty():
		_select(wheel_slots[0])
	else:
		for s in all_slots:
			s.set_selected(false)
		selected_slot = null
		_sel_key = ""
		_sel_role = ""
		use_button.visible = false
		lock_button.visible = false
		clear_button.visible = false
		detail_title.text = "Empty"
		detail_text.text = ("Nothing collected yet. Flasks, keys, loot and jewellery appear "
			+ "here; relics show up in the character panel.")


func _usable_entry(item_id: String) -> Dictionary:
	match item_id:
		"remote":
			return {"kind": "remote", "id": "remote", "count": 1, "text": "",
				"cooldown": GameState.remote_cd / GameState.remote_cooldown_max(),
				"cooldown_text": "%ds" % ceili(GameState.remote_cd)
					if GameState.remote_cd > 0.0 else ""}
		"rock_jr":
			var ready: bool = GameState.rock_jr_ready
			return {"kind": "rock_jr", "id": "rock_jr", "count": 1 if ready else 0,
				"text": "", "cooldown": 0.0 if ready else 1.0,
				"cooldown_text": "" if ready else "out"}
		"bandage":
			return {"kind": "bandage", "id": "bandage",
				"count": GameState.item_count("bandage"), "text": ""}
		"torch":
			return {"kind": "torch", "id": "torch", "count": 1, "text": "",
				"lit": GameState.torch_lit}
		"flask":
			return {"kind": "flask", "id": "flask",
				"count": GameState.item_count("flask"), "text": ""}
		_:
			return {}


func _storage_items() -> Array:
	var storage_items: Array = []
	# Permanent gear is listed first so it can be selected and assigned to the wheel.
	if GameState.has_remote:
		storage_items.append(_usable_entry("remote"))
	storage_items.append(_usable_entry("rock_jr"))
	if GameState.has_torch:
		storage_items.append(_usable_entry("torch"))
	if GameState.item_count("bandage") > 0:
		storage_items.append(_usable_entry("bandage"))
	if GameState.item_count("flask") > 0:
		storage_items.append(_usable_entry("flask"))
	# Enemy loot: everything in the backpack that is not a usable item above.
	var loot_ids: Array = []
	for id in GameState.item_counts.keys():
		var item_id := str(id)
		if GameState.is_wheel_item(item_id):
			continue
		if GameState.item_count(item_id) > 0:
			loot_ids.append(item_id)
	loot_ids.sort()
	for item_id in loot_ids:
		storage_items.append({"kind": "loot", "id": item_id,
			"count": GameState.item_count(item_id), "text": ""})
	for accessory_id in GameState.ACCESSORY_IDS:
		if GameState.has_accessory(str(accessory_id)):
			storage_items.append({"kind": "accessory", "id": str(accessory_id),
				"count": 1, "text": ""})
	var key_counts := GameState.all_key_counts()
	var key_ids: Array = key_counts.keys()
	key_ids.sort()
	for key_id in key_ids:
		var n := int(key_counts[key_id])
		if n > 0:
			storage_items.append({"kind": "key", "id": str(key_id), "count": n, "text": ""})
	_apply_backpack_order(storage_items)
	return storage_items


# Stable identity for one backpack entry, used by the manual drag order.
func _bag_key(item: Dictionary) -> String:
	var kind := str(item.get("kind", ""))
	match kind:
		"remote", "rock_jr", "bandage", "flask", "torch":
			return "use:" + kind
		"loot", "accessory", "key":
			return kind + ":" + str(item.get("id", ""))
		_:
			return kind + ":" + str(item.get("id", ""))


func _apply_backpack_order(items: Array) -> void:
	if GameState.backpack_order.is_empty():
		return
	var ranked: Array = []
	for i in items.size():
		var order_index: int = GameState.backpack_order.find(_bag_key(items[i]))
		ranked.append({"item": items[i],
			"rank": order_index if order_index >= 0 else 1000 + i})
	ranked.sort_custom(func(a, b): return int(a["rank"]) < int(b["rank"]))
	items.clear()
	for entry in ranked:
		items.append(entry["item"])


func _wheel_items() -> Array:
	var wheel_items: Array = []
	for i in GameState.WHEEL_SIZE:
		var item_id := GameState.wheel_slot_item(i)
		wheel_items.append({} if item_id.is_empty() else _usable_entry(item_id))
	return wheel_items


func _fill(slots: Array, items: Array) -> void:
	for i in slots.size():
		var slot = slots[i]
		slot.placeholder = ""
		if i < items.size() and not items[i].is_empty():
			var item: Dictionary = items[i]
			slot.set_item(item["kind"], item["id"], item["count"], item["text"])
			slot.set_lit(bool(item.get("lit", true)))
			slot.set_cooldown(float(item.get("cooldown", 0.0)),
				str(item.get("cooldown_text", "")))
		else:
			slot.clear_item()
		slot.set_locked(false)
		slot.set_selected(false)


func _refresh_equipment() -> void:
	for key in EQUIP_KEYS:
		var slot = equip_slots[key]
		var id := str(GameState.equipped.get(key, ""))
		slot.equip_key = key
		if id.is_empty():
			slot.clear_item()
			slot.placeholder = "empty"
		else:
			slot.set_item("accessory", id, 1)
			slot.placeholder = ""
		slot.set_selected(false)
	if doll != null:
		doll.queue_redraw()


func _refresh_relics() -> void:
	for relic_id in GameState.RELIC_DEFS.keys():
		var slot = relic_slots[str(relic_id)]
		if GameState.has_relic(str(relic_id)):
			slot.set_item("relic", str(relic_id), 1)
		else:
			slot.set_item("relic_locked", str(relic_id), 1)
		slot.set_selected(false)


func _refresh_stats() -> void:
	var relics := GameState.collectibles.size()
	var until := GameState.relics_until_blessing()
	var next_text := "MAX" if until == 0 else "%d more for +1 HP" % until
	var remote_text := "READY"
	if not GameState.has_remote:
		remote_text = "none"
	elif GameState.remote_cd > 0.0:
		remote_text = "%.0fs" % ceili(GameState.remote_cd)
	stats_label.text = ("HP %d/%d     STA %d/%d\n" % [
		GameState.hp, GameState.hp_max(), int(GameState.stamina), int(GameState.max_stamina())]
		+ "LV %d     XP %d/%d     Coins %d\n" % [
			GameState.xp_level, GameState.xp, GameState.xp_next(), GameState.coins]
		+ "Relics %d/%d     +%d max HP\n" % [
			relics, GameState.RELIC_DEFS.size(), GameState.relic_hp_bonus()]
		+ "Next blessing: %s\n" % next_text
		+ "Keys %d     Secrets %d     Remote: %s" % [
			GameState.total_key_count(), GameState.secrets.size(), remote_text])


# ---------- selection ----------

func _restore_selection() -> bool:
	if _sel_key.is_empty():
		return false
	for slot in all_slots:
		if str(slot_keys.get(slot, "")) == _sel_key:
			_select(slot)
			return true
	return false


func _on_slot_pressed(slot, role: String) -> void:
	if role == "equip":
		var key: String = slot.equip_key
		# two-click wear: pick an accessory in the backpack, then click its slot
		if selected_slot != null and selected_slot != slot \
				and selected_slot.kind == "accessory" \
				and _fits_slot(selected_slot.item_id, key) \
				and str(GameState.equipped.get(key, "")) != selected_slot.item_id:
			var accessory_id: String = selected_slot.item_id
			if GameState.equip_accessory_to(accessory_id, key):
				_refresh()
				_select(equip_slots[key])
				return
		_select(slot)
		return
	if role == "relic":
		_select(slot)
		return
	if role == "wheel":
		var index: int = wheel_slots.find(slot)
		# two-click assign: pick a usable item in the backpack, then click a sector
		if selected_slot != null and selected_slot != slot and _sel_role == "storage" \
				and GameState.is_wheel_item(selected_slot.item_id):
			if GameState.assign_wheel_item(selected_slot.item_id, index):
				_refresh()
				_select(slot)
				return
		_select(slot)
		return
	if slot.kind.is_empty():
		return
	_select(slot)


func _fits_slot(accessory_id: String, key: String) -> bool:
	if GameState.accessory_slot(accessory_id) == "necklace":
		return key == "necklace"
	return key.begins_with("ring")


# ---------- drag and drop ----------

func _slot_role(slot) -> String:
	var parts := str(slot_keys.get(slot, "")).split(":", true, 1)
	return parts[0] if parts.size() > 0 else ""


func _wheel_index(slot) -> int:
	return wheel_slots.find(slot)


func can_drop_item(src, dst) -> bool:
	if src == null or dst == null or src == dst or str(src.kind).is_empty():
		return false
	var src_role := _slot_role(src)
	var dst_role := _slot_role(dst)
	if src_role == "storage":
		if dst_role == "wheel":
			return GameState.is_wheel_item(src.item_id)
		if dst_role == "equip":
			return src.kind == "accessory" and _fits_slot(src.item_id, dst.equip_key)
		if dst_role == "storage":
			return true          # reorder the backpack
		return false
	if src_role == "wheel":
		if dst_role == "wheel":
			return _wheel_index(src) != _wheel_index(dst)
		return dst_role == "storage"   # drag a wheel item out to clear the sector
	if src_role == "equip":
		if dst_role == "storage":
			return true          # drag worn jewellery back to the backpack to unequip
		if dst_role == "equip":
			return _fits_slot(src.item_id, dst.equip_key)
		return false
	return false


func drop_item(src, dst) -> void:
	if not can_drop_item(src, dst):
		return
	var src_role := _slot_role(src)
	var dst_role := _slot_role(dst)
	var moved_kind := str(src.kind)
	var moved_id := str(src.item_id)
	var changed := false
	if src_role == "storage" and dst_role == "wheel":
		changed = GameState.assign_wheel_item(moved_id, _wheel_index(dst))
	elif src_role == "storage" and dst_role == "equip":
		changed = GameState.equip_accessory_to(moved_id, dst.equip_key)
	elif src_role == "storage" and dst_role == "storage":
		changed = _reorder_backpack(src, dst)
	elif src_role == "wheel" and dst_role == "wheel":
		changed = GameState.swap_wheel_slots(_wheel_index(src), _wheel_index(dst))
	elif src_role == "wheel" and dst_role == "storage":
		GameState.clear_wheel_slot(_wheel_index(src))
		changed = true
	elif src_role == "equip" and dst_role == "storage":
		changed = GameState.unequip_accessory(moved_id)
	elif src_role == "equip" and dst_role == "equip":
		changed = _swap_equipped(src, dst)
	if not changed:
		return
	_refresh()
	if src_role == "storage" and dst_role == "storage":
		# The dragged entry may have landed in another backpack slot.
		for slot in backpack_slots:
			if slot.kind == moved_kind and slot.item_id == moved_id:
				_select(slot)
				return
	_select(dst)


func _reorder_backpack(src, dst) -> bool:
	var items := _storage_items()
	var src_pos: int = backpack_slots.find(src)
	var dst_pos: int = backpack_slots.find(dst)
	if src_pos < 0 or dst_pos < 0 or src_pos >= items.size():
		return false
	var keys: Array = []
	for item in items:
		keys.append(_bag_key(item))
	if dst_pos < keys.size():
		var tmp = keys[src_pos]
		keys[src_pos] = keys[dst_pos]
		keys[dst_pos] = tmp
	else:
		var moving = keys[src_pos]
		keys.remove_at(src_pos)
		keys.append(moving)
	GameState.backpack_order = keys
	return true


func _swap_equipped(src, dst) -> bool:
	var src_id := str(src.item_id)
	var dst_id := str(GameState.equipped.get(dst.equip_key, ""))
	if dst_id.is_empty():
		return GameState.equip_accessory_to(src_id, dst.equip_key)
	if src.equip_key.is_empty() or dst.equip_key.is_empty():
		return false
	if not GameState.equip_accessory_to(dst_id, src.equip_key):
		return false
	return GameState.equip_accessory_to(src_id, dst.equip_key)


func _select(slot) -> void:
	for s in all_slots:
		s.set_selected(s == slot)
	selected_slot = slot
	_sel_key = str(slot_keys.get(slot, ""))
	var parts := _sel_key.split(":", true, 1)
	_sel_role = parts[0] if parts.size() > 0 else ""
	use_button.visible = false
	use_button.disabled = false
	use_button.text = "Use"
	lock_button.visible = false
	clear_button.visible = false
	if slot.equip_key != "":
		_describe_equip(slot.equip_key)
		return
	if slot.kind == "relic" or slot.kind == "relic_locked":
		_describe_relic(slot.item_id)
		return
	if _sel_role == "wheel":
		_describe_wheel(slot)
		return
	_describe_item(slot)


func _describe_wheel(slot) -> void:
	var index: int = wheel_slots.find(slot)
	var item_id := GameState.wheel_slot_item(index)
	if item_id.is_empty():
		detail_title.text = "Wheel sector %d - empty" % (index + 1)
		detail_text.text = ("Select a usable item in the backpack (Remote, Rock Jr., "
			+ "Bandage, Torch or Stamina Flask), then click this sector to assign it.\n\n"
			+ "The C wheel is the hotbar: hold C, point at a sector and release.")
		return
	_describe_item(slot)
	use_button.visible = true
	var locked := GameState.wheel_item_locked(item_id)
	detail_text.text += "\n\nWheel sector %d." % (index + 1)
	if locked:
		detail_text.text += (" LOCKED: releasing C only arms it; a click or Enter uses it.")
	else:
		detail_text.text += " Releasing C uses it immediately."
	lock_button.visible = true
	lock_button.text = "Unlock sector" if locked else "Lock sector"
	clear_button.visible = true


func _describe_equip(key: String) -> void:
	var id := str(GameState.equipped.get(key, ""))
	detail_title.text = EQUIP_TITLES.get(key, "Equipment slot")
	if id.is_empty():
		detail_text.text = ("Empty. Select a matching ring or necklace in the backpack, "
			+ "then click this slot to wear it.")
		return
	detail_text.text = "%s\n\nCurrently worn." % str(
		GameState.accessory_def(id).get("desc", ""))
	use_button.visible = true
	use_button.text = "Unequip"


func _describe_relic(relic_id: String) -> void:
	if GameState.has_relic(relic_id):
		detail_title.text = GameState.relic_label(relic_id)
		detail_text.text = "%s\n\nA hidden relic. Its blessing is permanent once found." % \
			GameState.relic_power(relic_id)
	else:
		detail_title.text = "Undiscovered relic"
		detail_text.text = "Still hidden somewhere in the prison."


func _describe_item(slot) -> void:
	match slot.kind:
		"key":
			var key_name := str(GameState.KEY_NAMES.get(slot.item_id, slot.item_id.capitalize()))
			detail_title.text = "%s Key" % key_name
			if GameState.SPECIAL_KEYS.has(slot.item_id):
				detail_text.text = ("Opens a %s-sealed hidden door. This key survives room "
					% slot.item_id) + "changes and is kept for the rest of the run.\n\nCarrying: %d" % slot.count
			else:
				detail_text.text = "Opens doors marked %s in this room.\n\nCarrying: %d" % [
					slot.item_id, slot.count]
		"accessory":
			var def: Dictionary = GameState.accessory_def(slot.item_id)
			detail_title.text = GameState.accessory_name(slot.item_id)
			var equipped := GameState.has_accessory_equipped(slot.item_id)
			detail_text.text = "%s\n\nSlot: %s   %s\n\nSelect it, then click a character slot to place it." % [
				str(def.get("desc", "")), GameState.accessory_slot(slot.item_id).capitalize(),
				"Currently worn." if equipped else "In your pouch."]
			use_button.visible = true
			use_button.text = "Unequip" if equipped else "Equip"
		"remote":
			detail_title.text = "Remote"
			detail_text.text = ("Moves the boulder with your current dial.\n\n"
				+ "Assign it to the C wheel, then hold C, point at Remote and release. "
				+ "Afterwards press a direction. You can also press T.\n\nRecharges in 10s.")
			use_button.visible = true
			use_button.text = "Aim remote"
			if GameState.remote_cd > 0.0:
				use_button.text = "Cooling %.0fs" % ceili(GameState.remote_cd)
				use_button.disabled = true
				detail_text.text = "Recharging: %.1fs." % GameState.remote_cd
		"rock_jr":
			detail_title.text = "Rock Jr."
			detail_text.text = ("Deals 1 damage. Assign him to the C wheel and release C "
				+ "over his sector to throw him in the direction you last moved.\n\n"
				+ "Blocks one projectile while held, then drops.\n\n"
				+ "Use this button to throw him too.")
			if not GameState.rock_jr_ready:
				detail_text.text = ("He is out on the floor or floating as a water bridge.\n\n"
					+ "Walk over him, or use the C wheel near him, to call him back.")
			else:
				use_button.visible = true
				use_button.text = "Throw"
		"bandage":
			detail_title.text = "Bandage"
			detail_text.text = "Heals 1 HP.\n\nAssign it to the C wheel (or use this button)."
			use_button.visible = true
			use_button.text = "Heal"
		"flask":
			detail_title.text = "Stamina Flask"
			detail_text.text = ("Restores 50 stamina.\n\nAssign it to the C wheel "
				+ "(or use this button).")
			use_button.visible = true
			use_button.text = "Drink"
		"torch":
			detail_title.text = "Carried Torch"
			detail_text.text = ("Lights a wide area around you in the dark.\n\n"
				+ "A lit torch lets enemies and tracking turrets see you from "
				+ "much farther.\n\nAssign it to the C wheel, then release C over "
				+ "Torch to toggle, or use this button.")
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
	if _sel_role == "equip":
		var key: String = selected_slot.equip_key
		var worn := str(GameState.equipped.get(key, ""))
		if worn.is_empty():
			return
		GameState.unequip_accessory(worn)
		_refresh()
		_select(equip_slots[key])
		return
	if _sel_role == "relic":
		return
	if _sel_role == "wheel":
		var index: int = wheel_slots.find(selected_slot)
		var item_id := GameState.wheel_slot_item(index)
		if item_id.is_empty():
			return
		if not GameState.use_wheel_item(index):
			_refresh()
			return
		if item_id == "remote" or item_id == "rock_jr":
			close()
		else:
			_refresh()
			_select(selected_slot)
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
			_select(selected_slot)
			_refresh_stats()
		"rock_jr":
			if GameState.throw_rock(Vector2.ZERO):
				close()
			else:
				detail_text.text = "Rock Jr. is out of reach."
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
		"accessory":
			if GameState.has_accessory_equipped(selected_slot.item_id):
				GameState.unequip_accessory(selected_slot.item_id)
			else:
				GameState.equip_accessory(selected_slot.item_id)
			_refresh()


func _toggle_wheel_lock() -> void:
	if selected_slot == null or _sel_role != "wheel":
		return
	var index: int = wheel_slots.find(selected_slot)
	var item_id := GameState.wheel_slot_item(index)
	if item_id.is_empty():
		return
	GameState.toggle_wheel_lock(item_id)
	_refresh()


func _clear_wheel_sector() -> void:
	if selected_slot == null or _sel_role != "wheel":
		return
	var index: int = wheel_slots.find(selected_slot)
	GameState.clear_wheel_slot(index)
	_refresh()
