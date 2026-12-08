extends Node
# AUTOLOAD name: GameState  (must be listed BEFORE Music)

signal dial_changed(value: int)
signal stamina_changed(stamina: float, max_stamina: float, lock: float)
signal shake(amount: float)
signal hp_changed(hp: int, max_hp: int)
signal keys_changed(n: int)
signal boss_changed(hp: int, max_hp: int, boss_name: String)
signal notes_changed(n: int)
signal note_collected(text: String)
signal items_changed
signal collectibles_changed(n: int)
signal secrets_changed(n: int)

const GAME_SPEED := 0.85   # 1.0 = original speed. Scales EVERYTHING: player, enemies, bolts, timers
const TILE := 32
const GRID := Rect2i(0, 0, 40, 22)   # tiles searched by enemy pathfinding
const BASE_HP := 3
const MIN_DIAL := 1
const MAX_DIAL := 11
const KEY_COLORS := {
	"gold": Color(1.0, 0.85, 0.3),
	"red": Color(1.0, 0.3, 0.25),
	"blue": Color(0.35, 0.65, 1.0),
	"green": Color(0.35, 1.0, 0.5),
}
const BloodScript := preload("res://scripts/blood.gd")
const RockJrScript := preload("res://scripts/rock_jr.gd")
const REMOTE_COOLDOWN := 10.0
const STAMINA_MAX := 100.0
const STAMINA_COST := [0.0, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0, 30.0, 100.0]
const KICK_STAMINA_COST := 18.0
const STAMINA_REGEN := 16.0
const STAMINA_REGEN_DELAY := 0.9
const STAMINA_LOCK_TIME := 5.0
const MENU_SCENE := "res://scenes/main_menu.tscn"
const END_SCENE := "res://scenes/end_screen.tscn"
const SAVE_PATH := "user://save.cfg"
const SAVE_VERSION := 1

# Boulder damage per dial. High dials hit MUCH harder: dial 11 is 23x dial 1, while
# remaining just short of the boss's 24 HP so it is strong but never an instant kill.
const DIAL_DAMAGE := [1, 2, 3, 5, 7, 9, 12, 15, 18, 21, 23]

# What each dial setting does to a push. The HUD and the power wheel both read these,
# so the player can see what they are paying stamina for.
const DIAL_ABILITY := ["PUSH", "PUSH", "SLIDE", "SLIDE", "SMASH", "SMASH",
	"RICOCHET", "RICOCHET", "SHOCK", "SHOCK", "BREAK"]
const DIAL_ABILITY_NOTE := [
	"one tile per push, no stamina",
	"one tile per push, no stamina",
	"slides until it hits something",
	"slides until it hits something",
	"slides, smashes cracked walls",
	"slides, smashes cracked walls",
	"ricochets off one wall, twice",
	"ricochets off one wall, twice",
	"shockwave when it stops, flips levers",
	"shockwave when it stops, flips levers",
	"unstoppable: doors and levers too",
]

# Add your rooms here, in play order.
var levels: Array[String] = [
	"res://scenes/levels/level_01.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
	"res://scenes/levels/level_04.tscn",
	"res://scenes/levels/level_05.tscn",
	"res://scenes/levels/level_06.tscn",
	"res://scenes/levels/level_07.tscn",
	"res://scenes/levels/level_08.tscn",
	"res://scenes/levels/level_09.tscn",
	"res://scenes/levels/level_10.tscn",
	"res://scenes/levels/level_11.tscn",
	"res://scenes/levels/level_12.tscn",
]

