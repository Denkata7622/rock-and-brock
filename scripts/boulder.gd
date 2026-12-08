extends CharacterBody2D
# Scene: Boulder (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# Damage to enemies scales steeply with the dial (see GameState.DIAL_DAMAGE). An enemy
# that survives the hit blocks the boulder, so tough enemies take several hits.
#   1-2   one tile per push (hold Q to grab at any dial)            dmg 1-2
#   3-4   slides until it hits something                            dmg 3-5
#   5-6   slides, smashes breakable walls                           dmg 7-9
#   7-8   like 5-6 + ricochet: turns 90 degrees at a wall (max 2)   dmg 12-15
#   9-10  shockwave when it stops (dial damage in 2.5 tiles, flips levers)   dmg 18-21
#   11    unstoppable: also destroys doors and levers               dmg 23
# KICK (Shift/E): fixed 2-tile burst, 3 damage, ignores dial; costs 18 stamina.
#
# GRAB (hold Q) is the free option: dragging and pulling always move the rock one tile,
# always cost nothing, and always behave like dial 1, whatever the dial is set to.
# The dial is only paid for when you PUSH with it.
#
# The boulder CLAIMS the tile it stands on and the tile it moves into (GameState.tile_owner),
# so enemies can't walk through it and it always hits what it runs into.

const SLIDE_TIME := 0.06
const MAX_SLIDE := 40
const MAX_BOUNCES := 2
const SHOCK_RADIUS := 2.5   # in tiles
const KICK_DAMAGE := 3
const KICK_TILES := 2       # the power kick always launches two tiles

var moving := false


func _ready() -> void:
	add_to_group("boulder")
	collision_layer = 1 << 2   # layer 3
	collision_mask = 1         # walls only
	global_position = GameState.snap(global_position)
	GameState.claim_tile(GameState.tile_of(global_position), self)
	GameState.dial_changed.connect(_on_dial_changed)
	_on_dial_changed(GameState.dial)


func _on_dial_changed(value: int) -> void:
	# glow: white at 1, hot red at 11
	var t := float(value - 1) / 10.0
	modulate = Color(1, 1, 1).lerp(Color(1.0, 0.25, 0.15), t)


func _step_t() -> float:
	return GameState.step_time * 0.9


func _dmg(d: int) -> int:
	return GameState.dial_damage(d)


func _enemy_in(dir: Vector2):
	var o = GameState.occupant_at(GameState.tile_of(global_position) + Vector2i(dir), self)
	if o != null and o.is_in_group("enemy"):
		return o
	return null


# Called by the player. Returns true if the boulder moved or hit something.
func push(dir: Vector2) -> bool:
	if moving or not GameState.can_afford_dial():
		return false
	var d := GameState.dial
	var dmg := _dmg(d)
	if not _can_enter(dir, d >= 5, d == 11, dmg):
		if _hit_enemy(dir, dmg):
			GameState.spend_dial_stamina()
		return false
	if not GameState.spend_dial_stamina():
		return false
	_slide(dir)
	return true


# Called by the player on Shift/E. Fixed-strength burst: always 2 tiles, 3 damage,
# and it does not trigger the dial's slide/ricochet/shockwave abilities.
func kick(dir: Vector2) -> bool:
	if moving or not GameState.can_afford_kick():
		return false
	if not _can_enter(dir, false, false, KICK_DAMAGE):
		return _hit_enemy(dir, KICK_DAMAGE)
	_kick_slide(dir)
	return true


func _kick_slide(dir: Vector2) -> void:
	moving = true
	for i in KICK_TILES:
		if not _can_enter(dir, false, false, KICK_DAMAGE):
			_hit_enemy(dir, KICK_DAMAGE)
			break
		_apply_entry(dir, false, false, KICK_DAMAGE)
		var from_tile := GameState.tile_of(global_position)
		GameState.claim_tile(from_tile + Vector2i(dir), self)
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, SLIDE_TIME)
		await tw.finished
		GameState.release_tile(from_tile, self)
	global_position = GameState.snap(global_position)
	moving = false


# Called by the player while holding Q and moving sideways. Free: grab moves the rock
# like dial 1 would, no matter what the dial is set to.
func can_drag(dir: Vector2) -> bool:
	if moving:
		return false
	if not _can_enter(dir, false, false, 1):
		if _hit_enemy(dir, 1):
			GameState.shake.emit(1.0)
		return false
	return true


