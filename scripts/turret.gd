extends StaticBody2D
# Scene: Turret (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
#
# FIXED     fires in `direction` every `interval` seconds.
# TRACKING  watches for you (line of sight, range_tiles). Shows a red aim line for
#           `telegraph` seconds, locks aim 0.2s before firing, and aims lead_tiles
#           AHEAD of where you are walking. Keep moving or hide behind the boulder.
# Bolts stop at walls and at the boulder. Everything fires faster as the dial goes up.

enum Mode { FIXED, TRACKING }

@export var mode: Mode = Mode.FIXED
@export var direction := Vector2.RIGHT   # FIXED only
@export var interval := 2.0
@export var start_delay := 0.0           # offset turrets so they don't fire in sync
@export var telegraph := 0.6             # TRACKING: warning time
@export var lead_tiles := 1.0            # TRACKING: how far ahead of you it aims
@export var range_tiles := 10

var timer := 0.0
var charging := false
var aim := Vector2.RIGHT
var aim_len := 0.0


class Bolt extends Node2D:
	var dir := Vector2.RIGHT
	var speed := 150.0
	var life := 4.0

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.8, 0.2))

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		var to := global_position + dir * speed * delta
		var q := PhysicsRayQueryParameters2D.create(global_position, to, 1)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			queue_free()
			return
		if GameState.node_at("boulder", to) != null:
			queue_free()
			return
		var p = get_tree().get_first_node_in_group("player")
		if p != null and not p.dead and p.global_position.distance_to(to) < 12.0:
			p.die()
			queue_free()
			return
		global_position = to


func _ready() -> void:
	add_to_group("turret")
	global_position = GameState.snap(global_position)
	direction = direction.round()
	timer = start_delay


func _physics_process(delta: float) -> void:
	timer -= delta

	if mode == Mode.FIXED:
		if timer <= 0.0:
			timer = _cooldown()
			_fire(direction)
		return

	var p = get_tree().get_first_node_in_group("player")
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
		timer = telegraph
		aim = _aim_at(p)
		aim_len = _ray_len(aim)
		modulate = Color(1.0, 0.5, 0.5)


func _draw() -> void:
	if charging:
		draw_line(Vector2.ZERO, aim * aim_len, Color(1.0, 0.3, 0.3, 0.7), 1.5)


func _cooldown() -> float:
	return interval / (1.0 + (GameState.dial - 1) * 0.1)


func _aim_at(p) -> Vector2:
	var target = p.global_position + p.last_dir * GameState.TILE * lead_tiles
	return (target - global_position).normalized()


func _ray_len(dir: Vector2) -> float:
	var far := global_position + dir * range_tiles * GameState.TILE
	var q := PhysicsRayQueryParameters2D.create(global_position, far, 1)
	q.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return float(range_tiles * GameState.TILE)
	return global_position.distance_to(hit["position"])


func _can_see(pos: Vector2) -> bool:
	if global_position.distance_to(pos) > range_tiles * GameState.TILE:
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
	var bolt := Bolt.new()
	bolt.dir = dir.normalized()
	get_parent().add_child(bolt)
	bolt.global_position = global_position + bolt.dir * 26.0