var dial := 1
var stamina := STAMINA_MAX
var stamina_lock := 0.0
var stamina_idle := STAMINA_REGEN_DELAY
var max_dial := 11
var level_index := 0
var total_time := 0.0
var hp := 3
var hp_bonus := 0          # +max hp from chests, lasts for the whole run
var keys := 0
var key_counts := {}       # key_id -> how many of that colour we hold
var notes: Array[Dictionary] = []   # collected lore notes: {id, text}
var note_ids := {}
var collectibles: Array[Dictionary] = []   # {id, label}
var collectible_ids := {}
var secrets: Array[Dictionary] = []        # {id, name}
var secret_ids := {}
var item_counts := {"bandage": 1, "flask": 0}
var has_remote := true
var rock_jr_ready := true
var remote_cd := 0.0
var opened_chests := {}    # run-wide: chests whose reward must not repeat
var step_time := 0.1       # duration of the player's current step; the boulder syncs to it
var tile_owner := {}       # Vector2i -> enemy / boulder standing in OR moving into that tile
var room_tiles := Vector2i(20, 11)   # set by camera_rig; one screen-sized room in tiles
var power_wheel_open := false


func _ready() -> void:
	Engine.time_scale = GAME_SPEED
	# Input actions are created here, no Input Map setup needed.
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("restart", [KEY_R])
	_add_action("grab", [KEY_Q])
	_add_action("kick", [KEY_E, KEY_SHIFT])
	_add_action("pause", [KEY_ESCAPE])
	_add_action("inventory", [KEY_TAB, KEY_I])
	_add_action("journal", [KEY_L])
	_add_action("hotbar_1", [KEY_1])
	_add_action("hotbar_2", [KEY_2])
	_add_action("hotbar_3", [KEY_3])
	_add_action("power_wheel", [KEY_F])
	_add_action("remote_aim", [])
	_remove_key_from_action("remote_aim", KEY_F)
	_add_mouse_action("remote_aim", MOUSE_BUTTON_RIGHT)


func _process(delta: float) -> void:
	if remote_cd > 0.0:
		remote_cd = maxf(remote_cd - delta, 0.0)
	_update_stamina(delta)


func _update_stamina(delta: float) -> void:
	if stamina_lock > 0.0:
		stamina_lock = maxf(stamina_lock - delta, 0.0)
		if stamina_lock <= 0.0:
			stamina_idle = STAMINA_REGEN_DELAY
		stamina_changed.emit(stamina, STAMINA_MAX, stamina_lock)
		return
	stamina_idle += delta
	if stamina_idle >= STAMINA_REGEN_DELAY:
		var before := stamina
		stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * Settings.stamina_regen_mult() * delta)
		if not is_equal_approx(before, stamina):
			stamina_changed.emit(stamina, STAMINA_MAX, 0.0)


func _remove_key_from_action(action_name: String, key: int) -> void:
	if not InputMap.has_action(action_name):
		return
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and ev.physical_keycode == key:
			InputMap.action_erase_event(action_name, ev)


func _add_mouse_action(action_name: String, button: int) -> void:
	if not InputMap.has_action(action_name):
		return
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventMouseButton and ev.button_index == button:
			return
	var mouse := InputEventMouseButton.new()
	mouse.button_index = button as MouseButton
	InputMap.action_add_event(action_name, mouse)


func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k as Key
		InputMap.action_add_event(action_name, ev)


# ---------- helpers ----------

func tile_of(pos: Vector2) -> Vector2i:
	return Vector2i((pos / TILE).floor())


# Tile occupancy. Enemies and the boulder claim the tile they stand on AND the tile they
# are moving into, so nothing can step into (or through) a tile that is already taken.
func occupant_at(tile: Vector2i, who = null):
	var o = tile_owner.get(tile)
	if o == null or not is_instance_valid(o) or o == who or o.is_queued_for_deletion():
		return null
	return o


func claim_tile(tile: Vector2i, who) -> bool:
	if occupant_at(tile, who) != null:
		return false
	tile_owner[tile] = who
	return true


func release_tile(tile: Vector2i, who) -> void:
	if tile_owner.get(tile) == who:
		tile_owner.erase(tile)


