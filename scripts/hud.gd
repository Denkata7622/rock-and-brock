extends CanvasLayer
# Built entirely in code, created by level.gd. No scene needed.

const VIEW_SIZE := Vector2(800, 450)
const SIDEBAR_X := 640.0
const SIDEBAR_W := 160.0
const BOTTOM_Y := 352.0
const BOTTOM_H := 98.0

const DialView := preload("res://scripts/dial_view.gd")
const PauseMenu := preload("res://scripts/pause_menu.gd")
const InventoryUI := preload("res://scripts/inventory_ui.gd")
const HotbarUI := preload("res://scripts/hotbar_ui.gd")
const JournalUI := preload("res://scripts/journal_ui.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const DialWheel := preload("res://scripts/dial_wheel.gd")
const HealthBar := preload("res://scripts/health_bar.gd")
const KeyIcons := preload("res://scripts/key_icons.gd")
const VendorShop := preload("res://scripts/vendor_shop.gd")

var room_title := ""
var health_bar
var key_icons
var dial_label: Label
var stamina_bg: ColorRect
var stamina_fill: ColorRect
var stamina_label: Label
var grab_label: Label
var time_label: Label
var dial_view
var hotbar
var room_time := 0.0
var boss_box: VBoxContainer
var boss_label: Label
var boss_bar: ProgressBar

var pause_menu
var inventory
var journal
var settings_menu
var dial_wheel
var journal_from_pause := false
var note_toast: PanelContainer
var note_label: Label
var note_tween: Tween
var remote_hint: Label
var pa_speaker := ""
var pa_text := ""
var pa_panel: PanelContainer
var pa_label: Label
var forbidden_tint: ColorRect
var tint_tween: Tween
var hardcore_overlay: Control
var _ui_paused := false
var xp_label: Label
var xp_bg: ColorRect
var xp_fill: ColorRect
var coins_label: Label
var hostiles_label: Label
var vendor_shop
var _hostile_timer := 0.0
var _last_hostiles := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10     # above the darkness overlay (layer 5), which sits above the world
	add_to_group("hud")

	# dial 11 heat: a red wash behind the HUD, stronger while the forbidden strike charges
	forbidden_tint = ColorRect.new()
	forbidden_tint.color = Color(0.75, 0.03, 0.02, 0.0)
	forbidden_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(forbidden_tint)
	forbidden_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Opaque UI frame around the 640x352 map: right sidebar + bottom strip.
	var side_bg := ColorRect.new()
	side_bg.position = Vector2(SIDEBAR_X, 0)
	side_bg.size = Vector2(SIDEBAR_W, BOTTOM_Y)
	side_bg.color = Color(0.032, 0.034, 0.048, 1.0)
	side_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side_bg)

	var bottom_bg := ColorRect.new()
	bottom_bg.position = Vector2(0, BOTTOM_Y)
	bottom_bg.size = Vector2(VIEW_SIZE.x, BOTTOM_H)
	bottom_bg.color = Color(0.028, 0.03, 0.042, 1.0)
	bottom_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_bg)

	var side_edge := ColorRect.new()
	side_edge.position = Vector2(SIDEBAR_X - 1.0, 0)
	side_edge.size = Vector2(1, BOTTOM_Y)
	side_edge.color = Color(0.25, 0.27, 0.33, 0.8)
	side_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side_edge)

	var bottom_edge := ColorRect.new()
	bottom_edge.position = Vector2(0, BOTTOM_Y - 1.0)
	bottom_edge.size = Vector2(VIEW_SIZE.x, 1)
	bottom_edge.color = Color(0.25, 0.27, 0.33, 0.8)
	bottom_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_edge)

	var title := Label.new()
	title.position = Vector2(SIDEBAR_X + 9, 8)
	title.size = Vector2(SIDEBAR_W - 18, 16)
	title.text = room_title
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.92, 0.9, 0.84))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	# health bar where the old "HP x/y" line lived; the key ring sits beside it
	health_bar = HealthBar.new()
	health_bar.position = Vector2(8, 354)
	health_bar.size = Vector2(210, 20)
	add_child(health_bar)

	key_icons = KeyIcons.new()
	key_icons.position = Vector2(228, 354)
	key_icons.size = Vector2(100, 20)
	add_child(key_icons)

	var keys_caption := Label.new()
	keys_caption.position = Vector2(228, 374)
	keys_caption.size = Vector2(100, 10)
	keys_caption.text = "KEYS"
	keys_caption.add_theme_font_size_override("font_size", 8)
	keys_caption.modulate = Color(1, 1, 1, 0.4)
	keys_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(keys_caption)

	# XP/level and coins sit in the free bottom-centre gap, between the key ring and dial.
	xp_label = Label.new()
	xp_label.position = Vector2(334, 353)
	xp_label.size = Vector2(138, 14)
	xp_label.add_theme_font_size_override("font_size", 10)
	xp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(xp_label)

	coins_label = Label.new()
	coins_label.position = Vector2(334, 367)
	coins_label.size = Vector2(138, 12)
	coins_label.add_theme_font_size_override("font_size", 9)
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	coins_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coins_label)

	xp_bg = ColorRect.new()
	xp_bg.position = Vector2(334, 382)
	xp_bg.size = Vector2(138, 6)
	xp_bg.color = Color(0.04, 0.05, 0.07, 0.95)
	xp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(xp_bg)

	xp_fill = ColorRect.new()
	xp_fill.position = Vector2(334, 382)
	xp_fill.size = Vector2(0, 6)
	xp_fill.color = Color(0.55, 0.75, 1.0)
	xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(xp_fill)

	dial_label = Label.new()
	dial_label.position = Vector2(480, 358)
	dial_label.size = Vector2(150, 50)
	dial_label.add_theme_font_size_override("font_size", 10)
	dial_label.add_theme_constant_override("line_spacing", 1)
	dial_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dial_label)

	stamina_bg = ColorRect.new()
	stamina_bg.position = Vector2(8, 386)
	stamina_bg.size = Vector2(210, 7)
	stamina_bg.color = Color(0.04, 0.05, 0.07, 0.95)
	stamina_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_bg)

	stamina_fill = ColorRect.new()
	stamina_fill.position = Vector2(8, 386)
	stamina_fill.size = Vector2(210, 7)
	stamina_fill.color = Color(0.45, 0.9, 0.55)
	stamina_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_fill)

	stamina_label = Label.new()
	stamina_label.position = Vector2(8, 395)
	stamina_label.size = Vector2(210, 12)
	stamina_label.add_theme_font_size_override("font_size", 9)
	stamina_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_label)

	grab_label = Label.new()
	grab_label.position = Vector2(8, 409)
	grab_label.size = Vector2(230, 20)
	grab_label.add_theme_font_size_override("font_size", 8)
	grab_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grab_label.modulate = Color(1, 1, 1, 0.5)
	grab_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grab_label)

	# rotary dial in the sidebar, outside the map
	dial_view = DialView.new()
	dial_view.position = Vector2(712, 360)
	dial_view.size = Vector2(80, 80)
	add_child(dial_view)

	# boss bar in the sidebar
	boss_box = VBoxContainer.new()
	boss_box.position = Vector2(SIDEBAR_X + 9, 100)
	boss_box.custom_minimum_size = Vector2(SIDEBAR_W - 18, 0)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_label = Label.new()
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 9)
	boss_box.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(SIDEBAR_W - 18, 8)
	boss_bar.modulate = Color(1.0, 0.4, 0.4)
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_bar)

	remote_hint = Label.new()
	remote_hint.position = Vector2(SIDEBAR_X + 9, 132)
	remote_hint.size = Vector2(SIDEBAR_W - 18, 36)
	remote_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remote_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	remote_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	remote_hint.add_theme_font_size_override("font_size", 9)
	remote_hint.modulate = Color(1.0, 0.85, 0.4)
	remote_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remote_hint.visible = false
	add_child(remote_hint)

	time_label = Label.new()
	time_label.position = Vector2(SIDEBAR_X + 9, 330)
	time_label.size = Vector2(SIDEBAR_W - 18, 14)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_label.add_theme_font_size_override("font_size", 9)
	time_label.modulate = Color(1, 1, 1, 0.65)
	time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(time_label)

	# exit gate readout: the exit refuses to open until this reaches zero
	hostiles_label = Label.new()
	hostiles_label.position = Vector2(SIDEBAR_X + 9, 298)
	hostiles_label.size = Vector2(SIDEBAR_W - 18, 14)
	hostiles_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hostiles_label.add_theme_font_size_override("font_size", 9)
	hostiles_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hostiles_label)

	# hotbar in the bottom strip, below the PA/notification band; four slots fit before
	# the dial readout at x=480
	hotbar = HotbarUI.new()
	hotbar.position = Vector2(244, 398)
	add_child(hotbar)

	note_toast = PanelContainer.new()
	note_toast.position = Vector2(SIDEBAR_X + 8, 28)
	note_toast.size = Vector2(SIDEBAR_W - 16, 64)
	note_toast.custom_minimum_size = Vector2(SIDEBAR_W - 16, 64)
	note_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nstyle := StyleBoxFlat.new()
	nstyle.bg_color = Color(0.08, 0.08, 0.1, 0.92)
	nstyle.border_color = Color(0.75, 0.68, 0.45)
	nstyle.set_border_width_all(1)
	nstyle.set_corner_radius_all(2)
	note_toast.add_theme_stylebox_override("panel", nstyle)
	var nmargin := MarginContainer.new()
	nmargin.add_theme_constant_override("margin_left", 8)
	nmargin.add_theme_constant_override("margin_top", 4)
	nmargin.add_theme_constant_override("margin_right", 8)
	nmargin.add_theme_constant_override("margin_bottom", 4)
	note_toast.add_child(nmargin)
	note_label = Label.new()
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.add_theme_font_size_override("font_size", 9)
	nmargin.add_child(note_label)
	note_toast.visible = false
	add_child(note_toast)

	# gods' PA subtitle: a thin band over the bottom of the room, fades on its own
	pa_panel = PanelContainer.new()
	pa_panel.position = Vector2(SIDEBAR_X + 8, 28)
	pa_panel.size = Vector2(SIDEBAR_W - 16, 64)
	pa_panel.custom_minimum_size = Vector2(SIDEBAR_W - 16, 64)
	pa_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.05, 0.04, 0.07, 0.82)
	pstyle.border_color = Color(0.52, 0.36, 0.62)
	pstyle.set_border_width_all(1)
	pstyle.set_corner_radius_all(2)
	pa_panel.add_theme_stylebox_override("panel", pstyle)
	var pmargin := MarginContainer.new()
	pmargin.add_theme_constant_override("margin_left", 8)
	pmargin.add_theme_constant_override("margin_top", 3)
	pmargin.add_theme_constant_override("margin_right", 8)
	pmargin.add_theme_constant_override("margin_bottom", 3)
	pa_panel.add_child(pmargin)
	pa_label = Label.new()
	pa_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pa_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pa_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pa_label.add_theme_font_size_override("font_size", 9)
	pa_label.modulate = Color(0.88, 0.8, 1.0, 0.95)
	pmargin.add_child(pa_label)
	pa_panel.visible = false
	pa_panel.modulate = Color(1, 1, 1, 0)
	add_child(pa_panel)

	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resume_pressed.connect(_close_ui)
	pause_menu.inventory_pressed.connect(_open_inventory)
	pause_menu.journal_pressed.connect(func(): _open_journal(true))
	pause_menu.settings_pressed.connect(_open_settings)
	pause_menu.menu_pressed.connect(_go_menu)
	pause_menu.quit_pressed.connect(_quit_game)

	inventory = InventoryUI.new()
	add_child(inventory)
	inventory.closed.connect(_close_ui)

	journal = JournalUI.new()
	add_child(journal)
	journal.closed.connect(_on_journal_closed)

	settings_menu = SettingsMenu.new()
	add_child(settings_menu)
	settings_menu.closed.connect(_on_settings_closed)

	vendor_shop = VendorShop.new()
	add_child(vendor_shop)
	vendor_shop.closed.connect(_close_ui)

	dial_wheel = DialWheel.new()
	add_child(dial_wheel)

	GameState.dial_changed.connect(_on_dial)
	GameState.stamina_changed.connect(_on_stamina)
	GameState.hp_changed.connect(_on_hp)
	GameState.keys_changed.connect(_on_keys)
	GameState.boss_changed.connect(_on_boss)
	GameState.note_collected.connect(_on_note)
	GameState.cinematic_changed.connect(_on_cinematic)
	GameState.grab_mode_changed.connect(_on_grab_mode)
	GameState.hardcore_failed.connect(_on_hardcore_failed)
	GameState.xp_changed.connect(_on_xp)
	GameState.coins_changed.connect(_on_coins)
	GameState.vendor_requested.connect(_on_vendor_requested)
	GameState.room_cleared.connect(_refresh_hostiles)
	_on_grab_mode(GameState.grab_corners)
	_on_dial(GameState.dial)
	_on_stamina(GameState.stamina, GameState.max_stamina(), GameState.stamina_lock)
	_on_xp(GameState.xp_level, GameState.xp, GameState.xp_next())
	_on_coins(GameState.coins)
	_refresh_hostiles()
	_refresh_hp(false)
	_show_pa()
	var notice := GameState.take_notice()
	if not notice.is_empty():
		_show_toast(notice)


