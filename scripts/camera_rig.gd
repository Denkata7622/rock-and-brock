extends Camera2D
# Attach this script to the level's Camera2D (delete any manual Position on it).
#
# ROOMS: the level is a GRID of equal rooms, `room_tiles` big, laid edge to edge.
#   Room (0,0) = tiles 0..19 x 0..10, room (1,0) = tiles 20..39 x 0..10, room (0,1) = tiles 0..19 x 11..21 ...
#   Leave a gap in the wall between two rooms to make a doorway.
# When you step into another room the game freezes for a moment and the camera glides over.
# Enemies and turrets only act when you are in THEIR room.
#
# The 800x450 game viewport is split into a 640x352 map area (top-left) and the HUD
# panel (right sidebar + bottom strip). The camera is offset so the current room starts
# at screen (0,0) and fills the map area; the UI panels cover the extra world view.

@export var room_tiles := Vector2i(20, 11)
@export var transition_time := 0.35
@export var view_zoom := 1.0

var cell := Vector2i(-999, -999)
var transitioning := false
var shake_strength := 0.0
var shake_clock := 0.0
var shake_seed := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # keeps running while the game is frozen
	zoom = Vector2(view_zoom, view_zoom)       # 1.0 fills the 640x352 map area exactly
	GameState.room_tiles = room_tiles
	make_current()
	_snap_to_player.call_deferred()


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false               # never leave the game frozen


func _player():
	return get_tree().get_first_node_in_group("player")


func _room_center(c: Vector2i) -> Vector2:
	# top-left of the room in world space
	var origin := Vector2(c) * Vector2(room_tiles) * GameState.TILE
	# place that corner at screen (0,0): the camera center is half the visible world
	var visible := get_viewport().get_visible_rect().size / maxf(zoom.x, 0.01)
	return origin + visible * 0.5


func _snap_to_player() -> void:
	var p = _player()
	if p == null:
		return
	cell = GameState.room_of(p.global_position)
	global_position = _room_center(cell)


func add_shake(amount: float) -> void:
	if amount <= 0.0 or Settings.shake_scale <= 0.0:
		return
	var scaled := amount * Settings.shake_scale
	# Start a fresh phase for a new impact; stacking hits simply raise the strength.
	if shake_strength <= 0.05:
		shake_clock = 0.0
		shake_seed = randf() * TAU
	shake_strength = minf(shake_strength + scaled, 18.0)


func _process(delta: float) -> void:
	# Screen shake: smooth multi-frequency drift with a short decay. Amplitudes are tuned
	# so a light Q bump is almost subliminal, while a heavy dial hit actually moves the frame.
	if shake_strength > 0.05:
		shake_clock += delta
		var amp := minf(shake_strength, 18.0) * 0.55
		var t := shake_clock
		var nx := sin(t * 38.0 + shake_seed) * 0.65 \
			+ sin(t * 73.0 + shake_seed * 2.3) * 0.35
		var ny := sin(t * 43.0 + shake_seed * 1.7) * 0.65 \
			+ sin(t * 67.0 + shake_seed * 0.9) * 0.35
		offset = Vector2(nx, ny) * amp
		shake_strength = maxf(shake_strength - delta * (7.0 + shake_strength * 0.9), 0.0)
	else:
		shake_strength = 0.0
		shake_clock = 0.0
		offset = Vector2.ZERO

	if transitioning:
		return
	var p = _player()
	if p == null or p.dead:
		return
	# the tile we are walking into decides the room, so the camera moves when the step STARTS
	var pos: Vector2 = p.step_target if p.moving else p.global_position
	var c := GameState.room_of(pos)
	if c != cell:
		_switch_room(c)


func _switch_room(new_cell: Vector2i) -> void:
	transitioning = true
	shake_strength = 0.0
	offset = Vector2.ZERO
	cell = new_cell
	get_tree().paused = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "global_position", _room_center(new_cell), transition_time)
	tw.finished.connect(_end_transition)


func _end_transition() -> void:
	get_tree().paused = false
	transitioning = false
	# fairness: a short grace period when entering a room
	var p = _player()
	if p != null:
		p.invuln = maxf(p.invuln, 0.6)
	for e in get_tree().get_nodes_in_group("enemy"):
		if GameState.room_of(e.global_position) == cell:
			e.cooldown = maxf(e.cooldown, 1.0)
