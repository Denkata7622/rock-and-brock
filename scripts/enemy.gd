extends CharacterBody2D
# Scene: Enemy (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# MOVEMENT (mode):
#   PATROL  walks a line, turns at walls / boulder / other enemies
#   HUNTER  always knows where you are, shortest path around walls (red)
#   AMBUSH  heads for where you are GOING, ambush_lead tiles ahead (purple)
#   GUARD   patrols until it SEES you, then hunts for alert_time seconds (yellow)
#
# ATTACK (attack):
#   NONE    contact damage only
#   MELEE   short range: red zone appears on the tile next to it, hits after `telegraph` s
#   CHARGE  short/medium: lines up with you, red line, then dashes up to 8 tiles.
#           Hitting a wall stuns it; hitting the BOULDER hurts it and stuns it longer
#   SHOOT   long range: red aim line, then fires a bolt (the boulder blocks bolts)
#   MORTAR  long range: marks your tile, explodes after ~1s. Nothing blocks it, so MOVE
#
# Boulder damage scales with the dial. Hitting an enemy interrupts its attack.
# They get faster as the dial goes up.

enum Mode { PATROL, HUNTER, AMBUSH, GUARD }
enum Attack { NONE, MELEE, CHARGE, SHOOT, MORTAR }
enum State { IDLE, WINDUP, DASH }

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const BoltScript := preload("res://scripts/bolt.gd")
const BlastScript := preload("res://scripts/blast.gd")
const KeyPickupScript := preload("res://scripts/key_pickup.gd")

@export var mode: Mode = Mode.PATROL
@export var attack: Attack = Attack.NONE
@export var max_hp := 3
@export var direction := Vector2.RIGHT   # idle walk: (1,0) (-1,0) (0,1) (0,-1)
@export var step_time := 0.32
@export var contact_damage := 1
@export var sight_tiles := 8             # GUARD
@export var alert_time := 5.0            # GUARD
@export var ambush_lead := 3             # AMBUSH
@export var speeds_up_with_dial := true
@export_group("Attack")
@export var attack_range := 7            # tiles
@export var attack_cooldown := 2.5
@export var telegraph := 0.5
@export var attack_damage := 1
@export var stamina_on_kill := 0.25       # chance to restore some stamina on death
@export var drops_key := ""              # "", "gold", "red", "blue" or "green"

var hp := 1
var alive := true
var moving := false
var stuns := true                        # bosses turn this off
var wait := 0.0
var alert := 0.0
var stun := 0.0
var invuln := 0.0
var cooldown := 1.5
var state := State.IDLE
var attack_timer := 0.0
var attack_dir := Vector2.RIGHT
var dash_left := 0
var line_len := 0.0
var base_color := Color(1, 1, 1)
var bar_y := -24.0                       # health bar height (boss moves it up)
var move_tween: Tween


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 3   # layer 4
	collision_mask = 1
	global_position = GameState.snap(global_position)
	direction = direction.round()
	max_hp = maxi(1, roundi(float(max_hp) * Settings.enemy_hp_mult()))
	hp = max_hp
	GameState.claim_tile(_tile_of(global_position), self)
	match mode:
		Mode.HUNTER:
			base_color = Color(1.0, 0.45, 0.45)
		Mode.AMBUSH:
			base_color = Color(0.8, 0.5, 1.0)
		Mode.GUARD:
			base_color = Color(1.0, 0.85, 0.4)
	modulate = base_color


func _tick(_delta: float) -> void:
	pass   # boss.gd overrides this


