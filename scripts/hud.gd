extends CanvasLayer
# Built entirely in code, created by level.gd. No scene needed.

const DialView := preload("res://scripts/dial_view.gd")
const PauseMenu := preload("res://scripts/pause_menu.gd")
const InventoryUI := preload("res://scripts/inventory_ui.gd")
const HotbarUI := preload("res://scripts/hotbar_ui.gd")
const JournalUI := preload("res://scripts/journal_ui.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const DialWheel := preload("res://scripts/dial_wheel.gd")

var room_title := ""
var hp_label: Label
var dial_label: Label
var stamina_bg: ColorRect
var stamina_fill: ColorRect
var stamina_label: Label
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
var _ui_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10     # above the darkness overlay (layer 5), which sits above the world

	# compact top strip: status only, so the play area stays clear
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(640, 22)
	top_bar.custom_minimum_size = Vector2(640, 22)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.03, 0.03, 0.05, 0.55)
	top_bar.add_theme_stylebox_override("panel", top_style)
	add_child(top_bar)

	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 6)
	top_margin.add_theme_constant_override("margin_right", 6)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(row)

	var title := Label.new()
	title.text = room_title
	title.add_theme_font_size_override("font_size", 10)
	row.add_child(title)

	hp_label = Label.new()
	hp_label.add_theme_font_size_override("font_size", 10)
	row.add_child(hp_label)

	dial_label = Label.new()
	dial_label.add_theme_font_size_override("font_size", 10)
	row.add_child(dial_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	time_label = Label.new()
	time_label.add_theme_font_size_override("font_size", 10)
	row.add_child(time_label)

	# stamina strip under the top bar, left side
	stamina_bg = ColorRect.new()
	stamina_bg.position = Vector2(8, 24)
	stamina_bg.size = Vector2(104, 7)
	stamina_bg.color = Color(0.04, 0.05, 0.07, 0.9)
	stamina_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_bg)

	stamina_fill = ColorRect.new()
	stamina_fill.position = Vector2(8, 24)
	stamina_fill.size = Vector2(104, 7)
	stamina_fill.color = Color(0.45, 0.9, 0.55)
	stamina_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_fill)

	stamina_label = Label.new()
	stamina_label.position = Vector2(8, 33)
	stamina_label.size = Vector2(108, 12)
	stamina_label.add_theme_font_size_override("font_size", 10)
	stamina_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina_label)

	# rotary dial, bottom-right margin, outside the room
	dial_view = DialView.new()
	dial_view.position = Vector2(560, 268)
	dial_view.size = Vector2(80, 80)
	add_child(dial_view)

	# hotbar, bottom-center
	hotbar = HotbarUI.new()
	hotbar.position = Vector2(252, 312)
	add_child(hotbar)

	remote_hint = Label.new()
	remote_hint.position = Vector2(198, 290)
	remote_hint.size = Vector2(244, 16)
	remote_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remote_hint.add_theme_font_size_override("font_size", 10)
	remote_hint.modulate = Color(1.0, 0.85, 0.4)
	remote_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remote_hint.visible = false
	add_child(remote_hint)

	# boss bar, under the top strip
	boss_box = VBoxContainer.new()
	boss_box.position = Vector2(200, 22)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_label = Label.new()
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 10)
	boss_box.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(240, 8)
	boss_bar.modulate = Color(1.0, 0.4, 0.4)
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_bar)

	note_toast = PanelContainer.new()
	note_toast.position = Vector2(120, 26)
	note_toast.size = Vector2(400, 46)
	note_toast.custom_minimum_size = Vector2(400, 46)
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
	note_label.add_theme_font_size_override("font_size", 10)
	nmargin.add_child(note_label)
	note_toast.visible = false
	add_child(note_toast)

	# gods' PA subtitle: a thin band over the bottom of the room, fades on its own
	pa_panel = PanelContainer.new()
	pa_panel.position = Vector2(60, 264)
	pa_panel.size = Vector2(520, 34)
	pa_panel.custom_minimum_size = Vector2(520, 34)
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
	pa_label.add_theme_font_size_override("font_size", 10)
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

	dial_wheel = DialWheel.new()
	add_child(dial_wheel)

	GameState.dial_changed.connect(_on_dial)
	GameState.stamina_changed.connect(_on_stamina)
	GameState.hp_changed.connect(_on_hp)
	GameState.keys_changed.connect(_on_keys)
	GameState.boss_changed.connect(_on_boss)
	GameState.note_collected.connect(_on_note)
	_on_dial(GameState.dial)
	_on_stamina(GameState.stamina, GameState.STAMINA_MAX, GameState.stamina_lock)
	_refresh_hp()
	_show_pa()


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


func _refresh_hp() -> void:
	var key_text := "Keys %d" % GameState.keys
	var bits := ""
	for k in ["gold", "red", "blue", "green"]:
		var n := GameState.key_count(k)
		if n > 0:
			if bits != "":
				bits += ", "
			bits += "%s %d" % [k, n]
	if bits != "":
		key_text += " (" + bits + ")"
	hp_label.text = "HP %d/%d   %s" % [GameState.hp, GameState.hp_max(), key_text]


func _on_hp(_hp: int, _max_hp: int) -> void:
	_refresh_hp()


func _on_keys(_n: int) -> void:
	_refresh_hp()


func _on_dial(v: int) -> void:
	dial_label.text = "DIAL %d/%d  %s  DMG %d" % [v, GameState.max_dial,
		GameState.dial_ability(v), GameState.dial_damage(v)]


func _on_stamina(value: float, max_value: float, lock: float) -> void:
	var ratio := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	stamina_fill.size = Vector2(104.0 * ratio, 7.0)
	if lock > 0.0:
		stamina_fill.color = Color(1.0, 0.35, 0.25)
		stamina_label.text = "EXHAUSTED %.1fs" % lock
		stamina_label.modulate = Color(1.0, 0.45, 0.35)
	else:
		stamina_fill.color = Color(0.45, 0.9, 0.55)
		stamina_label.text = "STA %d / %d" % [int(value), int(max_value)]
		stamina_label.modulate = Color(1, 1, 1, 0.8)


func _on_boss(hp: int, max_hp: int, boss_name: String) -> void:
	boss_box.visible = max_hp > 0
	boss_label.text = boss_name
	boss_bar.max_value = maxf(float(max_hp), 1.0)
	boss_bar.value = hp


func _on_note(text: String) -> void:
	note_label.text = "Lore note: " + text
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

	var aiming := Input.is_action_pressed("remote_aim") and GameState.has_remote
	remote_hint.visible = aiming
	if aiming:
		if GameState.remote_ready():
			remote_hint.text = "REMOTE: press a direction"
		else:
			remote_hint.text = "REMOTE: %.1fs" % GameState.remote_cd


func _input(event: InputEvent) -> void:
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


func _open_pause() -> void:
	if not _can_open_ui():
		return
	_ui_paused = true
	get_tree().paused = true
	settings_menu.close(true)
	journal.close(true)
	inventory.close(true)
	pause_menu.open()


func _open_inventory() -> void:
	if not _can_open_ui():
		return
	_ui_paused = true
	get_tree().paused = true
	settings_menu.close(true)
	journal.close(true)
	pause_menu.close()
	inventory.open()


func _open_journal(from_pause: bool) -> void:
	if not _can_open_ui():
		return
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
	if _ui_paused:
		_ui_paused = false
		get_tree().paused = false


func _go_menu() -> void:
	_close_ui()
	GameState.go_menu()


func _quit_game() -> void:
	get_tree().quit()
