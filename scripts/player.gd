extends CharacterBody2D
# Scene: Player (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# MOVEMENT
#   TAP a key   -> moves exactly one tile, immediately (TAP_TIME), on the key press itself.
#   HOLD a key  -> after HOLD_DELAY it switches to running: tile after tile with no gaps (RUN_TIME).
#   Tap while mid-step -> remembered (buffered) and played the instant the step ends.
# Tune the feel with the three constants below.
#
# Hold Q next to the boulder to GRAB it at ANY dial. The grab is refreshed every frame,
# so the rock snaps into the hold the instant it is in reach - even mid-slide/ricochet.
# Ctrl toggles whether Q reaches the four corners as well as the four sides, or only the sides:
#   move away from it  -> it follows you (pull)
#   move sideways      -> it moves with you, same direction
#   move into it       -> one free tile, never the dial's slide/shot
# Dragging, pulling and Q-pushing are FREE: a grabbed rock moves one tile and costs no stamina,
# regardless of the dial. Only pushing into it spends the dial's stamina.
# Shift/E power-kicks the boulder (touching a side or standing on a corner tip): 2-tile
# fixed burst, 18 stamina. Diagonal kicks launch the boulder diagonally.
# Walk into chests / gold doors.

const TAP_TIME := 0.06     # seconds per tile for a single tap
const RUN_TIME := 0.09     # seconds per tile while a key is held
const HOLD_DELAY := 0.16   # how long a key must be held before running starts
const INVULN_TIME := 1.0
const SPAWN_PROTECTION := 0.8
const KICK_COOLDOWN := 0.6
const KICK_BUFFER := 0.18   # pressing Shift slightly early still counts
const ROTATE_BUFFER := 0.35  # an R pressed mid-step fires the moment that step ends
const CarriedTorch := preload("res://scripts/carried_torch.gd")
const MOVES := {
	"move_right": Vector2.RIGHT,
	"move_left": Vector2.LEFT,
	"move_down": Vector2.DOWN,
	"move_up": Vector2.UP,
}

var moving := false
var dead := false
var last_dir := Vector2.DOWN   # last direction we moved (turrets and ambushers read this)
var invuln := 0.0
var kick_cd := 0.0
var kick_wait := 0.0           # time left on a buffered Shift press
var rotate_wait := 0.0         # time left on a buffered R press (applied on a whole tile)
var step_target := Vector2.ZERO  # tile we are walking into (valid while moving)
var held: Array[Vector2] = []  # directions currently held, newest last
var hold_time := 0.0
var buffered := Vector2.ZERO   # direction tapped while mid-step
var carried_torch: Node2D
var water_hint_cd := 0.0
var vendor_grace := 0.0
var grabbed_boulder = null     # cached Q target; refreshed every frame so grabs snap instantly


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1   # layer 2
	collision_mask = 1         # collides with walls only (layer 1)
	global_position = GameState.snap(global_position)
	invuln = SPAWN_PROTECTION * Settings.invuln_mult()  # no cheap hits right after a room starts
	carried_torch = CarriedTorch.new()
	carried_torch.position = Vector2(12, -3)
	add_child(carried_torch)


func _unhandled_input(event: InputEvent) -> void:
	if dead or GameState.any_wheel_open() or GameState.cinematic:
		return
	if event.is_action_pressed("toggle_grab"):
		GameState.toggle_grab_mode()
		return
	if event.is_action_pressed("remote_aim_toggle"):
		if not GameState.has_remote:
			GameState.popup("No remote", global_position + Vector2(0, -20))
			return
		GameState.remote_aim_active = not GameState.remote_aim_active
		GameState.popup("REMOTE: choose a direction (T cancels)" if GameState.remote_aim_active
			else "REMOTE OFF", global_position + Vector2(0, -20))
		return
	if _remote_aiming():
		for a in MOVES:
			if event.is_action_pressed(a):
				if GameState.use_remote(MOVES[a]):
					GameState.remote_aim_active = false
				return
	for a in MOVES:
		if event.is_action_pressed(a):
			_press(MOVES[a])
			return
		if event.is_action_released(a):
			_release(MOVES[a])
			return
	if event.is_action_pressed("restart"):
		GameState.restart_room()
	elif event.is_action_pressed("rotate"):
		_queue_rotate()
	elif event.is_action_pressed("kick"):
		kick_wait = KICK_BUFFER
		_try_kick()


