extends Node
# AUTOLOAD name: GameState  (must be listed BEFORE Music)

signal dial_changed(value: int)
signal stamina_changed(stamina: float, max_stamina: float, lock: float)
signal shake(amount: float)
signal hp_changed(hp: int, max_hp: int)
signal keys_changed(n: int)
signal boss_changed(hp: int, max_hp: int, boss_name: String)
signal notes_changed(n: int)
signal note_collected(note_id: String, text: String)
signal items_changed
signal collectibles_changed(n: int)
signal accessories_changed
signal secrets_changed(n: int)
signal cinematic_changed(active: bool)
signal grab_mode_changed(corners: bool)
signal torch_changed(lit: bool)
signal hardcore_failed
signal xp_changed(level: int, xp: int, xp_next: int)
signal coins_changed(coins: int)
signal vendor_requested(vendor)
signal room_cleared

const GAME_SPEED := 0.85   # 1.0 = original speed. Scales EVERYTHING: player, enemies, bolts, timers
const TILE := 32
const GRID := Rect2i(0, 0, 40, 22)   # tiles searched by enemy pathfinding
const BASE_HP := 3
# Max HP is deliberately fixed: 3 base cells + 4 from the eight hidden relics = 7.
# Nothing else in the game may raise the cap.
const RELIC_HP_CAP := 4
const RELICS_PER_HP := 2
const RELIC_STAMINA_EACH := 3.0
# No single enemy hit may take more than one of the player's HP cells; the 7 HP
# health bar cannot carry 2- or 3-damage spikes.
const MAX_PLAYER_HIT := 1
const MIN_DIAL := 1
const MAX_DIAL := 11
const KEY_NAMES := {
	"gold": "Gold", "red": "Red", "blue": "Blue", "green": "Green",
	"bone": "Bone", "silver": "Silver", "ember": "Ember",
}
const KEY_COLORS := {
	"gold": Color(1.0, 0.85, 0.3),
	"red": Color(1.0, 0.3, 0.25),
	"blue": Color(0.35, 0.65, 1.0),
	"green": Color(0.35, 1.0, 0.5),
	"bone": Color(0.88, 0.86, 0.78),
	"silver": Color(0.78, 0.85, 1.0),
	"ember": Color(1.0, 0.52, 0.24),
}
# Keys sold by the smuggler. Unlike the coloured room keys, these survive between rooms
# and open hidden locked doors (see hidden_door.gd).
const SPECIAL_KEYS := ["bone", "silver", "ember"]
# The eight hidden relics. Each one grants stamina and a small power; the collectible
# count also feeds the +1 HP blessing every two relics (max +4, so 7 HP total).
const RELIC_DEFS := {
	"R01": {"label": "Emberglass Eye", "power": "+15% boulder damage",
		"color": Color(1.0, 0.58, 0.28)},
	"R02": {"label": "Warden's Nail", "power": "+2 power-kick damage",
		"color": Color(0.86, 0.78, 0.55)},
	"R03": {"label": "Pale Root", "power": "+25% stamina regeneration",
		"color": Color(0.62, 0.92, 0.7)},
	"R04": {"label": "Sable Pearl", "power": "+10 max stamina",
		"color": Color(0.6, 0.7, 1.0)},
	"R05": {"label": "Ash Crown", "power": "Dial 11 exhaustion lasts 1.5s less",
		"color": Color(0.92, 0.42, 0.24)},
	"R06": {"label": "Moon Dial", "power": "Remote recharges 2s faster",
		"color": Color(0.78, 0.9, 1.0)},
	"R07": {"label": "Grave Ward", "power": "Negates the first hit each room",
		"color": Color(0.72, 0.7, 0.92)},
	"R08": {"label": "Titan's Heart", "power": "+15 max stamina",
		"color": Color(0.95, 0.72, 0.38)},
}
# Necklaces and rings found in the late-run secret rooms (and one sold by the smuggler).
# Equip one necklace and two rings; their powers stack with relics.
const ACCESSORY_DEFS := {
	"neck_deep": {"name": "Necklace of the Deep", "slot": "necklace",
		"desc": "+12 max stamina.", "color": Color(0.45, 0.78, 1.0)},
	"neck_ember": {"name": "Necklace of Embers", "slot": "necklace",
		"desc": "+20% boulder damage.", "color": Color(1.0, 0.5, 0.25)},
	"neck_vigil": {"name": "Necklace of the Vigil", "slot": "necklace",
		"desc": "+35% stamina regeneration.", "color": Color(0.6, 0.95, 0.7)},
	"ring_ram": {"name": "Ring of the Ram", "slot": "ring",
		"desc": "+2 power-kick damage.", "color": Color(0.95, 0.8, 0.4)},
	"ring_echo": {"name": "Ring of Echoes", "slot": "ring",
		"desc": "Remote recharges 4s faster.", "color": Color(0.72, 0.82, 1.0)},
	"ring_ward": {"name": "Ring of the Second Wind", "slot": "ring",
		"desc": "One fatal hit per room leaves you at 1 HP.", "color": Color(0.9, 0.7, 0.95)},
	"ring_miser": {"name": "Ring of the Miser", "slot": "ring",
		"desc": "+50% coins from enemy drops.", "color": Color(1.0, 0.86, 0.3)},
}
const ACCESSORY_IDS := ["neck_deep", "neck_ember", "neck_vigil",
	"ring_ram", "ring_echo", "ring_ward", "ring_miser"]