func _show_pa() -> void:
	if pa_text.strip_edges().is_empty():
		return
	var who := pa_speaker.strip_edges().to_upper()
	if who.is_empty():
		pa_label.text = pa_text
	else:
		pa_label.text = "%s: %s" % [who, pa_text]
	pa_panel.visible = true
	var tw := create_tween()
	tw.tween_property(pa_panel, "modulate", Color(1, 1, 1, 1), 0.5)
	tw.tween_interval(6.0)
	tw.tween_property(pa_panel, "modulate", Color(1, 1, 1, 0), 1.2)
	tw.tween_callback(func(): pa_panel.visible = false)


func _refresh_hp(animate: bool = true) -> void:
	health_bar.set_health(GameState.hp, GameState.hp_max(), animate)
	key_icons.set_counts(GameState.key_counts)


func _on_hp(_hp: int, _max_hp: int) -> void:
	_refresh_hp(true)


func _on_keys(_n: int) -> void:
	_refresh_hp(false)


func _on_dial(v: int) -> void:
	var bonus := GameState.dial_bonus(v)
	var suffix := " (+%d)" % bonus if bonus > 0 else ""
	var cost := "ALL" if v == GameState.MAX_DIAL else str(int(GameState.dial_stamina_cost(v)))
	dial_label.text = "DIAL %d/%d  COST %s\n%s\nDMG %d%s" % [v, GameState.max_dial,
		cost, GameState.dial_ability(v), GameState.dial_damage(v), suffix]
	_apply_forbidden_tint()