func release_all(who) -> void:
	for t in tile_owner.keys():
		if tile_owner[t] == who:
			tile_owner.erase(t)


func snap(p: Vector2) -> Vector2:
	# snap a position to the center of its tile
	return (p / TILE).floor() * TILE + Vector2(TILE, TILE) / 2.0


func node_at(group: String, pos: Vector2):
	# first node of `group` standing on the tile at `pos`, or null
	for n in get_tree().get_nodes_in_group(group):
		if n is Node2D and not n.is_queued_for_deletion():
			if n.global_position.distance_to(pos) < TILE * 0.5:
				return n
	return null


# ---------- rooms ----------

func room_of(pos: Vector2) -> Vector2i:
	# the level is a grid of equal, screen-sized rooms; this says which one a point is in
	var room_px := Vector2(room_tiles) * float(TILE)
	if room_px.x <= 0.0 or room_px.y <= 0.0:
		return Vector2i.ZERO
	return Vector2i((pos / room_px).floor())


func same_room(a: Vector2, b: Vector2) -> bool:
	return room_of(a) == room_of(b)


# ---------- effects ----------

func popup(text: String, pos: Vector2) -> void:
	# short floating label in the world, used by pickups and locked doors
	var scene := get_tree().current_scene
	if scene == null:
		return
	var l := Label.new()
	l.text = text
	l.position = pos + Vector2(-28, -14)
	l.z_index = 40
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 3)
	scene.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 24.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.finished.connect(l.queue_free)


func spawn_blood(pos: Vector2, count: int = 12, speed: float = 80.0,
		color: Color = Color(0.8, 0.08, 0.1)) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var b := BloodScript.new()
	scene.add_child(b)
	b.global_position = pos
	b.burst(count, speed, color)


# ---------- dial / stamina ----------

func setup_room(start_dial: int, room_max_dial: int) -> void:
	dial = clampi(start_dial, MIN_DIAL, MAX_DIAL)
	max_dial = clampi(room_max_dial, MIN_DIAL, MAX_DIAL)
	stamina = STAMINA_MAX
	stamina_lock = 0.0
	stamina_idle = STAMINA_REGEN_DELAY
	hp = hp_max()
	keys = 0
	key_counts.clear()
	if not rock_jr_ready:
		rock_jr_ready = true     # recovered between rooms; no soft-lock
	hp_changed.emit(hp, hp_max())
	keys_changed.emit(keys)
	boss_changed.emit(0, 0, "")
	dial_changed.emit(dial)
	stamina_changed.emit(stamina, STAMINA_MAX, stamina_lock)
	save_run()     # every room start is a save point


func set_dial(value: int) -> void:
	dial = clampi(value, MIN_DIAL, max_dial)
	dial_changed.emit(dial)
	if dial >= 9:
		shake.emit(float(dial - 8))


func dial_stamina_cost(value: int = -1) -> float:
	var d := dial if value < 0 else clampi(value, MIN_DIAL, MAX_DIAL)
	return STAMINA_COST[d - 1]


func dial_damage(value: int = -1) -> int:
	var d := dial if value < 0 else clampi(value, MIN_DIAL, MAX_DIAL)
	return DIAL_DAMAGE[d - 1]


func dial_ability(value: int = -1) -> String:
	var d := dial if value < 0 else clampi(value, MIN_DIAL, MAX_DIAL)
	return DIAL_ABILITY[d - 1]


func dial_ability_note(value: int = -1) -> String:
	var d := dial if value < 0 else clampi(value, MIN_DIAL, MAX_DIAL)
	return DIAL_ABILITY_NOTE[d - 1]


func can_afford_dial() -> bool:
	return can_afford_value(dial)


func can_afford_value(value: int) -> bool:
	if stamina_lock > 0.0:
		return false
	var d := clampi(value, MIN_DIAL, MAX_DIAL)
	if d == MAX_DIAL:
		return stamina > 0.5
	return stamina + 0.001 >= dial_stamina_cost(d)