# ---------- input -> movement ----------

func _press(d: Vector2) -> void:
	held.erase(d)
	held.append(d)
	hold_time = 0.0
	if moving:
		buffered = d                    # plays the moment the current step ends
	else:
		try_move(d, TAP_TIME)           # instant: right on the key press


func _release(d: Vector2) -> void:
	held.erase(d)
	if not held.is_empty():
		hold_time = HOLD_DELAY          # another key is still down: keep running


func _on_step_done() -> void:
	moving = false
	_flush_rotate()                 # R pressed while running lands here, on a whole tile
	_continue()


# Called whenever we are free to move: plays a buffered tap, or keeps running.
func _continue() -> void:
	if dead or moving or _remote_aiming() or GameState.any_wheel_open():
		return
	if buffered != Vector2.ZERO:
		var d := buffered
		buffered = Vector2.ZERO
		if try_move(d, TAP_TIME):
			return
	if not held.is_empty() and hold_time >= HOLD_DELAY:
		try_move(held.back(), RUN_TIME)


func _physics_process(delta: float) -> void:
	if dead or GameState.cinematic:
		rotate_wait = 0.0
		return
	invuln = maxf(invuln - delta, 0.0)
	kick_cd = maxf(kick_cd - delta, 0.0)
	water_hint_cd = maxf(water_hint_cd - delta, 0.0)
	vendor_grace = maxf(vendor_grace - delta, 0.0)
	_refresh_grab()
	if kick_wait > 0.0:
		kick_wait -= delta
		if _try_kick():
			kick_wait = 0.0
	if rotate_wait > 0.0 and not GameState.any_wheel_open():
		rotate_wait = maxf(rotate_wait - delta, 0.0)
		if not moving and _rotate_rock(false):
			rotate_wait = 0.0
		elif rotate_wait <= 0.0:
			rotate_wait = 0.0
			_rotate_rock(true)     # say why the buffered turn never happened

	if GameState.any_wheel_open():
		held.clear()
		buffered = Vector2.ZERO
		hold_time = 0.0
		rotate_wait = 0.0
		return

	# yellow tint while holding the boulder, blink while invulnerable
	var tint := Color(1.0, 0.9, 0.5) if _grabbed_boulder() != null else Color(1, 1, 1)
	if invuln > 0.0 and int(invuln * 12.0) % 2 == 0:
		tint.a = 0.35
	modulate = tint

	if _remote_aiming():
		# while aiming the remote, direction keys move the boulder instead of the player
		held.clear()
		buffered = Vector2.ZERO
		hold_time = 0.0
		return

	# keep `held` honest (window focus changes, keys pressed during menus...)
	for a in MOVES:
		var d: Vector2 = MOVES[a]
		if Input.is_action_pressed(a):
			if not held.has(d):
				held.append(d)
		else:
			held.erase(d)
	if held.is_empty():
		hold_time = 0.0
	else:
		hold_time += delta

	if not moving:
		_continue()                     # also retries if a step was blocked a frame ago


# ---------- boulder helpers ----------

func _remote_aiming() -> bool:
	return GameState.has_remote and (GameState.remote_aim_active
		or Input.is_action_pressed("remote_aim"))


func _grabbed_boulder():
	if grabbed_boulder != null and is_instance_valid(grabbed_boulder):
		return grabbed_boulder
	return null


# Re-evaluated every frame while Q is held. This is what makes a grab "snap" the moment
# the rock comes into reach - even if it is mid-ricochet, which is stopped and picked up.
func _refresh_grab() -> void:
	var wants := Input.is_action_pressed("grab") and not dead \
		and not GameState.any_wheel_open() and not _remote_aiming()
	if not wants:
		_release_grab()
		return
	var origin := step_target if moving else global_position
	var found = _find_grab_boulder(origin)
	if found != null:
		if found != grabbed_boulder:
			_release_grab()
			if found.has_method("grab_attach"):
				found.grab_attach()
			grabbed_boulder = found
	elif grabbed_boulder != null and not moving:
		_release_grab()