func _on_grab_mode(corners: bool) -> void:
	grab_label.text = "Q: CORNERS + SIDES  [Ctrl]" if corners else "Q: SIDES ONLY  [Ctrl]"
	grab_label.modulate = Color(1.0, 0.85, 0.4, 0.85) if not corners else Color(1, 1, 1, 0.5)


func _forbidden_tint_alpha() -> float:
	return 0.075 if GameState.dial == GameState.MAX_DIAL else 0.0


func _apply_forbidden_tint() -> void:
	if GameState.cinematic:
		return
	if tint_tween:
		tint_tween.kill()
	tint_tween = create_tween()
	tint_tween.tween_property(forbidden_tint, "color:a", _forbidden_tint_alpha(), 0.25)


func _on_hardcore_failed() -> void:
	if hardcore_overlay != null:
		return
	hardcore_overlay = Control.new()
	hardcore_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	hardcore_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hardcore_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(hardcore_overlay)

	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.008, 0.012, 0.84)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hardcore_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hardcore_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	var title := Label.new()
	title.text = "HARDCORE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(1.0, 0.24, 0.2))
	box.add_child(title)

	var over := Label.new()
	over.text = "RUN OVER"
	over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over.add_theme_font_size_override("font_size", 20)
	box.add_child(over)

	var info := Label.new()
	info.text = "Restarting at room 1. Relics, notes and upgrades are lost."
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 12)
	info.modulate = Color(1, 1, 1, 0.72)
	box.add_child(info)


