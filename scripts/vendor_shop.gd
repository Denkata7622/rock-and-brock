extends Control
# The smuggler's trade window. Three ways to trade:
#   BUY    spend coins on supplies, keys and a one-time permanent max-HP heart
#   SELL   turn enemy loot (scrap, soul charms, relic shards) into coins
#   BARTER item-for-item deals, so a player with no coins can still trade

signal closed

const STOCK := [
	{"id": "bandage", "name": "Bandage", "price": 8,
		"desc": "Heals 1 HP. Assign it to the C wheel."},
	{"id": "flask", "name": "Stamina Flask", "price": 12,
		"desc": "Restores 50 stamina."},
	{"id": "deep_flask", "name": "Deepdraught", "price": 20,
		"desc": "Restores 100 stamina. Assign it to the C wheel."},
	{"id": "ward_rune", "name": "Ward Rune", "price": 32,
		"desc": "Absorbs the next hit you take this room. Stacks up to 3."},
	{"id": "ember_tonic", "name": "Ember Tonic", "price": 22,
		"desc": "Heals 2 HP. Assign it to the C wheel for emergencies."},
	{"id": "key_bone", "name": "Bone Key", "price": 25,
		"desc": "Opens a bone-sealed hidden door. Lasts for the whole run."},
	{"id": "key_silver", "name": "Silver Key", "price": 35,
		"desc": "Opens a silver-sealed hidden door. Lasts for the whole run."},
	{"id": "key_ember", "name": "Ember Key", "price": 45,
		"desc": "Opens an ember-sealed hidden door. Lasts for the whole run."},
	{"id": "ring_miser", "name": "Ring of the Miser", "price": 70,
		"desc": "+50% coins from enemy drops. Wears on a ring slot.", "one_time": true},
]
const BARTER := [
	{"give": "scrap", "give_n": 2, "get": "bandage", "get_n": 1},
	{"give": "bone_charm", "give_n": 1, "get": "flask", "get_n": 1},
	{"give": "relic_shard", "give_n": 1, "get": "coins", "get_n": 20},
	{"give": "scrap", "give_n": 4, "get": "coins", "get_n": 10},
]
const MODE_BUY := 0
const MODE_SELL := 1
const MODE_BARTER := 2

var mode := MODE_BUY
var coins_label: Label
var status_label: Label
var list: VBoxContainer
var close_button: Button
var tab_buttons: Array = []
var subtitle_label: Label
var vendor_title: Label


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
	panel.custom_minimum_size = Vector2(610, 400)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.13, 0.99)
	style.border_color = Color(0.64, 0.5, 0.27)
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
	root.add_theme_constant_override("separation", 7)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	root.add_child(title_row)
	var title := Label.new()
	title.text = "SMUGGLER'S DEN"
	title.name = "VendorTitle"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	title_row.add_child(title)
	vendor_title = title
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	coins_label = Label.new()
	coins_label.add_theme_font_size_override("font_size", 14)
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	title_row.add_child(coins_label)
	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(74, 26)
	close_button.pressed.connect(func(): close())
	title_row.add_child(close_button)

	var subtitle := Label.new()
	subtitle.text = "\"Coin, scrap, or a good story - I take them all.\""
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.modulate = Color(1, 1, 1, 0.55)
	root.add_child(subtitle)
	subtitle_label = subtitle

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	root.add_child(tabs)
	for i in 3:
		var b := Button.new()
		b.text = ["Buy", "Sell", "Barter"][i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(96, 28)
		b.pressed.connect(func(): _set_mode(i))
		tabs.add_child(b)
		tab_buttons.append(b)

	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 250)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	root.add_child(scroll)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color(0.72, 0.9, 0.72))
	status_label.custom_minimum_size = Vector2(0, 16)
	root.add_child(status_label)

	var hint := Label.new()
	hint.text = "Esc to leave  |  Keys open hidden doors  |  Sell here or from your backpack"
	hint.add_theme_font_size_override("font_size", 9)
	hint.modulate = Color(1, 1, 1, 0.5)
	root.add_child(hint)