func spend_dial_stamina() -> bool:
	if not can_afford_dial():
		return false
	if dial == MAX_DIAL:
		stamina = 0.0
		stamina_lock = STAMINA_LOCK_TIME
		stamina_idle = 0.0
		stamina_changed.emit(stamina, STAMINA_MAX, stamina_lock)
		return true
	var cost := dial_stamina_cost()
	if cost > 0.0:
		stamina = maxf(0.0, stamina - cost)
		stamina_idle = 0.0
		stamina_changed.emit(stamina, STAMINA_MAX, 0.0)
	return true


func can_afford_kick() -> bool:
	return stamina_lock <= 0.0 and stamina + 0.001 >= KICK_STAMINA_COST


func spend_kick_stamina() -> bool:
	if not can_afford_kick():
		return false
	stamina = maxf(0.0, stamina - KICK_STAMINA_COST)
	stamina_idle = 0.0
	stamina_changed.emit(stamina, STAMINA_MAX, 0.0)
	return true


func add_stamina(n: float) -> void:
	stamina = minf(STAMINA_MAX, stamina + n)
	stamina_changed.emit(stamina, STAMINA_MAX, stamina_lock)


# ---------- player health, keys, chests ----------

func hp_max() -> int:
	return maxi(1, BASE_HP + Settings.player_hp_bonus() + hp_bonus)


func on_difficulty_changed() -> void:
	hp = mini(hp, hp_max())
	hp_changed.emit(hp, hp_max())


func damage_player(n: int) -> void:
	hp = maxi(hp - n, 0)
	hp_changed.emit(hp, hp_max())


func heal(n: int) -> void:
	hp = mini(hp + n, hp_max())
	hp_changed.emit(hp, hp_max())


func add_max_hp(n: int) -> void:
	hp_bonus += n
	hp += n
	hp_changed.emit(hp, hp_max())


func add_key(key_id: String = "gold") -> void:
	keys += 1
	key_counts[key_id] = int(key_counts.get(key_id, 0)) + 1
	keys_changed.emit(keys)


func use_key(key_id: String = "gold") -> bool:
	if keys <= 0:
		return false
	var have := int(key_counts.get(key_id, 0))
	if have <= 0:
		return false
	key_counts[key_id] = have - 1
	keys -= 1
	keys_changed.emit(keys)
	return true


func key_count(key_id: String) -> int:
	return int(key_counts.get(key_id, 0))


# ---------- lore notes ----------

func has_note(note_id: String) -> bool:
	return note_ids.has(note_id)


func collect_note(note_id: String, text: String) -> bool:
	if note_id.is_empty():
		note_id = "note_%d" % notes.size()
	if note_ids.has(note_id):
		return false
	note_ids[note_id] = true
	notes.append({"id": note_id, "text": text})
	notes_changed.emit(notes.size())
	note_collected.emit(text)
	return true


func clear_notes() -> void:
	notes.clear()
	note_ids.clear()


# ---------- journal collectibles / secrets ----------

func has_collectible(item_id: String) -> bool:
	return collectible_ids.has(item_id)


func collect_collectible(item_id: String, label: String) -> bool:
	if item_id.is_empty():
		item_id = "collectible_%d" % collectibles.size()
	if collectible_ids.has(item_id):
		return false
	collectible_ids[item_id] = true
	collectibles.append({"id": item_id, "label": label})
	collectibles_changed.emit(collectibles.size())
	return true


func has_secret(secret_id: String) -> bool:
	return secret_ids.has(secret_id)


func discover_secret(secret_id: String, secret_name: String) -> bool:
	if secret_id.is_empty():
		secret_id = "secret_%d" % secrets.size()
	if secret_ids.has(secret_id):
		return false
	secret_ids[secret_id] = true
	secrets.append({"id": secret_id, "name": secret_name})
	secrets_changed.emit(secrets.size())
	return true