func _on_cinematic(active: bool) -> void:
	if tint_tween:
		tint_tween.kill()
	tint_tween = create_tween()
	# the HUD runs while the world is paused, so this tween must too
	tint_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if active:
		tint_tween.tween_property(forbidden_tint, "color:a", 0.36, 0.2)
		tint_tween.tween_property(forbidden_tint, "color:a", 0.24, 0.55)
		tint_tween.tween_property(forbidden_tint, "color:a", 0.42, 0.2)
	else:
		tint_tween.tween_property(forbidden_tint, "color:a", _forbidden_tint_alpha(), 0.7)


func _on_stamina(value: float, max_value: float, lock: float) -> void:
	var ratio := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	stamina_fill.size = Vector2(stamina_bg.size.x * ratio, 7.0)
	if lock > 0.0:
		stamina_fill.color = Color(1.0, 0.35, 0.25)
		stamina_label.text = "EXHAUSTED %.1fs" % lock
		stamina_label.modulate = Color(1.0, 0.45, 0.35)
	else:
		stamina_fill.color = Color(0.45, 0.9, 0.55)
		stamina_label.text = "STA %d / %d" % [int(value), int(max_value)]
		stamina_label.modulate = Color(1, 1, 1, 0.8)


func _on_xp(level: int, value: int, next_value: int) -> void:
	xp_label.text = "LV %d   XP %d/%d" % [level, value, next_value]
	xp_label.modulate = Color(0.78, 0.88, 1.0, 0.95)
	xp_fill.size = Vector2(xp_bg.size.x * clampf(float(value) / float(maxi(next_value, 1)),
		0.0, 1.0), 6.0)