func drag(dir: Vector2) -> bool:
	_apply_entry(dir, false, false, 1)   # crush only what a single tile can kill
	var from_tile := GameState.tile_of(global_position)
	GameState.claim_tile(from_tile + Vector2i(dir), self)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, _step_t())
	tw.finished.connect(_finish_move.bind(from_tile))
	return true


# Called by the Remote item: moves exactly one tile, regardless of dial slide rules.
func remote_move(dir: Vector2) -> bool:
	if moving:
		return false
	if not can_drag(dir):
		return false
	if not drag(dir):
		return false
	GameState.shake.emit(1.2)
	return true


# Called by the player while holding Q and walking directly away. Free, like the drag.
func pull_to(pos: Vector2) -> bool:
	if moving:
		return false
	var from_tile := GameState.tile_of(global_position)
	GameState.claim_tile(GameState.tile_of(pos), self)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", pos, _step_t())
	tw.finished.connect(_finish_move.bind(from_tile))
	return true


func _finish_move(from_tile: Vector2i) -> void:
	moving = false
	GameState.release_tile(from_tile, self)


func _slide(dir: Vector2, bonus: int = 0, kick_tiles: int = 0) -> void:
	moving = true
	var d := GameState.dial            # dial is locked in for this whole move
	var dmg := _dmg(d) + bonus
	var slides := d >= 3
	var smashes := d >= 5
	var ricochets := d == 7 or d == 8
	var unstoppable := d == 11
	var fast := slides or kick_tiles > 0
	var max_steps := MAX_SLIDE if slides else maxi(kick_tiles, 1)
	var bounces := 0
	var steps := 0

	while steps < max_steps:
		if not _can_enter(dir, smashes, unstoppable, dmg):
			_hit_enemy(dir, dmg)
			if ricochets and bounces < MAX_BOUNCES:
				var new_dir = _bounce_dir(dir, smashes, unstoppable, dmg)
				if new_dir != Vector2.ZERO:
					dir = new_dir
					bounces += 1
					continue
			break
		_apply_entry(dir, smashes, unstoppable, dmg)
		var from_tile := GameState.tile_of(global_position)
		GameState.claim_tile(from_tile + Vector2i(dir), self)
		var tw := create_tween()
		var t := SLIDE_TIME if fast else _step_t()
		tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, t)
		await tw.finished
		GameState.release_tile(from_tile, self)
		steps += 1

	global_position = GameState.snap(global_position)
	moving = false
	if d >= 9:
		_shockwave(dmg)


func _can_enter(dir: Vector2, smashes: bool, unstoppable: bool, dmg: int) -> bool:
	var target := global_position + dir * GameState.TILE
	if GameState.node_at("player", target) != null:
		return false
	var e = _enemy_in(dir)
	if e != null and not e.would_die(dmg):
		return false                   # tough enemy: blocks the boulder (and gets hit)
	if smashes and GameState.node_at("breakable", target) != null:
		return true
	if unstoppable and GameState.node_at("door", target) != null:
		return true
	return not test_move(global_transform, dir * GameState.TILE)


func _hit_enemy(dir: Vector2, dmg: int) -> bool:
	var e = _enemy_in(dir)
	if e != null:
		e.take_damage(dmg)
		GameState.shake.emit(1.5)
		return true
	return false


func _apply_entry(dir: Vector2, smashes: bool, unstoppable: bool, dmg: int) -> void:
	var target := global_position + dir * GameState.TILE
	var e = _enemy_in(dir)
	if e != null:
		e.take_damage(dmg)             # _can_enter already checked this kills it
	if smashes:
		var b = GameState.node_at("breakable", target)
		if b != null:
			b.smash()
	if unstoppable:
		for g in ["door", "lever"]:
			var n = GameState.node_at(g, target)
			if n != null:
				n.queue_free()


func _bounce_dir(dir: Vector2, smashes: bool, unstoppable: bool, dmg: int) -> Vector2:
	# try turning right, then left, then straight back
	var options := [dir.rotated(PI / 2).round(), dir.rotated(-PI / 2).round(), -dir]
	for o in options:
		if _can_enter(o, smashes, unstoppable, dmg):
			return o
	return Vector2.ZERO


func _shockwave(dmg: int) -> void:
	var r := GameState.TILE * SHOCK_RADIUS
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(global_position) <= r:
			e.take_damage(dmg)
	for l in get_tree().get_nodes_in_group("lever"):
		if l.global_position.distance_to(global_position) <= r:
			l.trigger()
	GameState.shake.emit(4.0)