func _find_grab_boulder(origin: Vector2):
	# First look at the exact adjacent tiles (8-way or 4-way, per Ctrl).
	var around := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
	if GameState.grab_corners:
		around.append_array([Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)])
	for d in around:
		var b = GameState.node_at("boulder", origin + d * GameState.TILE)
		if b != null:
			return b
	# A sliding boulder can be between tiles. If we are holding Q and it passes within
	# reach, grab it early instead of waiting for the slide to finish.
	var best = null
	var best_dist := GameState.TILE * 1.6
	for b in get_tree().get_nodes_in_group("boulder"):
		if not is_instance_valid(b) or not b.moving:
			continue
		var diff: Vector2 = b.global_position - origin
		var dist := diff.length()
		if dist > best_dist:
			continue
		var rel := (diff / GameState.TILE).round()
		if rel == Vector2.ZERO:
			continue
		if not GameState.grab_corners and rel.x != 0.0 and rel.y != 0.0:
			continue
		best = b
		best_dist = dist
	return best


func _release_grab() -> void:
	if grabbed_boulder != null and is_instance_valid(grabbed_boulder) \
			and grabbed_boulder.has_method("release_grab"):
		grabbed_boulder.release_grab()
	grabbed_boulder = null


# R: pivot the nearby/held boulder one quarter-turn around us, instantly.
# No animation, no damage, no stamina. The turn is only ever applied while we stand on a
# whole tile, because mid-step the rock is already being dragged into its next slot - and
# orbiting the tile we just left is what flipped the rock to the wrong side of us and lost
# it. A tap during a step is buffered and fires on the next tile boundary instead.
func _queue_rotate() -> void:
	if moving:
		rotate_wait = ROTATE_BUFFER
		return
	rotate_wait = 0.0
	_rotate_rock()


# Buffered R that has come due at a tile boundary. Silent: the retry loop in
# _physics_process announces the failure once, if it stays impossible.
func _flush_rotate() -> void:
	if rotate_wait <= 0.0 or moving or dead or GameState.any_wheel_open():
		return
	if _rotate_rock(false):
		rotate_wait = 0.0


func _rotate_rock(announce := true) -> bool:
	var b = _grabbed_boulder()
	if b == null:
		b = _find_grab_boulder(global_position)
	if b == null:
		if announce:
			GameState.popup("No rock in reach to rotate", global_position + Vector2(0, -20))
		return false
	if b.moving and not b.grabbed:
		# a pushed/thrown rock cannot be pivoted; the buffered press retries until it can
		if announce:
			GameState.popup("Wait for the rock to settle", global_position + Vector2(0, -20))
		return false
	if b.rotate_around(global_position, true):
		return true
	if announce:
		GameState.popup("No room to rotate the rock", global_position + Vector2(0, -20))
	return false


