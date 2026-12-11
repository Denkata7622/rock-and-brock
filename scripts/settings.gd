extends Node
# Global settings. Saved to user://settings.cfg and applied before the menu appears.

const CONFIG_PATH := "user://settings.cfg"
const DEFAULT_RESOLUTION := Vector2i(1600, 900)   # exactly 2x the 800x450 game viewport
const RESOLUTIONS := [
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(1280, 720),
	Vector2i(1024, 576),
]
# Rebindable controls. Each action keeps a list of keys: index 0 is the primary key the
# Controls menu edits, the rest are fixed secondaries (arrows, Shift) so a bad binding can
# never leave the player without a way to move.
const DEFAULT_BINDINGS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"grab": [KEY_Q],
	"kick": [KEY_E, KEY_SHIFT],
	"power_wheel": [KEY_F],
	"restart": [KEY_X],
	"rotate": [KEY_R],
	"inventory": [KEY_TAB],
	"journal": [KEY_L],
	"pause": [KEY_ESCAPE],
	"item_wheel": [KEY_C],
}
const BINDABLE_ACTIONS := [
	["move_up", "Move up"],
	["move_down", "Move down"],
	["move_left", "Move left"],
	["move_right", "Move right"],
	["grab", "Grab / drag rock"],
	["kick", "Power kick"],
	["power_wheel", "Power dial"],
	["item_wheel", "Item wheel (hotbar)"],
	["restart", "Restart room"],
	["rotate", "Rotate rock around you"],
	["inventory", "Inventory"],
	["journal", "Journal"],
	["pause", "Pause"],
]
# Hardcore is not a separate toggle: it is the fifth difficulty. It uses every Ultra Hard
# combat multiplier and adds permadeath on top (see is_hardcore/_combat_difficulty).
const EASY := 0
const NORMAL := 1
const HARD := 2
const ULTRA_HARD := 3
const HARDCORE := 4
const DIFFICULTY_COUNT := 5
const DIFFICULTY_NAMES := ["Easy", "Normal", "Hard", "Ultra Hard", "Hardcore"]
const DIFFICULTY_DESCRIPTIONS := [
	"Slower enemies; faster stamina recovery, but the same 3-7 HP.",
	"The intended baseline.",
	"Tougher, faster enemies; shorter windups; slower stamina recovery.",
	"Ultra Hard: enemies and bosses have far more HP, move and attack much faster, and leave tiny recovery windows.",
	"Hardcore: Ultra Hard combat plus no respawn. One death wipes the run and restarts at room 1.",
]

var resolution := DEFAULT_RESOLUTION
var fullscreen := false
var vsync := true
var volume := 0.8
var shake_scale := 1.0
var difficulty := NORMAL
var lighting := true          # cinematic darkness overlay; turn off for a flat, readable map
var bindings := {}


func _ready() -> void:
	load_settings()
	apply_display()
	apply_audio()
	apply_bindings()


func load_settings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	var cf := ConfigFile.new()
	if cf.load(CONFIG_PATH) != OK:
		return
	var res = cf.get_value("display", "resolution", DEFAULT_RESOLUTION)
	if res is Vector2i:
		resolution = res
	fullscreen = bool(cf.get_value("display", "fullscreen", false))
	vsync = bool(cf.get_value("display", "vsync", true))
	volume = clampf(float(cf.get_value("audio", "volume", 0.8)), 0.0, 1.0)
	shake_scale = clampf(float(cf.get_value("gameplay", "shake", 1.0)), 0.0, 1.5)
	difficulty = clampi(int(cf.get_value("gameplay", "difficulty", NORMAL)), 0, DIFFICULTY_COUNT - 1)
	# Migration: the old standalone Hardcore checkbox is now a difficulty. Anyone who had
	# it enabled moves to Hardcore, regardless of the base difficulty they picked before.
	if bool(cf.get_value("gameplay", "hardcore", false)):
		difficulty = HARDCORE
	lighting = bool(cf.get_value("gameplay", "lighting", true))
	var has_rotate_binding := cf.has_section_key("controls", "rotate")
	for action in DEFAULT_BINDINGS.keys():
		var saved = cf.get_value("controls", action, [])
		if not (saved is Array) or saved.is_empty():
			continue
		var keys: Array = []
		for k in saved:
			if k is int and k > 0:
				keys.append(k)
		if keys.is_empty():
			continue
		# Keep the fixed secondaries (arrows / Shift) after the player's primary key.
		for extra in DEFAULT_BINDINGS[action].slice(1):
			if not keys.has(extra):
				keys.append(extra)
		# Migration from the old control scheme: R used to restart the room. When this
		# settings file predates the rotate action, move restart to X so R can rotate.
		if action == "restart" and not has_rotate_binding and int(keys[0]) == KEY_R:
			keys[0] = KEY_X
		bindings[action] = keys


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("display", "resolution", resolution)
	cf.set_value("display", "fullscreen", fullscreen)
	cf.set_value("display", "vsync", vsync)
	cf.set_value("audio", "volume", volume)
	cf.set_value("gameplay", "shake", shake_scale)
	cf.set_value("gameplay", "difficulty", difficulty)
	cf.set_value("gameplay", "lighting", lighting)
	for action in bindings.keys():
		cf.set_value("controls", action, bindings[action])
	cf.save(CONFIG_PATH)


# ---------- key bindings ----------

