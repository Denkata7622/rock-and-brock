extends Camera2D
# Attach this script to the level's Camera2D (delete any manual Position on it).
#
# ROOMS: the level is a GRID of equal rooms, `room_tiles` big, laid edge to edge.
#   Room (0,0) = tiles 0..19 x 0..10, room (1,0) = tiles 20..39 x 0..10, room (0,1) = tiles 0..19 x 11..21 ...
#   Leave a gap in the wall between two rooms to make a doorway.
# When you step into another room the game freezes for a moment and the camera glides over.
# Enemies and turrets only act when you are in THEIR room.
# Keep room_tiles equal to your viewport (640x360 = 20 x 11 tiles) so one room fills the screen.

@export var room_tiles := Vector2i(20, 11)
@export var transition_time := 0.35
@export var view_zoom := 0.75

var cell := Vector2i(-999, -999)
var transitioning := false
var shake_amp := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # keeps running while the game is frozen
	zoom = Vector2(view_zoom, view_zoom)       # show the room plus its border walls
	GameState.room_tiles = room_tiles
	make_current()
	_snap_to_player.call_deferred()


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false               # never leave the game frozen


func _player():
	return get_tree().get_first_node_in_group("player")


func _room_center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * Vector2(room_tiles) * GameState.TILE


func _snap_to_player() -> void:
	var p = _player()
	if p == null:
		return
	cell = GameState.room_of(p.global_position)
	global_position = _room_center(cell)


func add_shake(amount: float) -> void:
	shake_amp = minf(shake_amp + amount * Settings.shake_scale, 24.0)


func _process(delta: float) -> void:
	# screen shake: random jitter that dies away quickly, snapped to whole pixels
	if shake_amp > 0.3:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amp
		offset = offset.round()
		shake_amp = lerpf(shake_amp, 0.0, 1.0 - exp(-9.0 * delta))
	else:
		shake_amp = 0.0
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