func clear_journal() -> void:
	notes.clear()
	note_ids.clear()
	collectibles.clear()
	collectible_ids.clear()
	secrets.clear()
	secret_ids.clear()


# ---------- usable items ----------

func item_count(item_id: String) -> int:
	match item_id:
		"remote":
			return 1 if has_remote else 0
		"rock_jr":
			return 1 if rock_jr_ready else 0
		_:
			return int(item_counts.get(item_id, 0))


func add_item(item_id: String, n: int = 1) -> void:
	item_counts[item_id] = int(item_counts.get(item_id, 0)) + n
	items_changed.emit()


func use_bandage() -> bool:
	if int(item_counts.get("bandage", 0)) <= 0:
		popup("No bandages", _player_pos())
		return false
	if hp >= hp_max():
		popup("HP is already full", _player_pos())
		return false
	item_counts["bandage"] = int(item_counts["bandage"]) - 1
	heal(1)
	items_changed.emit()
	return true


func use_flask() -> bool:
	if int(item_counts.get("flask", 0)) <= 0:
		return false
	item_counts["flask"] = int(item_counts["flask"]) - 1
	add_stamina(50.0)
	items_changed.emit()
	return true


func remote_ready() -> bool:
	return has_remote and remote_cd <= 0.0


func use_remote(dir: Vector2) -> bool:
	if not remote_ready():
		return false
	var b = get_tree().get_first_node_in_group("boulder")
	if b == null or not b.remote_move(dir):
		return false
	remote_cd = REMOTE_COOLDOWN
	items_changed.emit()
	return true


func throw_rock(dir: Vector2) -> bool:
	if not rock_jr_ready:
		popup("Rock Jr. is on the ground", _player_pos())
		return false
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return false
	var d := dir
	if d == Vector2.ZERO:
		d = p.last_dir
	if d == Vector2.ZERO:
		d = Vector2.DOWN
	rock_jr_ready = false
	var r = RockJrScript.new()
	var scene := get_tree().current_scene
	if scene == null:
		rock_jr_ready = true
		return false
	scene.add_child(r)
	r.global_position = p.global_position
	r.launch(d.normalized(), true, 0.0)
	items_changed.emit()
	return true


func try_parry() -> bool:
	if not rock_jr_ready:
		return false
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return false
	rock_jr_ready = false
	var r = RockJrScript.new()
	var scene := get_tree().current_scene
	if scene == null:
		rock_jr_ready = true
		return false
	scene.add_child(r)
	r.global_position = p.global_position
	r.launch(Vector2.ZERO, false, 2.5)
	items_changed.emit()
	return true


func recover_rock_jr() -> void:
	if rock_jr_ready:
		return
	rock_jr_ready = true
	items_changed.emit()


func _player_pos() -> Vector2:
	var p = get_tree().get_first_node_in_group("player")
	return p.global_position if p != null else Vector2.ZERO


# ---------- scenes ----------

func sync_level(path: String) -> void:
	# lets you press F6 on any level and still progress correctly
	var i := levels.find(path)
	if i >= 0:
		level_index = i


func restart_room() -> void:
	get_tree().reload_current_scene.call_deferred()


func start_game() -> void:
	level_index = 0
	total_time = 0.0
	hp_bonus = 0
	opened_chests.clear()
	clear_journal()
	item_counts = {"bandage": 1, "flask": 0}
	has_remote = true
	rock_jr_ready = true
	remote_cd = 0.0
	stamina = STAMINA_MAX
	stamina_lock = 0.0
	power_wheel_open = false
	Engine.time_scale = GAME_SPEED
	get_tree().change_scene_to_file.call_deferred(levels[0])


func next_level() -> void:
	level_index += 1
	if level_index >= levels.size():
		clear_save()
		get_tree().change_scene_to_file.call_deferred(END_SCENE)
	else:
		save_run()
		get_tree().change_scene_to_file.call_deferred(levels[level_index])


