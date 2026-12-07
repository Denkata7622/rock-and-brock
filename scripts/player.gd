extends CharacterBody2D
# Scene: Player (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# Hold Q next to the boulder (any side) to GRAB it:
#   move away from it  -> it follows you (pull)
#   move sideways      -> it moves with you, same direction
#   move into it       -> normal push
# Only works at dial 1-2 (too hot to hold above that). Change GRAB_MAX_DIAL to adjust.

const MOVE_TIME := 0.12
const GRAB_MAX_DIAL := 2

var moving := false
var dead := false
var buffered := Vector2.ZERO   # last direction tapped while moving
var last_dir := Vector2.DOWN   # last direction we moved (turrets and ambushers read this)


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1   # layer 2
	collision_mask = 1         # collides with walls only (layer 1)
	global_position = GameState.snap(global_position)


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event.is_action_pressed("crank_up"):
		GameState.crank_up()
	elif event.is_action_pressed("crank_down"):
		GameState.crank_down()
	elif event.is_action_pressed("restart"):
		GameState.restart_room()
	elif event.is_action_pressed("move_right"):
		buffered = Vector2.RIGHT
	elif event.is_action_pressed("move_left"):
		buffered = Vector2.LEFT
	elif event.is_action_pressed("move_down"):
		buffered = Vector2.DOWN
	elif event.is_action_pressed("move_up"):
		buffered = Vector2.UP


func _physics_process(_delta: float) -> void:
	if dead:
		return
	# yellow tint while holding the boulder
	modulate = Color(1.0, 0.9, 0.5) if _grabbed_boulder() != null else Color(1, 1, 1)
	if moving:
		return
	var dir := Vector2.ZERO
	if Input.is_action_pressed("move_right"):
		dir = Vector2.RIGHT
	elif Input.is_action_pressed("move_left"):
		dir = Vector2.LEFT
	elif Input.is_action_pressed("move_down"):
		dir = Vector2.DOWN
	elif Input.is_action_pressed("move_up"):
		dir = Vector2.UP
	if buffered != Vector2.ZERO:
		dir = buffered
	buffered = Vector2.ZERO
	if dir != Vector2.ZERO:
		try_move(dir)


func _grabbed_boulder():
	if not Input.is_action_pressed("grab") or GameState.dial > GRAB_MAX_DIAL:
		return null
	# sides first, then corners (so touching with just a corner of the sprite works)
	var around := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP,
		Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]
	for d in around:
		var b = GameState.node_at("boulder", global_position + d * GameState.TILE)
		if b != null:
			return b
	return null


func try_move(dir: Vector2) -> void:
	var tile := GameState.TILE
	var target := global_position + dir * tile

	# walking into an enemy = death
	if GameState.node_at("enemy", target) != null:
		die()
		return

	var held = _grabbed_boulder()
	var rel := Vector2.ZERO
	if held != null:
		rel = ((held.global_position - global_position) / tile).round()

	if held != null and dir != rel:
		# GRAB: boulder moves together with us
		if test_move(global_transform, dir * tile):
			return                           # wall in front of us
		if dir == -rel:
			if not held.pull_to(global_position):
				return
		else:
			if not held.can_drag(dir):
				return                       # wall in front of the boulder
			held.drag(dir)
	else:
		var boulder = GameState.node_at("boulder", target)
		if boulder != null:
			if not boulder.push(dir):
				return                       # boulder can't move, so neither can we
		elif test_move(global_transform, dir * tile):
			return                           # wall

	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite and dir.x != 0.0:
		sprite.flip_h = dir.x < 0.0

	last_dir = dir
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", target, MOVE_TIME)
	tw.finished.connect(func(): moving = false)


func die() -> void:
	if dead:
		return
	dead = true
	modulate = Color(1, 0.3, 0.3)
	await get_tree().create_timer(0.15).timeout
	GameState.restart_room()
