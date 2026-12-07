extends CharacterBody2D
# Scene: Boulder (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# Dial behaviour:
#   ALL   crushes any enemy it moves into (push, drag or slide)
#   1-2   one tile per push (hold Q to grab: dial 1-2 only)
#   3-4   slides until it hits something
#   5-6   slides, smashes breakable walls
#   7-8   same as 5-6 + ricochet: turns 90 degrees at a wall (max 2 bounces)
#   9-10  same as 7-8 off, shockwave when it stops (kills enemies, flips levers within 2.5 tiles)
#   11    unstoppable: also destroys doors and levers in its path

const STEP_TIME := 0.12
const SLIDE_TIME := 0.06
const MAX_SLIDE := 40
const MAX_BOUNCES := 2
const SHOCK_RADIUS := 2.5   # in tiles

var moving := false


func _ready() -> void:
	add_to_group("boulder")
	collision_layer = 1 << 2   # layer 3
	collision_mask = 1         # walls only
	global_position = GameState.snap(global_position)
	GameState.dial_changed.connect(_on_dial_changed)
	_on_dial_changed(GameState.dial)


func _on_dial_changed(value: int) -> void:
	# glow: white at 1, hot red at 11
	var t := float(value - 1) / 10.0
	modulate = Color(1, 1, 1).lerp(Color(1.0, 0.25, 0.15), t)


# Called by the player. Returns true if the boulder moved.
func push(dir: Vector2) -> bool:
	if moving:
		return false
	var d := GameState.dial
	if not _can_enter(dir, d >= 5, d == 11):
		return false
	_slide(dir)
	return true


# Called by the player while holding Q and moving sideways.
func can_drag(dir: Vector2) -> bool:
	return not moving and _can_enter(dir, false, false)


func drag(dir: Vector2) -> void:
	_apply_entry(dir, false, false)   # crushes an enemy on the tile it enters
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, STEP_TIME)
	tw.finished.connect(func(): moving = false)


# Called by the player while holding Q and walking directly away.
func pull_to(pos: Vector2) -> bool:
	if moving:
		return false
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", pos, STEP_TIME)
	tw.finished.connect(func(): moving = false)
	return true


func _slide(dir: Vector2) -> void:
	moving = true
	var d := GameState.dial            # dial is locked in for this whole move
	var slides := d >= 3
	var smashes := d >= 5
	var ricochets := d == 7 or d == 8
	var unstoppable := d == 11
	var max_steps := MAX_SLIDE if slides else 1
	var bounces := 0
	var steps := 0

	while steps < max_steps:
		if not _can_enter(dir, smashes, unstoppable):
			if ricochets and bounces < MAX_BOUNCES:
				var new_dir = _bounce_dir(dir, smashes, unstoppable)
				if new_dir != Vector2.ZERO:
					dir = new_dir
					bounces += 1
					continue
			break
		_apply_entry(dir, smashes, unstoppable)
		var tw := create_tween()
		var t := SLIDE_TIME if slides else STEP_TIME
		tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, t)
		await tw.finished
		steps += 1

	global_position = GameState.snap(global_position)
	moving = false
	if d >= 9:
		_shockwave()


func _can_enter(dir: Vector2, smashes: bool, unstoppable: bool) -> bool:
	var target := global_position + dir * GameState.TILE
	if GameState.node_at("player", target) != null:
		return false
	if smashes and GameState.node_at("breakable", target) != null:
		return true
	if unstoppable and GameState.node_at("door", target) != null:
		return true
	return not test_move(global_transform, dir * GameState.TILE)


func _apply_entry(dir: Vector2, smashes: bool, unstoppable: bool) -> void:
	var target := global_position + dir * GameState.TILE
	var e = GameState.node_at("enemy", target)
	if e != null:
		e.die()                       # crush at ANY dial
	if smashes:
		var b = GameState.node_at("breakable", target)
		if b != null:
			b.smash()
	if unstoppable:
		for g in ["door", "lever"]:
			var n = GameState.node_at(g, target)
			if n != null:
				n.queue_free()


func _bounce_dir(dir: Vector2, smashes: bool, unstoppable: bool) -> Vector2:
	# try turning right, then left, then straight back
	var options := [dir.rotated(PI / 2).round(), dir.rotated(-PI / 2).round(), -dir]
	for o in options:
		if _can_enter(o, smashes, unstoppable):
			return o
	return Vector2.ZERO


func _shockwave() -> void:
	var r := GameState.TILE * SHOCK_RADIUS
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(global_position) <= r:
			e.die()
	for l in get_tree().get_nodes_in_group("lever"):
		if l.global_position.distance_to(global_position) <= r:
			l.trigger()
	GameState.shake.emit(4.0)