func _on_coins(value: int) -> void:
	coins_label.text = "COINS %d" % value


func _refresh_hostiles() -> void:
	var alive := GameState.enemies_remaining()
	if alive > 0:
		hostiles_label.text = "HOSTILES %d  (exit sealed)" % alive
		hostiles_label.modulate = Color(1.0, 0.48, 0.4, 0.95)
	else:
		hostiles_label.text = "ROOM CLEAR  (exit open)"
		hostiles_label.modulate = Color(0.5, 0.95, 0.55, 0.95)
	if _last_hostiles > 0 and alive == 0:
		_show_toast("Room clear - all enemies defeated. Exit unlocked.")
	_last_hostiles = alive


func _on_boss(hp: int, max_hp: int, boss_name: String) -> void:
	boss_box.visible = max_hp > 0
	boss_label.text = boss_name
	boss_bar.max_value = maxf(float(max_hp), 1.0)
	boss_bar.value = hp


func _on_note(text: String) -> void:
	_show_toast("Lore note: " + text)


func _show_toast(text: String) -> void:
	note_label.text = text
	note_toast.visible = true
	note_toast.modulate.a = 1.0
	if note_tween:
		note_tween.kill()
	note_tween = create_tween()
	note_tween.tween_interval(4.5)
	note_tween.tween_property(note_toast, "modulate:a", 0.0, 0.5)
	note_tween.finished.connect(func(): note_toast.visible = false)


func _process(delta: float) -> void:
	if dial_wheel.visible and not Input.is_action_pressed("power_wheel"):
		_close_power_wheel()
	if get_tree().paused:
		remote_hint.visible = false
		return
	room_time += delta
	GameState.total_time += delta
	time_label.text = "R %.1f  T %.1f" % [room_time, GameState.total_time]

	_hostile_timer -= delta
	if _hostile_timer <= 0.0:
		_hostile_timer = 0.25
		_refresh_hostiles()

	var aiming := GameState.has_remote and (GameState.remote_aim_active
		or Input.is_action_pressed("remote_aim"))
	remote_hint.visible = aiming
	if aiming:
		if GameState.remote_ready():
			remote_hint.text = "REMOTE (T): press a direction" if GameState.remote_aim_active \
				else "REMOTE: press a direction"
		else:
			remote_hint.text = "REMOTE: %.1fs" % GameState.remote_cd