func _physics_process(delta: float) -> void:
	if not alive:
		return
	# only the room the player is in is active (the camera shows one room at a time)
	var p = get_tree().get_first_node_in_group("player")
	var ppos: Vector2 = p.step_target if (p != null and p.moving) else (p.global_position if p != null else Vector2.ZERO)
	if p == null or p.dead or not GameState.same_room(global_position, ppos):
		return
	alert = maxf(alert - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)
	cooldown = maxf(cooldown - delta, 0.0)
	_tick(delta)

	var player_here = GameState.node_at("player", global_position)
	if player_here != null and contact_damage > 0:
		player_here.hurt(contact_damage + (1 if state == State.DASH else 0))

	if stun > 0.0:
		stun -= delta
		return
	if state == State.WINDUP:
		attack_timer -= delta
		if attack_timer <= 0.0:
			_execute_attack()
		return
	if state == State.DASH:
		if not moving:
			_dash_step()
		return
	if moving:
		return
	if attack != Attack.NONE and cooldown <= 0.0 and _try_start_attack():
		return

	wait -= delta
	if wait > 0.0:
		return
	var dir := _choose_dir()
	if dir == Vector2.ZERO:
		return
	_step(dir)


# ---------- health ----------

func would_die(dmg: int) -> bool:
	return alive and invuln <= 0.0 and hp <= dmg


func take_damage(n: int) -> void:
	if not alive or invuln > 0.0:
		return
	hp -= n
	invuln = 0.35
	if hp <= 0:
		die()
		return
	modulate = Color(3, 3, 3)
	create_tween().tween_property(self, "modulate", base_color, 0.2)
	if stuns:
		stun = maxf(stun, 0.3)
		state = State.IDLE            # a hit interrupts the attack
		cooldown = maxf(cooldown, 0.6)
	queue_redraw()


func die() -> void:
	if not alive:
		return
	alive = false
	remove_from_group("enemy")
	GameState.release_all(self)
	GameState.spawn_blood(global_position, 14, 90.0, Color(0.85, 0.08, 0.12))
	_drop_key()
	if move_tween:
		move_tween.kill()
	if randf() < stamina_on_kill:
		GameState.add_stamina(12.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.15)
	tw.finished.connect(queue_free)


func _drop_key() -> void:
	if drops_key.is_empty() or get_parent() == null:
		return
	var k := KeyPickupScript.new()
	k.key_id = drops_key
	get_parent().add_child(k)
	k.global_position = GameState.snap(global_position)


func _draw() -> void:
	if hp < max_hp:
		var w := 28.0
		draw_rect(Rect2(-w / 2.0, bar_y, w, 4.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, bar_y, w * float(hp) / float(max_hp), 4.0), Color(1.0, 0.3, 0.3))
	if state == State.WINDUP and (attack == Attack.CHARGE or attack == Attack.SHOOT):
		draw_line(Vector2.ZERO, attack_dir * line_len, Color(1.0, 0.3, 0.3, 0.7), 1.5)


# ---------- attacks ----------

func _cardinal(diff: Vector2) -> Vector2:
	if absf(diff.x) >= absf(diff.y):
		return Vector2(signf(diff.x), 0.0)
	return Vector2(0.0, signf(diff.y))


func _try_start_attack() -> bool:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return false
	var diff: Vector2 = p.global_position - global_position
	var dist := diff.length()
	var tile := float(GameState.TILE)

	match attack:
		Attack.MELEE:
			if dist > tile * 1.2:
				return false
			attack_dir = _cardinal(diff)
			_blast(global_position + attack_dir * tile, telegraph, 22.0, attack_damage, Color(1.0, 0.3, 0.3))
		Attack.CHARGE:
			if dist > attack_range * tile or dist < tile * 1.5:
				return false
			if absf(diff.x) > 10.0 and absf(diff.y) > 10.0:
				return false              # must be lined up
			if not _clear_line(p.global_position):
				return false
			attack_dir = _cardinal(diff)
			line_len = _ray_len(attack_dir, 8.0 * tile)
		Attack.SHOOT:
			if dist > attack_range * tile or not _clear_line(p.global_position):
				return false
			attack_dir = diff.normalized()
			line_len = _ray_len(attack_dir, attack_range * tile)
		Attack.MORTAR:
			if dist > attack_range * tile:
				return false
			_blast(GameState.snap(p.global_position), telegraph + 0.6, 40.0, attack_damage, Color(1.0, 0.6, 0.2))

	state = State.WINDUP
	attack_timer = telegraph * Settings.telegraph_mult()
	modulate = Color(1.0, 0.35, 0.35)
	queue_redraw()
	return true


