extends CharacterBody2D
# Scene: Enemy (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# Modes (Inspector):
#   PATROL  walks a line, turns at walls / boulder / other enemies
#   HUNTER  always knows where you are, takes the shortest path around walls (red)
#   AMBUSH  heads for where you are GOING: ambush_lead tiles ahead of your last move (purple)
#   GUARD   patrols until it SEES you (line of sight), then hunts for alert_time seconds (yellow)
# The boulder blocks all of them (no path = they wait) and blocks line of sight.
# The boulder kills them on contact. They get faster as the dial goes up.

enum Mode { PATROL, HUNTER, AMBUSH, GUARD }

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

@export var mode: Mode = Mode.PATROL
@export var direction := Vector2.RIGHT   # PATROL / GUARD idle walk: (1,0) (-1,0) (0,1) (0,-1)
@export var step_time := 0.32
@export var sight_tiles := 8             # GUARD
@export var alert_time := 5.0            # GUARD: seconds it keeps hunting after losing you
@export var ambush_lead := 3             # AMBUSH
@export var speeds_up_with_dial := true

var alive := true
var moving := false
var wait := 0.0
var alert := 0.0
var move_tween: Tween


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 3   # layer 4
	collision_mask = 1
	global_position = GameState.snap(global_position)
	direction = direction.round()
	match mode:
		Mode.HUNTER:
			modulate = Color(1.0, 0.45, 0.45)
		Mode.AMBUSH:
			modulate = Color(0.8, 0.5, 1.0)
		Mode.GUARD:
			modulate = Color(1.0, 0.85, 0.4)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	alert = maxf(alert - delta, 0.0)
	var p = GameState.node_at("player", global_position)
	if p != null:
		p.die()
	if moving:
		return
	wait -= delta
	if wait > 0.0:
		return
	var dir := _choose_dir()
	if dir == Vector2.ZERO:
		return
	_step(dir)


func _choose_dir() -> Vector2:
	var hunting := false
	match mode:
		Mode.HUNTER, Mode.AMBUSH:
			hunting = true
		Mode.GUARD:
			if _sees_player():
				alert = alert_time
			hunting = alert > 0.0

	if hunting:
		var d := _path_dir(_goal_tile())
		if d == Vector2.ZERO or not _can_step(d):
			wait = 0.15
			return Vector2.ZERO
		return d

	# idle patrol
	if not _can_step(direction):
		direction = -direction
		wait = 0.2
		return Vector2.ZERO
	return direction


func _can_step(d: Vector2) -> bool:
	var target := global_position + d * GameState.TILE
	if test_move(global_transform, d * GameState.TILE):
		return false
	if GameState.node_at("boulder", target) != null:
		return false
	if GameState.node_at("enemy", target) != null:
		return false
	return true


func _step(dir: Vector2) -> void:
	var t := step_time
	if speeds_up_with_dial:
		t = step_time / (1.0 + (GameState.dial - 1) * 0.12)   # dial 11 = 2.2x faster
	moving = true
	move_tween = create_tween()
	move_tween.tween_property(self, "global_position", global_position + dir * GameState.TILE, t)
	move_tween.finished.connect(func(): moving = false)


# ---------- smarts ----------

func _tile_of(pos: Vector2) -> Vector2i:
	return Vector2i((pos / GameState.TILE).floor())


func _solid(tile: Vector2i) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = Vector2(tile) * GameState.TILE + Vector2(GameState.TILE, GameState.TILE) / 2.0
	q.collision_mask = 1
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _goal_tile() -> Vector2i:
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return _tile_of(global_position)
	var goal := _tile_of(p.global_position)
	if mode == Mode.AMBUSH:
		var ahead := Vector2i(p.last_dir.round())
		for k in range(ambush_lead, 0, -1):
			var t := goal + ahead * k
			if GameState.GRID.has_point(t) and not _solid(t):
				return t
	return goal


# Breadth-first search over tiles. Walls and the boulder block. Returns the first step.
func _path_dir(goal: Vector2i) -> Vector2:
	var start := _tile_of(global_position)
	if start == goal:
		return Vector2.ZERO
	var boulder_tile := Vector2i(-99, -99)
	var b = get_tree().get_first_node_in_group("boulder")
	if b != null:
		boulder_tile = _tile_of(b.global_position)

	var came := {start: start}
	var queue := [start]
	var head := 0
	while head < queue.size() and not came.has(goal):
		var cur: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if came.has(nxt) or not GameState.GRID.has_point(nxt):
				continue
			if nxt == boulder_tile or _solid(nxt):
				continue
			came[nxt] = cur
			queue.append(nxt)

	if not came.has(goal):
		return Vector2.ZERO          # boulder or walls block every route
	var step: Vector2i = goal
	while came[step] != start:
		step = came[step]
	return Vector2(step - start)


func _sees_player() -> bool:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return false
	if global_position.distance_to(p.global_position) > sight_tiles * GameState.TILE:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, p.global_position, 1)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return false
	var b = get_tree().get_first_node_in_group("boulder")
	if b != null:
		var c := Geometry2D.get_closest_point_to_segment(
			b.global_position, global_position, p.global_position)
		if c.distance_to(b.global_position) < GameState.TILE * 0.45:
			return false             # boulder blocks line of sight
	return true


func die() -> void:
	if not alive:
		return
	alive = false
	remove_from_group("enemy")
	if move_tween:
		move_tween.kill()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.15)
	tw.finished.connect(queue_free)