# Returns true if we actually moved.
func try_move(dir: Vector2, step_time: float) -> bool:
	var tile := GameState.TILE
	var target := global_position + dir * tile
	var target_tile := GameState.tile_of(target)
	_refresh_grab()

	# Deep water is impassable unless a floating Rock Jr. has bridged that tile.
	if GameState.is_water(target_tile) and not GameState.is_water_bridge(target_tile):
		if water_hint_cd <= 0.0:
			water_hint_cd = 1.2
			GameState.popup("Deep water - push the boulder or throw Rock Jr.", target)
		return false

	# who is in (or moving into) the target tile?
	var occ = GameState.occupant_at(target_tile, null)

	# bumping an enemy hurts
	if occ != null and occ.is_in_group("enemy"):
		hurt(1)
		return false

	# chests open when bumped
	var chest = GameState.node_at("chest", target)
	if chest != null and not chest.opened:
		chest.open()
		return false

	# the smuggler's counter opens the trade window when bumped
	var vendor = GameState.node_at("vendor", target)
	if vendor != null:
		if vendor_grace <= 0.0:
			vendor_grace = 0.6
			vendor.open_shop()
		return false

	# locked doors need the matching key
	var door = GameState.node_at("door", target)
	if door != null and door.needs_key and not door.opened:
		if not door.try_open():
			GameState.popup("Need a %s key" % door.key_id, door.global_position + Vector2(0, -18))
		return false

	# hidden locked doors are disguised as wall and only react to a smuggler key
	var secret_door = GameState.node_at("hidden_door", target)
	if secret_door != null and secret_door.needs_key and not secret_door.opened:
		if not secret_door.try_open():
			GameState.popup("Need a %s key" % secret_door.key_id,
				secret_door.global_position + Vector2(0, -18))
		return false

	GameState.step_time = step_time     # the boulder moves in sync with us

	var grabbed = _grabbed_boulder()
	var rel := Vector2.ZERO
	if grabbed != null:
		rel = ((grabbed.global_position - global_position) / tile).round()

	if grabbed != null:
		# GRAB: the boulder always moves exactly one tile with us, never a dial shot.
		if test_move(global_transform, dir * tile):
			return false                     # wall in front of us
		if dir == -rel:
			if not grabbed.pull_to(global_position):
				return false
		else:
			if not grabbed.can_drag(dir):
				return false                 # wall or tough enemy in front of the boulder
			if not grabbed.drag(dir):
				return false
	else:
		var boulder = occ if (occ != null and occ.is_in_group("boulder")) else null
		if boulder != null:
			if not boulder.push(dir):
				return false                 # boulder can't move, so neither can we
		elif test_move(global_transform, dir * tile):
			return false                     # wall

	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite and dir.x != 0.0:
		sprite.flip_h = dir.x < 0.0
		if carried_torch != null:
			carried_torch.position.x = -12.0 if sprite.flip_h else 12.0

	last_dir = dir
	step_target = target
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", target, step_time)
	tw.finished.connect(_on_step_done)
	return true


# SHIFT: kick the boulder away from you. Works while holding Q and while moving.
# Works from a whole side (up/down/left/right) or a corner tip. Diagonal kicks launch
# the boulder diagonally. +2 damage, flies 2 tiles at dial 1-2.
func _try_kick() -> bool:
	if dead or kick_cd > 0.0 or not GameState.can_afford_kick():
		return false
	var from_pos := step_target if moving else global_position
	# sides first, then the four corner tips
	var dirs := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP,
		Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]
	for d in dirs:
		var b = GameState.node_at("boulder", from_pos + d * GameState.TILE)
		if b != null and b.kick(d):
			GameState.spend_kick_stamina()
			kick_cd = KICK_COOLDOWN
			GameState.shake.emit(3.0)
			_kick_pose(d)
			return true
	return false


func _kick_pose(d: Vector2) -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	var tw := create_tween()
	tw.tween_property(sprite, "position", d * 8.0, 0.05)
	tw.tween_property(sprite, "position", Vector2.ZERO, 0.10)


func hurt(n: int = 1) -> void:
	if dead or invuln > 0.0:
		return
	# Per-room safety nets from relics / rings. The Grave Ward negates a hit outright;
	# the Second Wind turns the one fatal hit of the room into a 1 HP escape.
	if GameState.ward_charges > 0:
		invuln = INVULN_TIME * Settings.invuln_mult()
		GameState.consume_ward()
		GameState.shake.emit(4.0)
		return
	if GameState.hp - mini(n, GameState.MAX_PLAYER_HIT) <= 0 and GameState.consume_second_wind():
		invuln = INVULN_TIME * Settings.invuln_mult()
		GameState.shake.emit(7.0)
		return
	invuln = INVULN_TIME * Settings.invuln_mult()
	GameState.damage_player(n)
	GameState.shake.emit(5.0)
	if GameState.hp <= 0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	modulate = Color(1, 0.3, 0.3)
	GameState.shake.emit(10.0)
	GameState.spawn_blood(global_position, 26, 120.0, Color(0.9, 0.1, 0.12))
	if Settings.hardcore:
		GameState.hardcore_failed.emit()
		await get_tree().create_timer(1.8).timeout
		GameState.restart_hardcore_run()
		return
	await get_tree().create_timer(0.5).timeout
	GameState.restart_room()