func open() -> void:
	visible = true
	status_label.text = ""
	if vendor_title != null:
		vendor_title.text = GameState.current_vendor_name.to_upper()
	if subtitle_label != null:
		subtitle_label.text = "\"%s pays for scrap, soul charms and silence.\"" % GameState.current_vendor_name
	_set_mode(MODE_BUY)
	close_button.grab_focus()


func close(silent: bool = false) -> void:
	visible = false
	if not silent:
		closed.emit()


func _set_mode(value: int) -> void:
	mode = value
	status_label.text = ""
	for i in tab_buttons.size():
		tab_buttons[i].button_pressed = i == mode
	_build()


func _refresh_header() -> void:
	coins_label.text = "COINS %d" % GameState.coins


func _clear_list() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()


# A stock id is an item id ("flask"), a key id ("key_bone") or an accessory id
# ("ring_miser"). Accessories keep their icons in the same items folder, prefixed.
func _item_icon(item_id: String, px: int = 28) -> TextureRect:
	var art_id := item_id
	if GameState.ACCESSORY_DEFS.has(item_id):
		art_id = "accessory_" + item_id
	var tex := Art.item_texture(art_id)
	if tex == null:
		return null
	var icon := TextureRect.new()
	icon.texture = tex
	icon.custom_minimum_size = Vector2(px, px)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _build() -> void:
	_refresh_header()
	_clear_list()
	match mode:
		MODE_BUY:
			_build_buy()
		MODE_SELL:
			_build_sell()
		_:
			_build_barter()


func _build_buy() -> void:
	for item in STOCK:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := _item_icon(str(item["id"]))
		if icon != null:
			row.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.text = item["name"]
		name_label.add_theme_font_size_override("font_size", 13)
		text.add_child(name_label)
		var desc := Label.new()
		desc.text = item["desc"]
		desc.add_theme_font_size_override("font_size", 9)
		desc.modulate = Color(1, 1, 1, 0.62)
		text.add_child(desc)
		row.add_child(text)
		var price := Label.new()
		price.text = "%d c" % item["price"]
		price.custom_minimum_size = Vector2(52, 0)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price.add_theme_font_size_override("font_size", 11)
		price.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
		row.add_child(price)
		var buy := Button.new()
		buy.text = "Buy"
		buy.custom_minimum_size = Vector2(72, 26)
		var item_ref: Dictionary = item
		buy.pressed.connect(func(): _buy(item_ref))
		if item.get("one_time", false) and GameState.vendor_has_bought(_purchase_id(item)):
			buy.text = "Owned"
			buy.disabled = true
			price.text = "-"
		elif GameState.coins < int(item["price"]):
			buy.disabled = true
		row.add_child(buy)
		list.add_child(row)


func _purchase_id(item: Dictionary) -> String:
	return "smuggler:" + str(item["id"])


func _buy(item: Dictionary) -> void:
	var id := str(item["id"])
	if item.get("one_time", false) and GameState.vendor_has_bought(_purchase_id(item)):
		status_label.text = "Already bought."
		return
	var price := int(item["price"])
	if not GameState.spend_coins(price):
		status_label.text = "Not enough coins (%d c)." % price
		return
	match id:
		"key_bone":
			GameState.add_key("bone")
		"key_silver":
			GameState.add_key("silver")
		"key_ember":
			GameState.add_key("ember")
		"ring_miser":
			GameState.add_accessory("ring_miser")
			GameState.mark_vendor_purchase(_purchase_id(item))
		_:
			GameState.add_item(id, 1)
	GameState.save_run()
	status_label.text = "Bought %s." % item["name"]
	_build()