func _input(event: InputEvent) -> void:
	if GameState.cinematic:
		return
	if vendor_shop.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			vendor_shop.close()
			get_viewport().set_input_as_handled()
		return
	if dial_wheel.visible:
		if event.is_action_released("power_wheel"):
			_close_power_wheel()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("power_wheel"):
		if not get_tree().paused and not pause_menu.visible and not inventory.visible \
				and not journal.visible and not settings_menu.visible and _can_open_ui():
			_open_power_wheel()
		get_viewport().set_input_as_handled()
		return
	if settings_menu.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			settings_menu.close()
			get_viewport().set_input_as_handled()
		return
	if journal.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory") \
				or event.is_action_pressed("journal"):
			journal.close()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if inventory.visible or pause_menu.visible:
			_close_ui()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory"):
		if inventory.visible:
			_close_ui()
		elif pause_menu.visible:
			_open_inventory()
		else:
			_open_inventory()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("journal"):
		if pause_menu.visible:
			_open_journal(true)
		elif not inventory.visible:
			_open_journal(false)
		get_viewport().set_input_as_handled()
		return
	if pause_menu.visible or inventory.visible:
		return
	if event.is_action_pressed("hotbar_1"):
		hotbar.select(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hotbar_2"):
		hotbar.select(1)
		GameState.throw_rock(Vector2.ZERO)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hotbar_3"):
		hotbar.select(2)
		GameState.use_bandage()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hotbar_4"):
		hotbar.select(3)
		GameState.toggle_torch()
		get_viewport().set_input_as_handled()


func _can_open_ui() -> bool:
	if _ui_paused:
		return true
	var cam = get_viewport().get_camera_2d()
	if cam != null and cam.has_method("add_shake") and cam.transitioning:
		return false
	return true


func _open_power_wheel() -> void:
	if GameState.power_wheel_open:
		return
	GameState.remote_aim_active = false
	GameState.power_wheel_open = true
	Engine.time_scale = GameState.GAME_SPEED * 0.25
	remote_hint.visible = false
	dial_wheel.size = get_viewport().get_visible_rect().size
	dial_wheel.open()
	var win := get_window()
	Input.warp_mouse(Vector2(win.size) / 2.0)


func _close_power_wheel() -> void:
	if not GameState.power_wheel_open:
		return
	GameState.power_wheel_open = false
	Engine.time_scale = GameState.GAME_SPEED
	dial_wheel.commit()


func _exit_tree() -> void:
	if GameState.power_wheel_open:
		GameState.power_wheel_open = false
		Engine.time_scale = GameState.GAME_SPEED


func _on_vendor_requested(_vendor) -> void:
	_open_vendor()


func _open_vendor() -> void:
	if not _can_open_ui():
		return
	GameState.remote_aim_active = false
	_ui_paused = true
	get_tree().paused = true
	settings_menu.close(true)
	journal.close(true)
	pause_menu.close()
	inventory.close(true)
	vendor_shop.open()


func _open_pause() -> void:
	if not _can_open_ui():
		return
	GameState.remote_aim_active = false
	_ui_paused = true
	get_tree().paused = true
	settings_menu.close(true)
	journal.close(true)
	inventory.close(true)
	pause_menu.open()


func _open_inventory() -> void:
	if not _can_open_ui():
		return
	GameState.remote_aim_active = false
	_ui_paused = true
	get_tree().paused = true
	settings_menu.close(true)
	journal.close(true)
	pause_menu.close()
	inventory.open()


func _open_journal(from_pause: bool) -> void:
	if not _can_open_ui():
		return
	GameState.remote_aim_active = false
	_ui_paused = true
	journal_from_pause = from_pause
	get_tree().paused = true
	settings_menu.close(true)
	pause_menu.close()
	inventory.close(true)
	journal.open()


func _on_journal_closed() -> void:
	if journal_from_pause:
		pause_menu.open()
	else:
		_close_ui()


func _open_settings() -> void:
	if not _can_open_ui():
		return
	GameState.remote_aim_active = false
	_ui_paused = true
	get_tree().paused = true
	pause_menu.close()
	inventory.close(true)
	journal.close(true)
	settings_menu.open()


func _on_settings_closed() -> void:
	if _ui_paused:
		pause_menu.open()


func _close_ui() -> void:
	settings_menu.close(true)
	pause_menu.close()
	inventory.close(true)
	journal.close(true)
	vendor_shop.close(true)
	if _ui_paused:
		_ui_paused = false
		get_tree().paused = false


func _go_menu() -> void:
	_close_ui()
	GameState.go_menu()


func _quit_game() -> void:
	get_tree().quit()