func go_menu() -> void:
	save_run()
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


# ---------- saves ----------
# One slot, written every time a room starts, so closing the game mid-run resumes at the
# start of the room you were in. Rooms always begin at full HP, so health is not stored.

func has_save() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return false
	return int(cf.get_value("run", "version", 0)) == SAVE_VERSION


func saved_room_index() -> int:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return -1
	if int(cf.get_value("run", "version", 0)) != SAVE_VERSION:
		return -1
	return clampi(int(cf.get_value("run", "level_index", 0)), 0, levels.size() - 1)


func save_run() -> void:
	if levels.is_empty():
		return
	if level_index < 0 or level_index >= levels.size():
		clear_save()   # the run is finished; do not leave a resume point behind
		return
	var cf := ConfigFile.new()
	cf.set_value("run", "version", SAVE_VERSION)
	cf.set_value("run", "level_index", clampi(level_index, 0, levels.size() - 1))
	cf.set_value("run", "total_time", total_time)
	cf.set_value("run", "hp_bonus", hp_bonus)
	cf.set_value("run", "notes", notes)
	cf.set_value("run", "collectibles", collectibles)
	cf.set_value("run", "secrets", secrets)
	cf.set_value("run", "items", item_counts)
	cf.set_value("run", "has_remote", has_remote)
	cf.set_value("run", "opened_chests", opened_chests)
	var err := cf.save(SAVE_PATH)
	if err != OK:
		push_warning("Rock & Brock: could not write the save file (%s)" % error_string(err))


func load_run() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return false
	if int(cf.get_value("run", "version", 0)) != SAVE_VERSION:
		return false
	level_index = clampi(int(cf.get_value("run", "level_index", 0)), 0, levels.size() - 1)
	total_time = float(cf.get_value("run", "total_time", 0.0))
	hp_bonus = int(cf.get_value("run", "hp_bonus", 0))
	notes.clear()
	note_ids.clear()
	for note in cf.get_value("run", "notes", []):
		if note is Dictionary and note.has("id"):
			notes.append({"id": str(note["id"]), "text": str(note.get("text", ""))})
			note_ids[str(note["id"])] = true
	collectibles.clear()
	collectible_ids.clear()
	for item in cf.get_value("run", "collectibles", []):
		if item is Dictionary and item.has("id"):
			collectibles.append({"id": str(item["id"]), "label": str(item.get("label", "Relic"))})
			collectible_ids[str(item["id"])] = true
	secrets.clear()
	secret_ids.clear()
	for secret in cf.get_value("run", "secrets", []):
		if secret is Dictionary and secret.has("id"):
			secrets.append({"id": str(secret["id"]), "name": str(secret.get("name", "Hidden chamber"))})
			secret_ids[str(secret["id"])] = true
	item_counts = {"bandage": 1, "flask": 0}
	var stored_items = cf.get_value("run", "items", {})
	if stored_items is Dictionary:
		for key in stored_items.keys():
			item_counts[str(key)] = int(stored_items[key])
	has_remote = bool(cf.get_value("run", "has_remote", true))
	opened_chests = {}
	var chests = cf.get_value("run", "opened_chests", {})
	if chests is Dictionary:
		opened_chests = chests.duplicate()
	rock_jr_ready = true
	remote_cd = 0.0
	stamina = STAMINA_MAX
	stamina_lock = 0.0
	stamina_idle = STAMINA_REGEN_DELAY
	dial = MIN_DIAL
	power_wheel_open = false
	Engine.time_scale = GAME_SPEED
	notes_changed.emit(notes.size())
	collectibles_changed.emit(collectibles.size())
	secrets_changed.emit(secrets.size())
	items_changed.emit()
	get_tree().change_scene_to_file.call_deferred(levels[level_index])
	return true


func clear_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("save.cfg"):
		dir.remove("save.cfg")