func _sellable_ids() -> Array:
	var out: Array = []
	for id in GameState.item_counts.keys():
		if GameState.loot_item_value(str(id)) > 0 and GameState.item_count(str(id)) > 0:
			out.append(str(id))
	out.sort()
	return out


func _build_sell() -> void:
	var ids := _sellable_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "Nothing to sell.\nKill enemies for scrap, soul charms and relic shards."
		empty.modulate = Color(1, 1, 1, 0.6)
		empty.add_theme_font_size_override("font_size", 11)
		list.add_child(empty)
		return
	for id in ids:
		var count := GameState.item_count(id)
		var value := GameState.loot_item_value(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := _item_icon(id)
		if icon != null:
			row.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.text = "%s  x%d" % [GameState.loot_item_name(id), count]
		name_label.add_theme_font_size_override("font_size", 13)
		text.add_child(name_label)
		var desc := Label.new()
		desc.text = GameState.loot_item_description(id)
		desc.add_theme_font_size_override("font_size", 9)
		desc.modulate = Color(1, 1, 1, 0.6)
		text.add_child(desc)
		row.add_child(text)
		var price := Label.new()
		price.text = "%d c each" % value
		price.custom_minimum_size = Vector2(76, 0)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price.add_theme_font_size_override("font_size", 10)
		price.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
		row.add_child(price)
		var sell_one := Button.new()
		sell_one.text = "Sell 1"
		sell_one.custom_minimum_size = Vector2(66, 26)
		var id_ref: String = str(id)
		sell_one.pressed.connect(func(): _sell(id_ref, 1))
		row.add_child(sell_one)
		var sell_all := Button.new()
		sell_all.text = "All"
		sell_all.custom_minimum_size = Vector2(48, 26)
		sell_all.pressed.connect(func(): _sell(id_ref, count))
		row.add_child(sell_all)
		list.add_child(row)


func _sell(id: String, count: int) -> void:
	if not GameState.sell_item(id, count):
		status_label.text = "Nothing to sell."
		return
	var value := GameState.loot_item_value(id) * count
	GameState.save_run()
	status_label.text = "Sold %d %s for %d coins." % [count, GameState.loot_item_name(id), value]
	_build()


func _build_barter() -> void:
	for deal in BARTER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var give_icon := _item_icon(str(deal["give"]), 22)
		if give_icon != null:
			row.add_child(give_icon)
		var text := Label.new()
		text.text = "%d %s  ->  %d %s" % [
			int(deal["give_n"]), GameState.loot_item_name(str(deal["give"])),
			int(deal["get_n"]),
			"coins" if str(deal["get"]) == "coins" else GameState.loot_item_name(str(deal["get"])),
		]
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 12)
		row.add_child(text)
		var get_icon := _item_icon(str(deal["get"]), 22)
		if get_icon != null:
			row.add_child(get_icon)
		var trade := Button.new()
		trade.text = "Trade"
		trade.custom_minimum_size = Vector2(72, 26)
		var deal_ref: Dictionary = deal
		trade.pressed.connect(func(): _barter(deal_ref))
		if GameState.item_count(str(deal["give"])) < int(deal["give_n"]):
			trade.disabled = true
		row.add_child(trade)
		list.add_child(row)
	var note := Label.new()
	note.text = "Barter deals are always open - no coins needed."
	note.add_theme_font_size_override("font_size", 9)
	note.modulate = Color(1, 1, 1, 0.5)
	list.add_child(note)


func _barter(deal: Dictionary) -> void:
	var give := str(deal["give"])
	var give_n := int(deal["give_n"])
	if not GameState.consume_item(give, give_n):
		status_label.text = "Not enough %s." % GameState.loot_item_name(give)
		return
	if str(deal["get"]) == "coins":
		GameState.add_coins(int(deal["get_n"]))
	else:
		GameState.add_item(str(deal["get"]), int(deal["get_n"]))
	GameState.save_run()
	status_label.text = "Traded %d %s." % [give_n, GameState.loot_item_name(give)]
	_build()