# Enemy loot. Every definition is both a world pickup and a backpack item the smuggler
# will buy. Sell value is what the vendor pays; it is deliberately lower than buy prices.
const LOOT_ITEMS := {
	"scrap": {"name": "Scrap Metal", "value": 4, "color": Color(0.66, 0.68, 0.74),
		"desc": "Bent bars and rusted fittings. The smuggler buys these."},
	"bone_charm": {"name": "Soul Charm", "value": 10, "color": Color(0.88, 0.83, 0.68),
		"desc": "A prisoner's soul charm. Worth a few coins."},
	"relic_shard": {"name": "Relic Shard", "value": 18, "color": Color(0.55, 0.85, 1.0),
		"desc": "A splinter of something holy. The smuggler pays well."},
	"bandage": {"name": "Bandage", "value": 6, "color": Color(0.9, 0.85, 0.74),
		"desc": "Heals 1 HP."},
	"flask": {"name": "Stamina Flask", "value": 8, "color": Color(0.45, 0.95, 0.45),
		"desc": "Restores 50 stamina."},
	"deep_flask": {"name": "Deepdraught", "value": 12, "color": Color(0.45, 0.68, 1.0),
		"desc": "Restores 100 stamina. The smuggler's stronger brew."},
	"ward_rune": {"name": "Ward Rune", "value": 16, "color": Color(0.78, 0.86, 1.0),
		"desc": "Absorbs the next hit you take this room. Stacks up to 3 wards."},
	"ember_tonic": {"name": "Ember Tonic", "value": 14, "color": Color(1.0, 0.62, 0.3),
		"desc": "Heals 2 HP. Warm enough to wake the dead."},
}
# XP levels: kills give XP. Levels are run score and a small heal / stamina refill;
# they no longer raise max stamina or max HP. Permanent growth comes from room
# progression (STAMINA_BY_LEVEL) and the hidden relics.
const XP_BASE := 10
const XP_GROWTH := 8
const BloodScript := preload("res://scripts/blood.gd")
const RockJrScript := preload("res://scripts/rock_jr.gd")
const REMOTE_COOLDOWN := 10.0
# A lit torch makes enemies and tracking turrets notice you from much farther away.
const TORCH_SIGHT_MULT := 1.8
const STAMINA_START := 20.0
const STAMINA_CAP := 160.0
# Base max stamina grows by room. Relics then add on top, so a thorough explorer can
# afford the high dials while a speed-runner has to rely on the cheap ones.
const STAMINA_BY_LEVEL := [
	20.0, 22.0, 25.0, 28.0, 32.0, 36.0, 42.0, 48.0, 54.0, 60.0, 66.0, 72.0,
]
const STAMINA_COST := [0.0, 3.0, 30.0, 40.0, 30.0, 40.0, 30.0, 40.0, 70.0, 100.0, 100.0]
const KICK_STAMINA_COST := 18.0
const STAMINA_REGEN := 16.0
const STAMINA_REGEN_DELAY := 0.9
const STAMINA_LOCK_TIME := 5.0
const MENU_SCENE := "res://scenes/main_menu.tscn"
const END_SCENE := "res://scenes/end_screen.tscn"
const SAVE_PATH := "user://save.cfg"
const SAVE_VERSION := 2
# The C wheel is the hotbar: six sectors, managed in the inventory.
const WHEEL_SIZE := 6
const WHEEL_ITEMS := ["remote", "rock_jr", "bandage", "torch", "flask",
	"deep_flask", "ward_rune", "ember_tonic"]
const WHEEL_DEFAULT := ["remote", "rock_jr", "bandage", "torch", "flask", ""]
# The backpack is a fixed grid of free-form slots. Each slot holds one bag key
# ("use:remote", "loot:scrap", ...) or "" for empty, so items can be dropped into any
# slot instead of being packed into the next free position.
const BACKPACK_SIZE := 27

# Boulder damage per dial. Odd numbers are the clean technique, even numbers are the
# same technique with bonus damage. Dial 11 is the forbidden strike: 50 damage.
const DIAL_DAMAGE := [1, 3, 5, 8, 12, 16, 20, 25, 30, 40, 50]
const DIAL_BONUS_DAMAGE := [0, 2, 0, 3, 0, 4, 0, 5, 0, 10, 0]

# What each dial setting does to a push. The HUD and the power wheel both read these,
# so the player can see what they are paying stamina for.
const DIAL_ABILITY := ["PUSH", "PUSH+", "SLIDE", "SLIDE+", "RICOCHET", "RICOCHET+",
	"IMPACT", "IMPACT+", "BONE BREAKER", "BONE BREAKER+", "FORBIDDEN"]