func _execute_attack() -> void:
	modulate = base_color
	state = State.IDLE
	cooldown = attack_cooldown * Settings.cooldown_mult()
	queue_redraw()
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	match attack:
		Attack.SHOOT:
			_bolt((p.global_position - global_position).normalized(), 150.0)
		Attack.CHARGE:
			state = State.DASH
			dash_left = 8
			cooldown = 0.0                # real cooldown starts when the dash ends
		_:
			pass                          # MELEE / MORTAR: the blast is already placed


func _dash_step() -> void:
	var tile := GameState.TILE
	var from_tile := _tile_of(global_position)
	var to_tile := from_tile + Vector2i(attack_dir)
	if dash_left <= 0:
		_end_dash(0.8)
		return
	var occ = GameState.occupant_at(to_tile, self)
	if occ != null and occ.is_in_group("boulder"):
		_end_dash(1.6)
		take_damage(2)                    # smashed into the boulder
		return
	if occ != null or test_move(global_transform, attack_dir * tile):
		_end_dash(1.2)                    # slammed a wall / another enemy
		return
	dash_left -= 1
	moving = true
	GameState.claim_tile(to_tile, self)
	move_tween = create_tween()
	move_tween.tween_property(self, "global_position", global_position + attack_dir * tile, 0.05)
	move_tween.finished.connect(_finish_step.bind(from_tile))


func _end_dash(stun_time: float) -> void:
	state = State.IDLE
	stun = stun_time
	cooldown = attack_cooldown * Settings.cooldown_mult()
	modulate = base_color


func _blast(pos: Vector2, delay: float, radius: float, dmg: int, color: Color) -> void:
	var b := BlastScript.new()
	b.delay = delay
	b.radius = radius
	b.damage = dmg
	b.color = color
	get_parent().add_child(b)
	b.global_position = pos


func _bolt(dir: Vector2, speed: float) -> void:
	var b := BoltScript.new()
	b.dir = dir.normalized()
	b.speed = speed
	b.damage = attack_damage
	get_parent().add_child(b)
	b.global_position = global_position + b.dir * 20.0


# ---------- movement ----------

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
	if test_move(global_transform, d * GameState.TILE):
		return false
	# taken by another enemy or the boulder (standing there OR moving in)?
	return GameState.occupant_at(_tile_of(global_position) + Vector2i(d), self) == null


func _step(dir: Vector2) -> void:
	var from_tile := _tile_of(global_position)
	if not GameState.claim_tile(from_tile + Vector2i(dir), self):
		wait = 0.15                       # someone got there first
		return
	var t := step_time * Settings.enemy_step_mult()
	if speeds_up_with_dial:
		t = step_time * Settings.enemy_step_mult() / (1.0 + (GameState.dial - 1) * 0.12)   # dial 11 = 2.2x faster
	moving = true
	move_tween = create_tween()
	move_tween.tween_property(self, "global_position", global_position + dir * GameState.TILE, t)
	move_tween.finished.connect(_finish_step.bind(from_tile))


func _finish_step(from_tile: Vector2i) -> void:
	moving = false
	GameState.release_tile(from_tile, self)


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


func _ray_len(dir: Vector2, max_len: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * max_len, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return max_len
	return global_position.distance_to(hit["position"])


func _clear_line(pos: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, pos, 1)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return false
	var b = get_tree().get_first_node_in_group("boulder")
	if b != null:
		var c := Geometry2D.get_closest_point_to_segment(b.global_position, global_position, pos)
		if c.distance_to(b.global_position) < GameState.TILE * 0.45:
			return false             # boulder blocks the line
	return true


func _sees_player() -> bool:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return false
	if global_position.distance_to(p.global_position) > sight_tiles * GameState.TILE:
		return false
	return _clear_line(p.global_position)