func apply_bindings() -> void:
	for action in bindings.keys():
		if not InputMap.has_action(action):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				InputMap.action_erase_event(action, ev)
		for k in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k) as Key
			InputMap.action_add_event(action, ev)


func set_binding(action: String, key: int) -> void:
	if not bindings.has(action) or key <= 0:
		return
	# One key drives one action: whatever owned this key takes over the key we give up,
	# so no action is ever left without a binding.
	var previous := int(bindings[action][0])
	for other in bindings.keys():
		if other == action:
			continue
		var list: Array = bindings[other]
		var index: int = list.find(key)
		if index < 0:
			continue
		if list.has(previous) or previous == key:
			list.remove_at(index)
		else:
			list[index] = previous
	var mine: Array = bindings[action]
	mine[0] = key
	for i in range(mine.size() - 1, 0, -1):
		if mine[i] == key:
			mine.remove_at(i)
	apply_bindings()
	save_settings()


func reset_bindings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	apply_bindings()
	save_settings()


func binding_name(action: String) -> String:
	if not bindings.has(action) or bindings[action].is_empty():
		return "—"
	return OS.get_keycode_string(int(bindings[action][0]))


func is_default_binding(action: String) -> bool:
	if not bindings.has(action):
		return true
	return int(bindings[action][0]) == int(DEFAULT_BINDINGS[action][0])


func apply_display() -> void:
	if OS.has_feature("web"):
		apply_vsync()
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(resolution)
		_center_window.call_deferred()
	apply_vsync()


func apply_vsync() -> void:
	if OS.has_feature("web"):
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func apply_audio() -> void:
	if volume <= 0.001:
		AudioServer.set_bus_volume_db(0, -80.0)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))


func set_resolution(size: Vector2i) -> void:
	resolution = size
	if not fullscreen:
		DisplayServer.window_set_size(size)
		_center_window.call_deferred()
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_display()
	save_settings()


func set_vsync(enabled: bool) -> void:
	vsync = enabled
	apply_vsync()
	save_settings()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_settings()


func set_shake(value: float) -> void:
	shake_scale = clampf(value, 0.0, 1.5)
	save_settings()


func set_lighting(enabled: bool) -> void:
	lighting = enabled
	save_settings()


func set_difficulty(index: int) -> void:
	difficulty = clampi(index, 0, DIFFICULTY_COUNT - 1)
	save_settings()
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("on_difficulty_changed"):
		gs.on_difficulty_changed()


func is_ultra_hard() -> bool:
	return difficulty >= ULTRA_HARD


func is_hardcore() -> bool:
	return difficulty == HARDCORE


# Hardcore fights exactly like Ultra Hard; the only difference is permadeath.
func _combat_difficulty() -> int:
	return ULTRA_HARD if difficulty == HARDCORE else difficulty


func difficulty_name() -> String:
	return DIFFICULTY_NAMES[clampi(difficulty, 0, DIFFICULTY_COUNT - 1)]


func difficulty_description() -> String:
	return DIFFICULTY_DESCRIPTIONS[clampi(difficulty, 0, DIFFICULTY_COUNT - 1)]


func player_hp_bonus() -> int:
	# HP is a fixed 3-cell base plus 4 relic cells (7 max). Easy mode pays off with
	# slower enemies and faster stamina instead of an extra cell.
	return 0


func enemy_hp_mult() -> float:
	match _combat_difficulty():
		0:
			return 0.75
		2:
			return 1.4
		3:
			return 1.85
		_:
			return 1.0


func enemy_step_mult() -> float:
	match _combat_difficulty():
		0:
			return 1.1
		2:
			return 0.83
		3:
			return 0.7
		_:
			return 1.0


func cooldown_mult() -> float:
	match _combat_difficulty():
		0:
			return 1.2
		2:
			return 0.75
		3:
			return 0.6
		_:
			return 1.0


func telegraph_mult() -> float:
	match _combat_difficulty():
		0:
			return 1.15
		2:
			return 0.8
		3:
			return 0.62
		_:
			return 1.0


func invuln_mult() -> float:
	match _combat_difficulty():
		0:
			return 1.2
		2:
			return 0.8
		3:
			return 0.62
		_:
			return 1.0


func stamina_regen_mult() -> float:
	match _combat_difficulty():
		0:
			return 1.25
		2:
			return 0.8
		3:
			return 0.6
		_:
			return 1.0


func boss_hp_mult() -> float:
	match _combat_difficulty():
		0:
			return 0.8
		2:
			return 1.4
		3:
			return 1.85
		_:
			return 1.0


func bishop_range_bonus() -> int:
	match _combat_difficulty():
		2:
			return 2
		3:
			return 3
		_:
			return 0


func reset_defaults() -> void:
	resolution = DEFAULT_RESOLUTION
	fullscreen = false
	vsync = true
	volume = 0.8
	shake_scale = 1.0
	difficulty = NORMAL
	lighting = true
	bindings = DEFAULT_BINDINGS.duplicate(true)
	apply_display()
	apply_audio()
	apply_bindings()
	save_settings()
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("on_difficulty_changed"):
		gs.on_difficulty_changed()


func resolution_index() -> int:
	return maxi(RESOLUTIONS.find(resolution), 0)


func _center_window() -> void:
	var screen := DisplayServer.window_get_current_screen()
	var screen_size := DisplayServer.screen_get_size(screen)
	var screen_pos := DisplayServer.screen_get_position(screen)
	var win_size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(screen_pos + (screen_size - win_size) / 2)