const DIAL_ABILITY_NOTE := [
	"one tile per push",
	"one tile per push, bonus damage",
	"slides until it hits something",
	"slides, bonus damage",
	"bounces off walls, up to twice",
	"bounces off walls, bonus damage",
	"hurls the boulder in an arc; impact shockwave",
	"hurls the boulder; stronger impact shockwave",
	"slides; breaks bones: 20% slow for 3s",
	"slides; breaks bones, bonus damage",
	"all stamina + 5s exhausted; 50 damage; time-stop slide",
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
var next_dial := -1          # chosen dial carried into the next room/restart
var pending_notice := ""     # HUD reads this once it is ready (dial lowered, etc.)
var load_notice := ""        # one-shot message carried from load_run into setup_room
var stamina := STAMINA_START
var stamina_max := STAMINA_START
var stamina_lock := 0.0
var stamina_idle := STAMINA_REGEN_DELAY
var max_dial := 11
var level_index := 0
var total_time := 0.0
var hp := 3
var hp_bonus := 0          # legacy only: kept so old saves load; max HP is relic-driven now
var keys := 0
var key_counts := {}       # key_id -> how many coloured (per-room) keys we hold
var special_keys := {}     # key_id -> persistent smuggler keys (bone, silver, ember)
var notes: Array[Dictionary] = []   # collected lore notes: {id, text}
var note_ids := {}
var collectibles: Array[Dictionary] = []   # {id, label}
var collectible_ids := {}
var accessory_counts := {} # accessory_id -> owned copies
var equipped := {"necklace": "", "ring1": "", "ring2": ""}
var secrets: Array[Dictionary] = []        # {id, name}
var secret_ids := {}
var item_counts := {"bandage": 1, "flask": 0}
var coins := 0
var xp_level := 1
var xp := 0
var vendor_purchases := {}  # one-time shop items, e.g. the permanent max-HP heart
var smuggler_known := false # after meeting him, loot can be sold from the backpack anywhere
var current_vendor_name := "The Smuggler"
var has_remote := true
var has_torch := true      # permanent equipment: the hand torch, lit with 4
var torch_lit := true
var rock_jr_ready := true
var remote_cd := 0.0
var remote_aim_active := false   # T toggles this; right-click aims while held
var opened_chests := {}    # run-wide: chests whose reward must not repeat
var ward_charges := 0      # Grave Ward / Second Wind charges, reset on room entry
var second_wind_ready := false
var step_time := 0.1       # duration of the player's current step; the boulder syncs to it
var tile_owner := {}       # Vector2i -> enemy / boulder standing in OR moving into that tile
var room_tiles := Vector2i(20, 11)   # set by camera_rig; one screen-sized room in tiles
var water_tiles := {}       # Vector2i -> true; registered by water.gd each room
var water_bridges := {}     # Vector2i -> true; a floating Rock Jr. makes one tile crossable
var power_wheel_open := false
var item_wheel_open := false
var wheel_slots: Array = WHEEL_DEFAULT.duplicate()
var wheel_locks := {}          # item_id -> true; locked items wait for click / Enter
var wheel_selected := 0        # last sector pointed at, reopened where you left it
var wheel_armed_index := -1    # locked sector waiting for a click / Enter
var backpack_slots: Array = [] # BACKPACK_SIZE bag keys; "" = free slot
var cinematic := false               # true while dial 11's time-stop plays
var grab_corners := true             # Ctrl toggles Q between 8-way and side-only grabbing
var room_cleared_reported := false   # one "room clear" toast per room


func _ready() -> void:
	Engine.time_scale = GAME_SPEED
	# Input actions are created here, no Input Map setup needed.
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("restart", [KEY_X])
	_add_action("rotate", [KEY_R])
	_add_action("grab", [KEY_Q])
	_add_action("toggle_grab", [KEY_CTRL])
	_add_action("kick", [KEY_E, KEY_SHIFT])
	_add_action("pause", [KEY_ESCAPE])
	_add_action("inventory", [KEY_TAB, KEY_I])
	_add_action("journal", [KEY_L])
	_add_action("item_wheel", [KEY_C])
	_add_action("power_wheel", [KEY_F])
	_add_action("remote_aim_toggle", [KEY_T])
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
		stamina_changed.emit(stamina, stamina_max, stamina_lock)
		return
	stamina_idle += delta
	if stamina_idle >= STAMINA_REGEN_DELAY:
		var before := stamina
		var regen_mult := Settings.stamina_regen_mult() * stamina_regen_mult()
		stamina = minf(stamina_max, stamina + STAMINA_REGEN * regen_mult * delta)
		if not is_equal_approx(before, stamina):
			stamina_changed.emit(stamina, stamina_max, 0.0)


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


# ---------- water ----------

func register_water(tile: Vector2i) -> void:
	water_tiles[tile] = true


func unregister_water(tile: Vector2i) -> void:
	water_tiles.erase(tile)


func is_water(tile: Vector2i) -> bool:
	return water_tiles.has(tile)


func set_water_bridge(tile: Vector2i, enabled: bool) -> void:
	if enabled:
		water_bridges[tile] = true
	else:
		water_bridges.erase(tile)


func is_water_bridge(tile: Vector2i) -> bool:
	return water_bridges.has(tile)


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
	max_dial = clampi(room_max_dial, MIN_DIAL, MAX_DIAL)
	var requested := start_dial
	if next_dial >= MIN_DIAL:
		requested = next_dial                  # carry the player's chosen strength forward
	next_dial = -1
	dial = clampi(requested, MIN_DIAL, max_dial)
	pending_notice = ""
	if requested > max_dial:
		pending_notice = "Power dial %d is not available in this room - lowered to %d." % [
			requested, dial]
	if not load_notice.is_empty():
		pending_notice = load_notice if pending_notice.is_empty() \
			else load_notice + "\n" + pending_notice
		load_notice = ""
	var previous_max := stamina_max
	stamina_max = max_stamina_for_level(level_index)
	if stamina_max > previous_max + 0.5:
		var stamina_msg := "Stamina capacity increased to %d." % int(stamina_max)
		pending_notice = stamina_msg if pending_notice.is_empty() \
			else pending_notice + "\n" + stamina_msg
	stamina = stamina_max
	stamina_lock = 0.0
	stamina_idle = STAMINA_REGEN_DELAY
	cinematic = false
	remote_aim_active = false
	item_wheel_open = false
	wheel_armed_index = -1
	room_cleared_reported = false
	hp = hp_max()
	keys = 0
	key_counts.clear()                 # coloured room keys are per-room...
	# ...but smuggler keys are permanent, so they stay in special_keys.
	ward_charges = relic_ward_charges()
	second_wind_ready = has_accessory_equipped("ring_ward")
	_refresh_key_total()
	if not rock_jr_ready:
		rock_jr_ready = true     # recovered between rooms; no soft-lock
	hp_changed.emit(hp, hp_max())
	keys_changed.emit(keys)
	torch_changed.emit(torch_lit)
	boss_changed.emit(0, 0, "")
	dial_changed.emit(dial)
	stamina_changed.emit(stamina, stamina_max, stamina_lock)
	save_run()     # every room start is a save point


func max_stamina_for_level(index: int) -> float:
	var base := STAMINA_CAP
	if not STAMINA_BY_LEVEL.is_empty():
		base = STAMINA_BY_LEVEL[clampi(index, 0, STAMINA_BY_LEVEL.size() - 1)]
	return minf(STAMINA_CAP, base + relic_stamina_bonus() + accessory_stamina_bonus())


func relic_stamina_bonus() -> float:
	return float(collectibles.size()) * RELIC_STAMINA_EACH + relic_flat_stamina()


func relic_flat_stamina() -> float:
	var total := 0.0
	if has_relic("R04"):
		total += 10.0
	if has_relic("R08"):
		total += 15.0
	return total


func accessory_stamina_bonus() -> float:
	var total := 0.0
	for id in equipped.values():
		if str(id) == "neck_deep":
			total += 12.0
	return total


# Recompute the cap after a relic/accessory changes. Keep the current stamina ratio so
# equipping a +stamina item feels like a reward, not a refill.
func recalc_stamina_max(fill: bool = false) -> void:
	var old_max := maxf(stamina_max, 1.0)
	var ratio := clampf(stamina / old_max, 0.0, 1.0)
	stamina_max = max_stamina_for_level(level_index)
	stamina = stamina_max if fill else clampf(stamina_max * ratio, 0.0, stamina_max)
	stamina_changed.emit(stamina, stamina_max, stamina_lock)


func max_stamina() -> float:
	return stamina_max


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


func dial_bonus(value: int = -1) -> int:
	var d := dial if value < 0 else clampi(value, MIN_DIAL, MAX_DIAL)
	return DIAL_BONUS_DAMAGE[d - 1]


func begin_cinematic() -> void:
	if cinematic:
		return
	cinematic = true
	cinematic_changed.emit(true)


func end_cinematic() -> void:
	if not cinematic:
		return
	cinematic = false
	cinematic_changed.emit(false)


func toggle_grab_mode() -> void:
	grab_corners = not grab_corners
	grab_mode_changed.emit(grab_corners)
	popup("Q GRAB: CORNERS + SIDES" if grab_corners else "Q GRAB: SIDES ONLY",
		_player_pos() + Vector2(0, -10))


func take_notice() -> String:
	var text := pending_notice
	pending_notice = ""
	return text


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
		stamina_lock = maxf(STAMINA_LOCK_TIME - forbidden_lock_reduction(), 1.0)
		stamina_idle = 0.0
		stamina_changed.emit(stamina, stamina_max, stamina_lock)
		return true
	var cost := dial_stamina_cost()
	if cost > 0.0:
		stamina = maxf(0.0, stamina - cost)
		stamina_idle = 0.0
		stamina_changed.emit(stamina, stamina_max, 0.0)
	return true


func can_afford_kick() -> bool:
	return stamina_lock <= 0.0 and stamina + 0.001 >= KICK_STAMINA_COST


func spend_kick_stamina() -> bool:
	if not can_afford_kick():
		return false
	stamina = maxf(0.0, stamina - KICK_STAMINA_COST)
	stamina_idle = 0.0
	stamina_changed.emit(stamina, stamina_max, 0.0)
	return true


func add_stamina(n: float) -> void:
	stamina = minf(stamina_max, stamina + n)
	stamina_changed.emit(stamina, stamina_max, stamina_lock)


# ---------- xp / levels ----------

func xp_next() -> int:
	return XP_BASE + maxi(xp_level - 1, 0) * XP_GROWTH


func xp_ratio() -> float:
	return clampf(float(xp) / float(maxi(xp_next(), 1)), 0.0, 1.0)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var gained := 0
	while xp >= xp_next():
		var need := xp_next()
		xp -= need
		xp_level += 1
		gained += 1
		_apply_level_reward()
	xp_changed.emit(xp_level, xp, xp_next())
	if gained > 0:
		popup("LEVEL %d! +1 HP, stamina refilled" % xp_level,
			_player_pos() + Vector2(0, -26))


func _apply_level_reward() -> void:
	# Levelling is a run score and a small recovery. It deliberately gives no permanent
	# max stamina or max HP: those come only from room progression and hidden relics.
	heal(1)
	add_stamina(20.0)
	stamina_max = max_stamina_for_level(level_index)


# ---------- coins / vendor trading ----------

func add_coins(n: int) -> void:
	if n == 0:
		return
	coins = maxi(coins + n, 0)
	coins_changed.emit(coins)


func spend_coins(n: int) -> bool:
	if n <= 0 or coins < n:
		return false
	coins -= n
	coins_changed.emit(coins)
	return true


func loot_item_name(item_id: String) -> String:
	var def: Dictionary = LOOT_ITEMS.get(item_id, {})
	return str(def.get("name", item_id.capitalize()))


func loot_item_value(item_id: String) -> int:
	var def: Dictionary = LOOT_ITEMS.get(item_id, {})
	return int(def.get("value", 0))


func loot_item_description(item_id: String) -> String:
	var def: Dictionary = LOOT_ITEMS.get(item_id, {})
	return str(def.get("desc", ""))


func sell_item(item_id: String, n: int = 1) -> bool:
	var have := item_count(item_id)
	var amount := clampi(n, 1, have)
	if have <= 0 or amount <= 0:
		return false
	var value := loot_item_value(item_id)
	if value <= 0:
		return false
	item_counts[item_id] = have - amount
	if int(item_counts[item_id]) <= 0:
		item_counts.erase(item_id)
	add_coins(value * amount)
	items_changed.emit()
	save_run()
	return true


func vendor_has_bought(purchase_id: String) -> bool:
	return vendor_purchases.has(purchase_id)


func mark_vendor_purchase(purchase_id: String) -> void:
	vendor_purchases[purchase_id] = true
	save_run()


func request_vendor(vendor) -> void:
	if not smuggler_known:
		smuggler_known = true
		save_run()
	current_vendor_name = str(vendor.get("vendor_name")) if vendor != null \
		else "The Smuggler"
	vendor_requested.emit(vendor)


# ---------- room clear gating ----------

func enemies_remaining() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and bool(e.get("alive")):
			n += 1
	return n


func notify_enemy_killed() -> void:
	if room_cleared_reported:
		return
	if enemies_remaining() == 0:
		room_cleared_reported = true
		room_cleared.emit()
		popup("ROOM CLEAR - the exit is open", _player_pos() + Vector2(0, -28))


# ---------- player health, keys, chests ----------

func hp_max() -> int:
	# Fixed by design: 3 base cells + 4 relic cells = 7 maximum.
	return maxi(1, BASE_HP + relic_hp_bonus())


func relic_hp_bonus() -> int:
	return mini(collectibles.size() / RELICS_PER_HP, RELIC_HP_CAP)


# How many more relics until the next permanent +1 max HP.
func relics_until_blessing() -> int:
	if relic_hp_bonus() >= RELIC_HP_CAP:
		return 0
	return RELICS_PER_HP - (collectibles.size() % RELICS_PER_HP)


func has_relic(relic_id: String) -> bool:
	return collectible_ids.has(relic_id)


func relic_def(relic_id: String) -> Dictionary:
	return RELIC_DEFS.get(relic_id, {})


func relic_label(relic_id: String, fallback: String = "Relic") -> String:
	var def: Dictionary = relic_def(relic_id)
	return str(def.get("label", fallback))


func relic_power(relic_id: String) -> String:
	var def: Dictionary = relic_def(relic_id)
	return str(def.get("power", "A shard of the old stone."))


# ---------- relic / accessory buffs ----------

func relic_damage_mult() -> float:
	if has_relic("R01"):
		return 1.15
	return 1.0


func accessory_damage_mult() -> float:
	var mult := 1.0
	if has_accessory_equipped("neck_ember"):
		mult *= 1.20
	return mult


func damage_mult() -> float:
	return relic_damage_mult() * accessory_damage_mult()


func relic_kick_bonus() -> int:
	return 2 if has_relic("R02") else 0


func accessory_kick_bonus() -> int:
	return 2 if has_accessory_equipped("ring_ram") else 0


func kick_damage_bonus() -> int:
	return relic_kick_bonus() + accessory_kick_bonus()


func stamina_regen_mult() -> float:
	var mult := 1.0
	if has_relic("R03"):
		mult *= 1.25
	if has_accessory_equipped("neck_vigil"):
		mult *= 1.35
	return mult


func forbidden_lock_reduction() -> float:
	return 1.5 if has_relic("R05") else 0.0


func remote_cooldown_max() -> float:
	var reduction := 0.0
	if has_relic("R06"):
		reduction += 2.0
	if has_accessory_equipped("ring_echo"):
		reduction += 4.0
	return maxf(REMOTE_COOLDOWN - reduction, 3.0)


func relic_ward_charges() -> int:
	return 1 if has_relic("R07") else 0


func consume_ward() -> bool:
	# Grave Ward (relic) absorbs the first hit of the room.
	if ward_charges > 0:
		ward_charges -= 1
		popup("The ward eats the blow", _player_pos() + Vector2(0, -22))
		return true
	return false


func consume_second_wind() -> bool:
	# Ring of the Second Wind: one fatal hit per room leaves the player at 1 HP.
	if not second_wind_ready:
		return false
	second_wind_ready = false
	hp = 1
	hp_changed.emit(hp, hp_max())
	popup("Second Wind: 1 HP left!", _player_pos() + Vector2(0, -22))
	return true


func coin_mult() -> float:
	return 1.5 if has_accessory_equipped("ring_miser") else 1.0


func has_accessory(accessory_id: String) -> bool:
	return int(accessory_counts.get(accessory_id, 0)) > 0


func has_accessory_equipped(accessory_id: String) -> bool:
	return equipped.values().has(accessory_id)


func accessory_def(accessory_id: String) -> Dictionary:
	return ACCESSORY_DEFS.get(accessory_id, {})


func accessory_name(accessory_id: String) -> String:
	var def: Dictionary = accessory_def(accessory_id)
	return str(def.get("name", accessory_id))


func accessory_slot(accessory_id: String) -> String:
	var def: Dictionary = accessory_def(accessory_id)
	return str(def.get("slot", "ring"))


func add_accessory(accessory_id: String) -> bool:
	if not ACCESSORY_DEFS.has(accessory_id):
		return false
	accessory_counts[accessory_id] = int(accessory_counts.get(accessory_id, 0)) + 1
	# auto-equip into a free matching slot; the player can rearrange in the inventory
	var slot := accessory_slot(accessory_id)
	if slot == "necklace" and str(equipped.get("necklace", "")).is_empty():
		equip_accessory(accessory_id)
	elif slot == "ring":
		if str(equipped.get("ring1", "")).is_empty():
			equip_accessory(accessory_id)
		elif str(equipped.get("ring2", "")).is_empty():
			equip_accessory(accessory_id)
	accessories_changed.emit()
	save_run()
	return true


func equip_accessory(accessory_id: String) -> bool:
	if not has_accessory(accessory_id):
		return false
	var slot := accessory_slot(accessory_id)
	if slot == "necklace":
		# one necklace: swap out the current one
		for key in equipped.keys():
			if str(equipped[key]) == accessory_id:
				equipped[key] = ""
		equipped["necklace"] = accessory_id
	else:
		# two ring slots: fill the first free one, otherwise swap ring1
		for key in ["ring1", "ring2"]:
			if str(equipped[key]) == accessory_id:
				equipped[key] = ""
		if str(equipped["ring1"]).is_empty():
			equipped["ring1"] = accessory_id
		elif str(equipped["ring2"]).is_empty():
			equipped["ring2"] = accessory_id
		else:
			equipped["ring1"] = accessory_id
	ward_charges = maxi(ward_charges, relic_ward_charges())
	second_wind_ready = has_accessory_equipped("ring_ward")
	recalc_stamina_max()
	accessories_changed.emit()
	save_run()
	return true


# Wear an accessory in a specific slot ("necklace" / "ring1" / "ring2"). The inventory's
# character panel uses this so the player picks the slot instead of relying on auto-place.
func equip_accessory_to(accessory_id: String, key: String) -> bool:
	if not has_accessory(accessory_id):
		return false
	if not equipped.has(key):
		return false
	if (accessory_slot(accessory_id) == "necklace") != (key == "necklace"):
		return false
	for k in equipped.keys():
		if str(equipped[k]) == accessory_id:
			equipped[k] = ""
	equipped[key] = accessory_id
	ward_charges = maxi(ward_charges, relic_ward_charges())
	second_wind_ready = has_accessory_equipped("ring_ward")
	recalc_stamina_max()
	accessories_changed.emit()
	save_run()
	return true


func unequip_accessory(accessory_id: String) -> bool:
	for key in equipped.keys():
		if str(equipped[key]) == accessory_id:
			equipped[key] = ""
			second_wind_ready = has_accessory_equipped("ring_ward")
			recalc_stamina_max()
			accessories_changed.emit()
			save_run()
			return true
	return false


func equipped_accessory_ids() -> Array:
	var out: Array = []
	for key in ["necklace", "ring1", "ring2"]:
		var id := str(equipped.get(key, ""))
		if not id.is_empty():
			out.append(id)
	return out


func torch_sight_mult() -> float:
	return TORCH_SIGHT_MULT if has_torch and torch_lit else 1.0


func on_difficulty_changed() -> void:
	hp = mini(hp, hp_max())
	hp_changed.emit(hp, hp_max())


func damage_player(n: int) -> void:
	hp = maxi(hp - clampi(n, 0, MAX_PLAYER_HIT), 0)
	hp_changed.emit(hp, hp_max())


func heal(n: int) -> void:
	hp = mini(hp + n, hp_max())
	hp_changed.emit(hp, hp_max())


func add_max_hp(_n: int) -> void:
	# Kept for save/API compatibility. Max HP is fixed at 7 now; this only heals.
	heal(1)


func add_key(key_id: String = "gold") -> void:
	if SPECIAL_KEYS.has(key_id):
		special_keys[key_id] = int(special_keys.get(key_id, 0)) + 1
	else:
		key_counts[key_id] = int(key_counts.get(key_id, 0)) + 1
	_refresh_key_total()
	keys_changed.emit(keys)


func use_key(key_id: String = "gold") -> bool:
	if SPECIAL_KEYS.has(key_id):
		var special_have := int(special_keys.get(key_id, 0))
		if special_have <= 0:
			return false
		special_keys[key_id] = special_have - 1
		if int(special_keys[key_id]) <= 0:
			special_keys.erase(key_id)
		_refresh_key_total()
		keys_changed.emit(keys)
		return true
	var have := int(key_counts.get(key_id, 0))
	if have <= 0:
		return false
	key_counts[key_id] = have - 1
	if int(key_counts[key_id]) <= 0:
		key_counts.erase(key_id)
	_refresh_key_total()
	keys_changed.emit(keys)
	return true


func key_count(key_id: String) -> int:
	if SPECIAL_KEYS.has(key_id):
		return int(special_keys.get(key_id, 0))
	return int(key_counts.get(key_id, 0))


func total_key_count() -> int:
	var total := 0
	for v in key_counts.values():
		total += int(v)
	for v in special_keys.values():
		total += int(v)
	return total


func all_key_counts() -> Dictionary:
	var out := key_counts.duplicate()
	for id in special_keys.keys():
		out[id] = int(special_keys[id])
	return out


func _refresh_key_total() -> void:
	keys = total_key_count()


# ---------- backpack ----------
# The bag is positional, Minecraft style: one key per slot, any slot can stay empty. New
# items fill the first free slot; existing items keep their slot until the player drags
# them somewhere else.

func bag_keys() -> Array:
	var out: Array = []
	if has_remote:
		out.append("use:remote")
	out.append("use:rock_jr")
	if has_torch:
		out.append("use:torch")
	for wheel_id in WHEEL_ITEMS:
		var usable_id := str(wheel_id)
		if usable_id == "remote" or usable_id == "rock_jr" or usable_id == "torch":
			continue
		if item_count(usable_id) > 0:
			out.append("use:" + usable_id)
	var loot_ids: Array = []
	for id in item_counts.keys():
		var item_id := str(id)
		if is_wheel_item(item_id):
			continue
		if item_count(item_id) > 0:
			loot_ids.append(item_id)
	loot_ids.sort()
	for item_id in loot_ids:
		out.append("loot:" + str(item_id))
	for accessory_id in ACCESSORY_IDS:
		if has_accessory(str(accessory_id)):
			out.append("accessory:" + str(accessory_id))
	var counts := all_key_counts()
	var key_ids: Array = counts.keys()
	key_ids.sort()
	for key_id in key_ids:
		if int(counts[key_id]) > 0:
			out.append("key:" + str(key_id))
	return out


# Reconcile the fixed slots with what the player owns: drop keys for sold/used items,
# duplicate keys and anything unknown, then place newly acquired items in the first free
# slots. Called before the inventory renders, so every owned item is always visible.
func sync_backpack() -> void:
	var owned := bag_keys()
	var slots: Array = []
	slots.resize(BACKPACK_SIZE)
	slots.fill("")
	var seen := {}
	for i in mini(backpack_slots.size(), BACKPACK_SIZE):
		var key := str(backpack_slots[i])
		if key.is_empty() or seen.has(key) or not owned.has(key):
			continue
		slots[i] = key
		seen[key] = true
	for key in owned:
		if seen.has(key):
			continue
		var placed := false
		for i in BACKPACK_SIZE:
			if str(slots[i]).is_empty():
				slots[i] = key
				seen[key] = true
				placed = true
				break
		if not placed:
			break
	backpack_slots = slots


# Swap two backpack slots. Dropping onto an occupied slot trades their contents, exactly
# like Minecraft; dropping onto an empty slot moves the item into it.
func move_backpack_slot(from_index: int, to_index: int) -> bool:
	if from_index == to_index or from_index < 0 or to_index < 0 \
			or from_index >= BACKPACK_SIZE or to_index >= BACKPACK_SIZE:
		return false
	sync_backpack()
	if from_index >= backpack_slots.size() or to_index >= backpack_slots.size():
		return false
	if str(backpack_slots[from_index]).is_empty():
		return false
	var tmp = backpack_slots[from_index]
	backpack_slots[from_index] = backpack_slots[to_index]
	backpack_slots[to_index] = tmp
	return true


# Move one known item to a specific slot (used when dragging out of the wheel or a
# character equipment slot). The target slot's old contents take the item's place.
func move_backpack_key_to(bag_key: String, to_index: int) -> bool:
	sync_backpack()
	if to_index < 0 or to_index >= BACKPACK_SIZE:
		return false
	var from_index := backpack_slots.find(bag_key)
	if from_index < 0:
		return false
	if from_index == to_index:
		return true
	return move_backpack_slot(from_index, to_index)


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
	note_collected.emit(note_id, text)
	save_run()
	return true


# A readable title derived from the note text/file id. The notes are prose, so use the
# first few words; the id keeps each entry distinct in the journal.
func note_title(note: Dictionary, index: int = 0) -> String:
	var text := str(note.get("text", "")).strip_edges()
	if text.is_empty():
		return "Torn note %d" % (index + 1)
	var words := text.split(" ", false)
	var title := ""
	for i in mini(words.size(), 6):
		if not title.is_empty():
			title += " "
		title += words[i]
	if words.size() > 6:
		title += "…"
	return title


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
	var old_max := hp_max()
	var real_label := relic_label(item_id, label)
	collectibles.append({"id": item_id, "label": real_label})
	collectibles_changed.emit(collectibles.size())
	# Relics always add stamina; every second one also adds a permanent HP cell (max 4).
	var old_sta := stamina_max
	recalc_stamina_max()
	var gained := hp_max() - old_max
	if gained > 0:
		hp = mini(hp + gained, hp_max())
		hp_changed.emit(hp, hp_max())
		popup("Relic blessing: +%d max HP" % gained, _player_pos() + Vector2(0, -24))
	if stamina_max > old_sta + 0.5:
		popup("+%d max stamina" % int(stamina_max - old_sta), _player_pos() + Vector2(0, -40))
	ward_charges = maxi(ward_charges, relic_ward_charges())
	save_run()
	return true


func clear_collectibles() -> void:
	collectibles.clear()
	collectible_ids.clear()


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
	save_run()
	return true


func clear_journal() -> void:
	notes.clear()
	note_ids.clear()
	collectibles.clear()
	collectible_ids.clear()
	accessory_counts.clear()
	equipped = {"necklace": "", "ring1": "", "ring2": ""}
	secrets.clear()
	secret_ids.clear()
	ward_charges = 0
	second_wind_ready = false


# ---------- usable items ----------

func any_wheel_open() -> bool:
	return power_wheel_open or item_wheel_open


func is_wheel_item(item_id: String) -> bool:
	return WHEEL_ITEMS.has(item_id)


func wheel_slot_item(index: int) -> String:
	if index < 0 or index >= WHEEL_SIZE:
		return ""
	if index >= wheel_slots.size():
		return ""
	return str(wheel_slots[index])


func wheel_item_label(item_id: String) -> String:
	match item_id:
		"remote":
			return "Remote"
		"rock_jr":
			return "Rock Jr."
		"bandage":
			return "Bandage"
		"torch":
			return "Torch"
		"flask":
			return "Stamina Flask"
		"deep_flask":
			return "Deepdraught"
		"ward_rune":
			return "Ward Rune"
		"ember_tonic":
			return "Ember Tonic"
		_:
			return item_id.capitalize()


func wheel_item_locked(item_id: String) -> bool:
	return bool(wheel_locks.get(item_id, false))


func toggle_wheel_lock(item_id: String) -> bool:
	if not is_wheel_item(item_id):
		return false
	wheel_locks[item_id] = not bool(wheel_locks.get(item_id, false))
	items_changed.emit()
	return true


func assign_wheel_item(item_id: String, index: int) -> bool:
	if not is_wheel_item(item_id) or index < 0 or index >= WHEEL_SIZE:
		return false
	while wheel_slots.size() < WHEEL_SIZE:
		wheel_slots.append("")
	# A usable item lives in one sector only: assigning it again moves it. Whatever sat in
	# the target sector is swapped back into the item's old sector (or the first free one),
	# so dragging one item onto another never silently drops it from the wheel.
	var previous_slot := -1
	for i in WHEEL_SIZE:
		if str(wheel_slots[i]) == item_id:
			previous_slot = i
			wheel_slots[i] = ""
	var displaced := str(wheel_slots[index])
	if not displaced.is_empty() and displaced != item_id:
		if previous_slot >= 0 and previous_slot != index:
			wheel_slots[previous_slot] = displaced
		else:
			for i in WHEEL_SIZE:
				if str(wheel_slots[i]).is_empty():
					wheel_slots[i] = displaced
					break
	wheel_slots[index] = item_id
	wheel_selected = index
	if wheel_armed_index >= 0 and wheel_slot_item(wheel_armed_index).is_empty():
		wheel_armed_index = -1
	items_changed.emit()
	return true


func clear_wheel_slot(index: int) -> void:
	if index < 0 or index >= wheel_slots.size():
		return
	wheel_slots[index] = ""
	if wheel_armed_index == index:
		wheel_armed_index = -1
	items_changed.emit()


# Drag a wheel item from one sector to another: the two sectors trade places.
func swap_wheel_slots(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= WHEEL_SIZE or b >= WHEEL_SIZE or a == b:
		return false
	while wheel_slots.size() < WHEEL_SIZE:
		wheel_slots.append("")
	var tmp = wheel_slots[a]
	wheel_slots[a] = wheel_slots[b]
	wheel_slots[b] = tmp
	if wheel_armed_index == a:
		wheel_armed_index = b
	elif wheel_armed_index == b:
		wheel_armed_index = a
	items_changed.emit()
	return true


# Release C: an unlocked sector fires immediately, a locked one only arms itself.
func commit_wheel_selection(index: int) -> void:
	wheel_selected = clampi(index, 0, WHEEL_SIZE - 1)
	wheel_armed_index = -1
	var item_id := wheel_slot_item(wheel_selected)
	if item_id.is_empty():
		return
	if wheel_item_locked(item_id):
		wheel_armed_index = wheel_selected
		popup("%s IS LOCKED - click or Enter to use" % wheel_item_label(item_id).to_upper(),
			_player_pos() + Vector2(0, -26))
		return
	use_wheel_item(wheel_selected)


func use_wheel_item(index: int) -> bool:
	var item_id := wheel_slot_item(index)
	if item_id.is_empty():
		return false
	wheel_selected = index
	wheel_armed_index = -1
	match item_id:
		"remote":
			if not has_remote:
				return false
			if not remote_ready():
				popup("Remote recharging: %.1fs" % remote_cd, _player_pos() + Vector2(0, -26))
				return false
			remote_aim_active = true
			popup("REMOTE: choose a direction", _player_pos() + Vector2(0, -26))
			return true
		"rock_jr":
			return throw_rock(Vector2.ZERO)
		"bandage":
			return use_bandage()
		"flask":
			if int(item_counts.get("flask", 0)) <= 0:
				popup("No stamina flasks", _player_pos() + Vector2(0, -26))
				return false
			return use_flask()
		"deep_flask", "ward_rune", "ember_tonic":
			return use_consumable(item_id)
		"torch":
			return toggle_torch()
		_:
			return false


func use_armed_wheel_item() -> bool:
	if wheel_armed_index < 0:
		return false
	var index := wheel_armed_index
	wheel_armed_index = -1
	if not wheel_item_locked(wheel_slot_item(index)):
		return false
	return use_wheel_item(index)


# Keep a loaded/older wheel array at exactly six valid, unique item ids while preserving
# any sectors the player deliberately left empty.
func normalize_wheel() -> void:
	var clean: Array = ["", "", "", "", "", ""]
	var seen := {}
	for i in mini(wheel_slots.size(), WHEEL_SIZE):
		var item_id := str(wheel_slots[i])
		if item_id.is_empty() or not is_wheel_item(item_id) or seen.has(item_id):
			continue
		seen[item_id] = true
		clean[i] = item_id
	wheel_slots = clean
	var clean_locks := {}
	for id in WHEEL_ITEMS:
		if bool(wheel_locks.get(id, false)):
			clean_locks[id] = true
	wheel_locks = clean_locks
	wheel_selected = clampi(wheel_selected, 0, WHEEL_SIZE - 1)
	if wheel_armed_index >= WHEEL_SIZE:
		wheel_armed_index = -1


func item_count(item_id: String) -> int:
	match item_id:
		"remote":
			return 1 if has_remote else 0
		"rock_jr":
			return 1 if rock_jr_ready else 0
		"torch":
			return 1 if has_torch else 0
		_:
			return int(item_counts.get(item_id, 0))


func add_item(item_id: String, n: int = 1) -> void:
	item_counts[item_id] = int(item_counts.get(item_id, 0)) + n
	items_changed.emit()


func consume_item(item_id: String, n: int = 1) -> bool:
	var have := item_count(item_id)
	if have < n or n <= 0:
		return false
	var left := have - n
	if left <= 0:
		item_counts.erase(item_id)
	else:
		item_counts[item_id] = left
	items_changed.emit()
	return true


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


# Smuggler consumables. Kept in one place so the C wheel, the inventory Use button and
# any future shop stock all behave exactly the same.
func use_consumable(item_id: String) -> bool:
	var have := int(item_counts.get(item_id, 0))
	if have <= 0:
		popup("No %s left" % loot_item_name(item_id).to_lower(), _player_pos())
		return false
	match item_id:
		"deep_flask":
			item_counts[item_id] = have - 1
			add_stamina(100.0)
			popup("+100 STAMINA", _player_pos() + Vector2(0, -24))
		"ward_rune":
			if ward_charges >= 3:
				popup("The ward is already at full strength", _player_pos())
				return false
			item_counts[item_id] = have - 1
			ward_charges += 1
			popup("WARD RUNE ARMED (%d)" % ward_charges, _player_pos() + Vector2(0, -24))
		"ember_tonic":
			if hp >= hp_max():
				popup("HP is already full", _player_pos())
				return false
			item_counts[item_id] = have - 1
			heal(2)
			popup("+2 HP", _player_pos() + Vector2(0, -24))
		_:
			return false
	if int(item_counts.get(item_id, 0)) <= 0:
		item_counts.erase(item_id)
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
	remote_cd = remote_cooldown_max()
	items_changed.emit()
	return true


func throw_rock(dir: Vector2) -> bool:
	if not rock_jr_ready:
		# Rock Jr. is already out there: pressing 2 again calls him back if he is close.
		if recall_rock_jr():
			return true
		popup("Rock Jr. is out of reach", _player_pos())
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


# How far away Rock Jr. can still be called back from, in tiles.
const ROCK_JR_RECALL_TILES := 2.2


# Calls Rock Jr. back from the floor or from a water bridge. Returns true if he was picked up.
func recall_rock_jr() -> bool:
	if rock_jr_ready:
		return false
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return false
	var reach := GameState.TILE * ROCK_JR_RECALL_TILES
	var best = null
	var best_dist := reach
	for r in get_tree().get_nodes_in_group("rock_jr"):
		if not is_instance_valid(r):
			continue
		var d: float = r.global_position.distance_to(p.global_position)
		if d <= best_dist:
			best = r
			best_dist = d
	if best == null:
		return false
	if best.floating:
		# Standing on the bridge: pulling it away would leave the player over open water.
		var here := tile_of(p.global_position)
		var next := tile_of(p.step_target) if p.moving else here
		if best.bridge_tile == here or best.bridge_tile == next:
			popup("Step off Rock Jr. first", p.global_position + Vector2(0, -20))
			return false
	if not best.has_method("recover"):
		return false
	best.recover("Rock Jr. called back")
	return true


func toggle_torch() -> bool:
	if not has_torch:
		return false
	torch_lit = not torch_lit
	torch_changed.emit(torch_lit)
	items_changed.emit()
	popup("TORCH LIT - light draws eyes" if torch_lit else "TORCH OUT",
		_player_pos() + Vector2(0, -24))
	return true


func set_torch_lit(value: bool) -> void:
	if not has_torch or torch_lit == value:
		return
	torch_lit = value
	torch_changed.emit(torch_lit)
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
	next_dial = dial
	get_tree().reload_current_scene.call_deferred()


func restart_hardcore_run() -> void:
	# Hardcore death is a full wipe: no room carry-over, no run save.
	clear_save()
	start_game()


func start_game() -> void:
	level_index = 0
	total_time = 0.0
	hp_bonus = 0
	opened_chests.clear()
	clear_journal()
	item_counts = {"bandage": 1, "flask": 0}
	coins = 0
	xp_level = 1
	xp = 0
	vendor_purchases.clear()
	smuggler_known = false
	key_counts.clear()
	special_keys.clear()
	has_remote = true
	has_torch = true
	torch_lit = true
	rock_jr_ready = true
	remote_cd = 0.0
	remote_aim_active = false
	wheel_slots = WHEEL_DEFAULT.duplicate()
	wheel_locks.clear()
	wheel_selected = 0
	wheel_armed_index = -1
	backpack_slots.clear()
	item_wheel_open = false
	stamina_max = max_stamina_for_level(0)
	stamina = stamina_max
	stamina_lock = 0.0
	dial = MIN_DIAL
	next_dial = -1
	pending_notice = ""
	load_notice = ""
	power_wheel_open = false
	cinematic = false
	keys = 0
	Engine.time_scale = GAME_SPEED
	get_tree().change_scene_to_file.call_deferred(levels[0])


func next_level() -> bool:
	var remaining := enemies_remaining()
	if remaining > 0:
		popup("The exit is sealed - %d enem%s left" % [remaining, "y" if remaining == 1 else "ies"],
			_player_pos() + Vector2(0, -20))
		return false
	next_dial = dial
	level_index += 1
	if level_index >= levels.size():
		clear_save()
		get_tree().change_scene_to_file.call_deferred(END_SCENE)
	else:
		save_run()
		get_tree().change_scene_to_file.call_deferred(levels[level_index])
	return true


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
	return _save_version_supported(int(cf.get_value("run", "version", 0)))


func _save_version_supported(version: int) -> bool:
	# Version 1 saves are migrated on load: the level layouts, relic ids and secret
	# locations changed, so the hidden collectibles are reset while room, coins, notes
	# and inventory progress are kept.
	return version == SAVE_VERSION or version == 1


func saved_room_index() -> int:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return -1
	if not _save_version_supported(int(cf.get_value("run", "version", 0))):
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
	cf.set_value("run", "special_keys", special_keys)
	cf.set_value("run", "accessory_counts", accessory_counts)
	cf.set_value("run", "equipped", equipped)
	cf.set_value("run", "coins", coins)
	cf.set_value("run", "xp_level", xp_level)
	cf.set_value("run", "xp", xp)
	cf.set_value("run", "vendor_purchases", vendor_purchases)
	cf.set_value("run", "smuggler_known", smuggler_known)
	cf.set_value("run", "has_remote", has_remote)
	cf.set_value("run", "has_torch", has_torch)
	cf.set_value("run", "torch_lit", torch_lit)
	cf.set_value("run", "dial", dial)
	cf.set_value("run", "opened_chests", opened_chests)
	cf.set_value("run", "wheel_slots", wheel_slots)
	cf.set_value("run", "wheel_locks", wheel_locks)
	cf.set_value("run", "backpack_slots", backpack_slots)
	var err := cf.save(SAVE_PATH)
	if err != OK:
		push_warning("Rock & Brock: could not write the save file (%s)" % error_string(err))


func load_run() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return false
	var version := int(cf.get_value("run", "version", 0))
	if not _save_version_supported(version):
		return false
	var migrating := version < SAVE_VERSION
	load_notice = ""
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
	coins = maxi(0, int(cf.get_value("run", "coins", 0)))
	special_keys = {}
	var saved_special = cf.get_value("run", "special_keys", {})
	if saved_special is Dictionary:
		for key in saved_special.keys():
			special_keys[str(key)] = int(saved_special[key])
	accessory_counts = {}
	var saved_acc = cf.get_value("run", "accessory_counts", {})
	if saved_acc is Dictionary:
		for key in saved_acc.keys():
			accessory_counts[str(key)] = int(saved_acc[key])
	equipped = {"necklace": "", "ring1": "", "ring2": ""}
	var saved_equipped = cf.get_value("run", "equipped", {})
	if saved_equipped is Dictionary:
		for key in ["necklace", "ring1", "ring2"]:
			equipped[key] = str(saved_equipped.get(key, ""))
	xp_level = maxi(1, int(cf.get_value("run", "xp_level", 1)))
	xp = maxi(0, int(cf.get_value("run", "xp", 0)))
	vendor_purchases = {}
	var purchases = cf.get_value("run", "vendor_purchases", {})
	if purchases is Dictionary:
		vendor_purchases = purchases.duplicate()
	smuggler_known = bool(cf.get_value("run", "smuggler_known", false))
	has_remote = bool(cf.get_value("run", "has_remote", true))
	has_torch = bool(cf.get_value("run", "has_torch", true))
	torch_lit = bool(cf.get_value("run", "torch_lit", true))
	opened_chests = {}
	var chests = cf.get_value("run", "opened_chests", {})
	if chests is Dictionary:
		opened_chests = chests.duplicate()
	wheel_slots = WHEEL_DEFAULT.duplicate()
	var saved_wheel = cf.get_value("run", "wheel_slots", [])
	if saved_wheel is Array:
		for i in mini(saved_wheel.size(), WHEEL_SIZE):
			wheel_slots[i] = str(saved_wheel[i])
	wheel_locks = {}
	var saved_locks = cf.get_value("run", "wheel_locks", {})
	if saved_locks is Dictionary:
		for key in saved_locks.keys():
			if bool(saved_locks[key]):
				wheel_locks[str(key)] = true
	normalize_wheel()
	wheel_selected = 0
	wheel_armed_index = -1
	backpack_slots.clear()
	var saved_slots = cf.get_value("run", "backpack_slots", [])
	if saved_slots is Array and not saved_slots.is_empty():
		for key in saved_slots:
			backpack_slots.append(str(key))
	else:
		# Older saves stored only the order of a packed backpack; keep that order and
		# let sync_backpack() spread it across the fixed grid.
		var saved_order = cf.get_value("run", "backpack_order", [])
		if saved_order is Array:
			for key in saved_order:
				backpack_slots.append(str(key))
	item_wheel_open = false
	if migrating:
		# The redesigned levels renumber relics, secrets and chests. Keep room, coins,
		# notes and backpack progress; reset the content that moved.
		collectibles.clear()
		collectible_ids.clear()
		secrets.clear()
		secret_ids.clear()
		accessory_counts.clear()
		equipped = {"necklace": "", "ring1": "", "ring2": ""}
		special_keys.clear()
		vendor_purchases.clear()
		opened_chests.clear()
	sync_backpack()
	rock_jr_ready = true
	remote_cd = 0.0
	remote_aim_active = false
	stamina_max = max_stamina_for_level(level_index)
	stamina = stamina_max
	stamina_lock = 0.0
	stamina_idle = STAMINA_REGEN_DELAY
	dial = MIN_DIAL
	next_dial = int(cf.get_value("run", "dial", -1))
	if next_dial < MIN_DIAL:
		next_dial = -1          # older saves fall back to the level's start_dial
	pending_notice = ""
	if migrating:
		load_notice = ("Save migrated to the new run format: room, coins and notes kept; "
			+ "hidden relics and secrets reset.")
	power_wheel_open = false
	cinematic = false
	Engine.time_scale = GAME_SPEED
	notes_changed.emit(notes.size())
	collectibles_changed.emit(collectibles.size())
	accessories_changed.emit()
	secrets_changed.emit(secrets.size())
	_refresh_key_total()
	items_changed.emit()
	keys_changed.emit(keys)
	get_tree().change_scene_to_file.call_deferred(levels[level_index])
	return true


func clear_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("save.cfg"):
		dir.remove("save.cfg")
