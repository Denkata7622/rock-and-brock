extends StaticBody2D
# Scene: Turret (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
#
# FIXED     fires in `direction` every `interval` seconds.
# TRACKING  watches for you (line of sight, range_tiles). Shows a red aim line for
#           `telegraph` seconds, locks aim 0.2s before firing, and aims lead_tiles
#           AHEAD of where you are walking. Keep moving or hide behind the boulder.
# Bolts stop at walls and at the boulder. Fire rate is static: the dial never speeds turrets up.

enum Mode { FIXED, TRACKING }

const BoltScript := preload("res://scripts/bolt.gd")

@export var mode: Mode = Mode.FIXED
@export var direction := Vector2.RIGHT   # FIXED only
@export var interval := 2.0
@export var start_delay := 0.0           # offset turrets so they don't fire in sync
@export var telegraph := 0.6             # TRACKING: warning time
@export var lead_tiles := 1.0            # TRACKING: how far ahead of you it aims
@export var range_tiles := 10
@export var damage := 1
@export var bolt_speed := 150.0

var timer := 0.0
var charging := false
var aim := Vector2.RIGHT
var aim_len := 0.0


func _ready() -> void:
	add_to_group("turret")
	global_position = GameState.snap(global_position)
	direction = direction.round()
	timer = start_delay


func _physics_process(delta: float) -> void:
	var p = get_tree().get_first_node_in_group("player")
	var ppos: Vector2 = p.step_target if (p != null and p.moving) else (p.global_position if p != null else Vector2.ZERO)
	if p == null or p.dead or not GameState.same_room(global_position, ppos):
		# Leaving the room (or dying) mid-telegraph must not leave the aim line lit and
		# the turret stuck red forever.
		_clear_charge()
		return
	timer -= delta

	if mode == Mode.FIXED:
		if timer <= 0.0:
			timer = _cooldown()
			_fire(direction)
		return

	if charging:
		if timer > 0.2 and p != null:
			aim = _aim_at(p)             # aim keeps tracking until 0.2s before the shot
			aim_len = _ray_len(aim)
		queue_redraw()
		if timer <= 0.0:
			charging = false
			modulate = Color(1, 1, 1)
			_fire(aim)
			timer = _cooldown()
			queue_redraw()
		return

	if timer > 0.0 or p == null or p.dead:
		return
	if _can_see(p.global_position):
		charging = true
		timer = telegraph * Settings.telegraph_mult()
		aim = _aim_at(p)
		aim_len = _ray_len(aim)
		modulate = Color(1.0, 0.5, 0.5)


func _draw() -> void:
	if charging:
		draw_line(Vector2.ZERO, aim * aim_len, Color(1.0, 0.3, 0.3, 0.7), 1.5)


func _cooldown() -> float:
	return interval * Settings.cooldown_mult()


func _clear_charge() -> void:
	if not charging:
		return
	charging = false
	modulate = Color(1, 1, 1)
	if timer <= 0.0:
		timer = _cooldown()
	queue_redraw()


func _aim_at(p) -> Vector2:
	# Lead the step the player is actually taking. A stationary player has no heading -
	# using p.last_dir here made every tracking turret fire one tile in front of a player
	# standing still, which looked like it was aiming at the tile in front of them.
	var target: Vector2 = p.global_position
	if p.moving:
		var step: Vector2 = p.step_target - p.global_position
		if step.length_squared() > 0.001:
			target += step.normalized() * GameState.TILE * lead_tiles
	return (target - global_position).normalized()


func _vision_reach() -> float:
	# Torchlight exposes the player to tracking turrets just like it does to guards.
	return float(range_tiles) * GameState.TILE * GameState.torch_sight_mult()


func _ray_len(dir: Vector2) -> float:
	var reach := _vision_reach()
	var far := global_position + dir * reach
	var q := PhysicsRayQueryParameters2D.create(global_position, far, 1)
	q.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return reach
	return global_position.distance_to(hit["position"])


func _can_see(pos: Vector2) -> bool:
	if global_position.distance_to(pos) > _vision_reach():
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, pos, 1)
	q.exclude = [get_rid()]
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return false
	var b = get_tree().get_first_node_in_group("boulder")
	if b != null:
		var c := Geometry2D.get_closest_point_to_segment(b.global_position, global_position, pos)
		if c.distance_to(b.global_position) < GameState.TILE * 0.45:
			return false             # boulder blocks line of sight
	return true


func _fire(dir: Vector2) -> void:
	var b := BoltScript.new()
	b.dir = dir.normalized()
	b.speed = bolt_speed
	b.damage = damage
	get_parent().add_child(b)
	b.global_position = global_position + b.dir * 26.0
