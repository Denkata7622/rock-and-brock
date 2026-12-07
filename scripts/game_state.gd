extends Node
# AUTOLOAD name: GameState  (must be listed BEFORE Music)

signal dial_changed(value: int)
signal charges_changed(value: int)
signal shake(amount: float)

const TILE := 32
const GRID := Rect2i(0, 0, 40, 22)   # tiles searched by enemy pathfinding
const MIN_DIAL := 1
const MAX_DIAL := 11
const MENU_SCENE := "res://scenes/main_menu.tscn"
const END_SCENE := "res://scenes/end_screen.tscn"

# Add your rooms here, in play order.
var levels: Array[String] = [
	"res://scenes/levels/level_01.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
]

var dial := 1
var charges := 0
var max_dial := 11
var level_index := 0
var total_time := 0.0


func _ready() -> void:
	# Input actions are created here, no Input Map setup needed.
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("crank_up", [KEY_E])
	_add_action("crank_down", [KEY_F])
	_add_action("restart", [KEY_R])
	_add_action("grab", [KEY_Q])


func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k as Key
		InputMap.action_add_event(action_name, ev)


# ---------- helpers ----------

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


# ---------- dial ----------

func setup_room(start_dial: int, start_charges: int, room_max_dial: int) -> void:
	dial = clampi(start_dial, MIN_DIAL, MAX_DIAL)
	charges = start_charges
	max_dial = clampi(room_max_dial, MIN_DIAL, MAX_DIAL)
	dial_changed.emit(dial)
	charges_changed.emit(charges)


func crank_up() -> bool:
	if dial >= max_dial or charges <= 0:
		return false
	dial += 1
	charges -= 1
	dial_changed.emit(dial)
	charges_changed.emit(charges)
	if dial >= 9:
		shake.emit(float(dial - 8))
	return true


func heat_up() -> void:
	# free +1 notch (used by the room's Overheat timer)
	if dial >= max_dial:
		return
	dial += 1
	dial_changed.emit(dial)
	if dial >= 9:
		shake.emit(float(dial - 8))


func crank_down() -> bool:
	if dial <= MIN_DIAL:
		return false
	dial -= 1
	dial_changed.emit(dial)
	return true


func add_charges(n: int) -> void:
	charges += n
	charges_changed.emit(charges)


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
	get_tree().change_scene_to_file.call_deferred(levels[0])


func next_level() -> void:
	level_index += 1
	if level_index >= levels.size():
		get_tree().change_scene_to_file.call_deferred(END_SCENE)
	else:
		get_tree().change_scene_to_file.call_deferred(levels[level_index])


func go_menu() -> void:
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
