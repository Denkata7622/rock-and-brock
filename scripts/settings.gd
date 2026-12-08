extends Node
# Global settings. Saved to user://settings.cfg and applied before the menu appears.

const CONFIG_PATH := "user://settings.cfg"
const DEFAULT_RESOLUTION := Vector2i(1280, 720)
const RESOLUTIONS := [
	Vector2i(1024, 576),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
const DIFFICULTY_NAMES := ["Easy", "Normal", "Hard"]
const DIFFICULTY_DESCRIPTIONS := [
	"More HP; slower enemies; faster stamina recovery.",
	"The intended baseline.",
	"Tougher, faster enemies; shorter windups; slower stamina recovery.",
]

var resolution := DEFAULT_RESOLUTION
var fullscreen := false
var vsync := true
var volume := 0.8
var shake_scale := 1.0
var difficulty := 1


func _ready() -> void:
	load_settings()
	apply_display()
	apply_audio()


func load_settings() -> void:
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
	difficulty = clampi(int(cf.get_value("gameplay", "difficulty", 1)), 0, 2)


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("display", "resolution", resolution)
	cf.set_value("display", "fullscreen", fullscreen)
	cf.set_value("display", "vsync", vsync)
	cf.set_value("audio", "volume", volume)
	cf.set_value("gameplay", "shake", shake_scale)
	cf.set_value("gameplay", "difficulty", difficulty)
	cf.save(CONFIG_PATH)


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


func set_difficulty(index: int) -> void:
	difficulty = clampi(index, 0, 2)
	save_settings()
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("on_difficulty_changed"):
		gs.on_difficulty_changed()


func difficulty_name() -> String:
	return DIFFICULTY_NAMES[clampi(difficulty, 0, 2)]


func difficulty_description() -> String:
	return DIFFICULTY_DESCRIPTIONS[clampi(difficulty, 0, 2)]


func player_hp_bonus() -> int:
	return 1 if difficulty == 0 else 0


func enemy_hp_mult() -> float:
	match difficulty:
		0:
			return 0.75
		2:
			return 1.4
		_:
			return 1.0


func enemy_step_mult() -> float:
	match difficulty:
		0:
			return 1.1
		2:
			return 0.83
		_:
			return 1.0


func cooldown_mult() -> float:
	match difficulty:
		0:
			return 1.2
		2:
			return 0.75
		_:
			return 1.0


func telegraph_mult() -> float:
	match difficulty:
		0:
			return 1.15
		2:
			return 0.8
		_:
			return 1.0


func invuln_mult() -> float:
	match difficulty:
		0:
			return 1.2
		2:
			return 0.8
		_:
			return 1.0


func stamina_regen_mult() -> float:
	match difficulty:
		0:
			return 1.25
		2:
			return 0.8
		_:
			return 1.0


func boss_hp_mult() -> float:
	match difficulty:
		0:
			return 0.8
		2:
			return 1.4
		_:
			return 1.0


func bishop_range_bonus() -> int:
	return 2 if difficulty == 2 else 0


func reset_defaults() -> void:
	resolution = DEFAULT_RESOLUTION
	fullscreen = false
	vsync = true
	volume = 0.8
	shake_scale = 1.0
	difficulty = 1
	apply_display()
	apply_audio()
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
