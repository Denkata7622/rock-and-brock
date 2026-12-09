extends CharacterBody2D
# Scene: Boulder (CharacterBody2D) > Sprite2D, CollisionShape2D (28x28)
#
# The dial is a real moveset: every odd number is a technique, every even number is the
# same technique with bonus damage.
#   1     PUSH       one tile
#   2     PUSH+      one tile, +2 damage
#   3     SLIDE      slide until it hits something
#   4     SLIDE+     slide, +3 damage
#   5     RICOCHET   slide and turn 90 degrees at walls, up to twice
#   6     RICOCHET+  ricochet, +4 damage
#   7     IMPACT     hurl the boulder in an arc; impact shockwave on landing
#   8     IMPACT+    stronger impact, +5 damage
#   9     BONE BREAKER  slide; surviving enemies are 20% slower for 3s
#   10    BONE BREAKER+  same, +10 damage
#   11    FORBIDDEN  all stamina + 5s exhausted; 50 damage; time stops for the wind-up
#                     and the boulder slides until it hits something
# KICK (Shift/E): fixed 2-tile burst, 3 damage, ignores dial; costs 18 stamina.
# The player can kick from a side or a corner tip, so diagonal kicks are possible.
#
# GRAB (hold Q) is the free option: dragging and pulling always move the rock one tile,
# always cost nothing, and always behave like dial 1, whatever the dial is set to.
# Holding Q also catches the rock MID-SLIDE (including ricochets): the slide is cancelled
# and it settles on the nearest tile so it can be dragged normally.
# Ctrl toggles Q between corners + sides (8-way) and sides only (4-way).
#
# The boulder CLAIMS the tile it stands on and the tile it moves into (GameState.tile_owner),
# so enemies can't walk through it and it always hits what it runs into.

const ChargeFXScript := preload("res://scripts/charge_fx.gd")
const ImpactRingScript := preload("res://scripts/impact_ring.gd")
const BoneBreakScript := preload("res://scripts/bone_break.gd")

const SLIDE_TIME := 0.06
const MAX_SLIDE := 40
const MAX_BOUNCES := 2
const SHOCK_RADIUS := 2.5   # in tiles
const THROW_TILES := 3
const KICK_DAMAGE := 3
const KICK_TILES := 2       # the power kick always launches two tiles
const BONE_SLOW := 0.8      # 20% slower
const BONE_SLOW_TIME := 3.0
const FORBIDDEN_DAMAGE := 50
const FORBIDDEN_CHARGE := 1.05
const FORBIDDEN_AFTER := 0.45

var moving := false
var grabbed := false
var interrupted := false
var active_tween: Tween


func _ready() -> void:
	add_to_group("boulder")
	collision_layer = 1 << 2   # layer 3
	collision_mask = 1         # walls only
	global_position = GameState.snap(global_position)
	GameState.claim_tile(GameState.tile_of(global_position), self)
	GameState.dial_changed.connect(_on_dial_changed)
	_on_dial_changed(GameState.dial)


func _exit_tree() -> void:
	# never leave the game frozen if the room is torn down mid-cinematic
	if GameState.cinematic:
		get_tree().paused = false
		GameState.end_cinematic()


func _on_dial_changed(value: int) -> void:
	# glow: white at 1, hot red at 11
	var t := float(value - 1) / 10.0
	modulate = Color(1, 1, 1).lerp(Color(1.0, 0.25, 0.15), t)


func _step_t() -> float:
	return GameState.step_time * 0.9


# ---------- Q grab attachment ----------

# Called by the player the instant Q is held near the rock. If the rock is mid-slide
# (including a ricochet), the slide is cancelled and the rock settles on the nearest
# tile so it can be dragged like a stationary rock.
func grab_attach() -> void:
	grabbed = true
	if moving:
		interrupted = true
		if active_tween != null and active_tween.is_valid():
			active_tween.kill()


func release_grab() -> void:
	grabbed = false


func _settle_interrupt() -> void:
	global_position = GameState.snap(global_position)
	GameState.release_all(self)
	GameState.claim_tile(GameState.tile_of(global_position), self)
	moving = false
	interrupted = false


# Waits for one slide step while polling for a mid-slide Q grab. Returns false if the
# slide was interrupted.
func _await_step(tw: Tween) -> bool:
	active_tween = tw
	while tw.is_running():
		await get_tree().process_frame
		if interrupted:
			tw.kill()
			active_tween = null
			return false
	active_tween = null
	return true


func _dmg(d: int) -> int:
	return GameState.dial_damage(d)


func _is_bone_breaker(d: int) -> bool:
	return d == 9 or d == 10


func _enemy_in(dir: Vector2):
	var o = GameState.occupant_at(GameState.tile_of(global_position) + Vector2i(dir), self)
	if o != null and o.is_in_group("enemy"):
		return o
	return null


# Called by the player. Returns true if the boulder moved (and the player may follow).
func push(dir: Vector2) -> bool:
	if moving or not GameState.can_afford_dial():
		return false
	var d := GameState.dial
	var dmg := _dmg(d)
	if d == GameState.MAX_DIAL:
		return _forbidden_push(dir)

	# IMPACT ignores the tile in front: it flies over enemies and low hazards.
	if d == 7 or d == 8:
		var target_tile := _throw_target_tile(dir)
		var will_move := target_tile != GameState.tile_of(global_position)
		if not GameState.spend_dial_stamina():
			return false
		_throw(dir, dmg, target_tile)
		return will_move

	if not _can_enter(dir, d >= 5, false, dmg):
		if _hit_enemy(dir, dmg, _is_bone_breaker(d)):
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
	interrupted = false
	for i in KICK_TILES:
		if interrupted:
			_settle_interrupt()
			return
		if not _can_enter(dir, false, false, KICK_DAMAGE):
			_hit_enemy(dir, KICK_DAMAGE)
			break
		_apply_entry(dir, false, false, KICK_DAMAGE)
		var from_tile := GameState.tile_of(global_position)
		GameState.claim_tile(from_tile + Vector2i(dir), self)
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, SLIDE_TIME)
		var completed := await _await_step(tw)
		if not completed:
			_settle_interrupt()
			return
		GameState.release_tile(from_tile, self)
	global_position = GameState.snap(global_position)
	moving = false
	interrupted = false


# Called by the player while holding Q and moving sideways. Free: grab moves the rock
# like dial 1 would, no matter what the dial is set to.
func can_drag(dir: Vector2) -> bool:
	if moving:
		return false
	if not _can_enter(dir, false, false, 1):
		_hit_enemy(dir, 1)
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


# Called by the Remote item: the dial move, exactly as if the player had pushed it.
# This includes stamina cost, slides, ricochets, impacts and the forbidden strike.
func remote_move(dir: Vector2) -> bool:
	var was_moving := moving
	var acted := push(dir)
	return acted or (not was_moving and moving)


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


func _slide(dir: Vector2) -> void:
	moving = true
	interrupted = false
	var d := GameState.dial            # dial is locked in for this whole move
	var dmg := _dmg(d)
	var slides := d >= 3
	var smashes := d >= 5
	var ricochets := d == 5 or d == 6
	var bone := _is_bone_breaker(d)
	var max_steps := MAX_SLIDE if slides else 1
	var bounces := 0
	var steps := 0

	while steps < max_steps:
		if interrupted:
			_settle_interrupt()
			return
		if not _can_enter(dir, smashes, false, dmg):
			var hit := _hit_enemy(dir, dmg, bone)
			if ricochets and not hit and bounces < MAX_BOUNCES:
				var new_dir = _bounce_dir(dir, smashes, dmg)
				if new_dir != Vector2.ZERO:
					dir = new_dir
					bounces += 1
					continue
			break
		_apply_entry(dir, smashes, false, dmg, bone)
		var from_tile := GameState.tile_of(global_position)
		GameState.claim_tile(from_tile + Vector2i(dir), self)
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, SLIDE_TIME)
		var completed := await _await_step(tw)
		if not completed:
			_settle_interrupt()
			return
		GameState.release_tile(from_tile, self)
		steps += 1

	global_position = GameState.snap(global_position)
	moving = false
	interrupted = false


# ---------- dial 7 / 8: airborne impact ----------

func _throw(dir: Vector2, dmg: int, target_tile: Vector2i) -> void:
	var from_tile := GameState.tile_of(global_position)
	var moving_tiles := target_tile != from_tile
	var target_pos := _tile_center(target_tile)
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	moving = true

	if moving_tiles:
		GameState.claim_tile(target_tile, self)

	# fly over enemies: turn off collision for the arc
	collision_layer = 0
	collision_mask = 0
	var move_tw := create_tween()
	move_tw.tween_property(self, "global_position", target_pos, 0.34) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if sprite != null:
		var base_pos := sprite.position
		var air_tw := create_tween()
		air_tw.tween_property(sprite, "position:y", base_pos.y - 26.0, 0.17) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		air_tw.tween_property(sprite, "position:y", base_pos.y, 0.17) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await move_tw.finished
	global_position = target_pos
	if moving_tiles:
		GameState.release_tile(from_tile, self)
	collision_layer = 1 << 2
	collision_mask = 1
	moving = false

	# the landing itself is the weapon
	_impact_ring(target_pos, 2.6, Color(1.0, 0.72, 0.3))
	var b = GameState.node_at("breakable", target_pos)
	if b != null:
		b.smash()
	_shockwave(dmg)


func _throw_target_tile(dir: Vector2) -> Vector2i:
	var current := GameState.tile_of(global_position)
	var best := current
	for i in range(1, THROW_TILES + 1):
		var tile := current + Vector2i(dir) * i
		var center := _tile_center(tile)
		if GameState.node_at("breakable", center) != null:
			# the impact shatters the cracked wall and the boulder lands in the gap
			return tile
		if _tile_solid(tile):
			break
		if GameState.node_at("player", center) != null:
			break
		# fly over enemies; the landing shockwave hits them
		var e = GameState.occupant_at(tile, self)
		if e != null and e.is_in_group("enemy"):
			continue
		best = tile
	return best


func _tile_center(tile: Vector2i) -> Vector2:
	return Vector2(tile) * GameState.TILE + Vector2(GameState.TILE, GameState.TILE) / 2.0


func _tile_solid(tile: Vector2i) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = _tile_center(tile)
	q.collision_mask = 1
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


# ---------- dial 9 / 10: bone breaker ----------

func _break_bones(e) -> void:
	if e == null or not is_instance_valid(e) or not e.alive:
		return
	e.apply_slow(BONE_SLOW, BONE_SLOW_TIME)
	var fx := BoneBreakScript.new()
	get_parent().add_child(fx)
	fx.global_position = e.global_position


# ---------- dial 11: forbidden technique ----------

func _forbidden_push(dir: Vector2) -> bool:
	# A wall directly in front is the only case that refuses to start. A tough enemy
	# still takes the hit, but the boulder won't move, so the player must not follow.
	var will_move := _can_enter(dir, true, true, FORBIDDEN_DAMAGE)
	if not will_move and _enemy_in(dir) == null:
		return false
	if not GameState.spend_dial_stamina():
		return false
	_forbidden_strike(dir)
	return will_move


func _forbidden_strike(dir: Vector2) -> void:
	moving = true
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	var sprite_scale := sprite.scale if sprite != null else Vector2.ONE

	GameState.begin_cinematic()
	get_tree().paused = true

	var fx := ChargeFXScript.new()
	fx.duration = FORBIDDEN_CHARGE
	add_child(fx)

	# wind-up: the boulder drinks the stopped time, swelling and shaking
	var charge := create_tween()
	charge.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	charge.set_parallel(true)
	if sprite != null:
		charge.tween_property(sprite, "scale", sprite_scale * 1.5, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		charge.tween_property(sprite, "rotation", 0.35, 0.16)
		charge.tween_property(sprite, "rotation", -0.35, 0.16).set_delay(0.16)
		charge.tween_property(sprite, "rotation", 0.0, 0.16).set_delay(0.32)
	charge.tween_property(self, "modulate", Color(2.6, 0.35, 0.2), 0.5)
	await get_tree().create_timer(FORBIDDEN_CHARGE, true).timeout

	# release: slide until something stops it. Enemies in the path are pulverised,
	# cracked walls shatter, and doors/levers are removed.
	var steps := 0
	var impact_pos := global_position + dir * GameState.TILE
	var hit_enemy := false
	while steps < MAX_SLIDE:
		if not _can_enter(dir, true, true, FORBIDDEN_DAMAGE):
			impact_pos = global_position + dir * GameState.TILE
			if _hit_enemy(dir, FORBIDDEN_DAMAGE):
				hit_enemy = true
			break
		var from_tile := GameState.tile_of(global_position)
		var target_tile := from_tile + Vector2i(dir)
		var target_pos := _tile_center(target_tile)
		_apply_entry(dir, true, true, FORBIDDEN_DAMAGE)
		GameState.claim_tile(target_tile, self)
		var lunge := create_tween()
		lunge.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		lunge.tween_property(self, "global_position", target_pos, 0.055) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		await lunge.finished
		GameState.release_tile(from_tile, self)
		impact_pos = target_pos
		steps += 1

	# impact
	GameState.shake.emit(14.0)
	if hit_enemy:
		GameState.spawn_blood(impact_pos, 22, 150.0, Color(1.0, 0.85, 0.6))
	_impact_ring(impact_pos, 4.5, Color(1.0, 0.18, 0.08))
	if fx != null and is_instance_valid(fx):
		fx.queue_free()

	var settle := create_tween()
	settle.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	settle.set_parallel(true)
	if sprite != null:
		settle.tween_property(sprite, "scale", sprite_scale, 0.22)
		settle.tween_property(sprite, "rotation", 0.0, 0.18)
	settle.tween_property(self, "modulate", Color(1, 1, 1), 0.3)
	await get_tree().create_timer(FORBIDDEN_AFTER, true).timeout

	get_tree().paused = false
	GameState.end_cinematic()
	_on_dial_changed(GameState.dial)
	moving = false


# ---------- collision helpers ----------

func _can_enter(dir: Vector2, smashes: bool, unstoppable: bool, dmg: int) -> bool:
	var target := global_position + dir * GameState.TILE
	if GameState.node_at("player", target) != null:
		return false
	var e = _enemy_in(dir)
	if e != null and not e.would_die(dmg):
		return false                   # tough enemy: blocks the boulder (and gets hit)
	if smashes and GameState.node_at("breakable", target) != null:
		return true
	if unstoppable and (GameState.node_at("door", target) != null
			or GameState.node_at("lever", target) != null):
		return true
	return not test_move(global_transform, dir * GameState.TILE)


func _hit_enemy(dir: Vector2, dmg: int, bone: bool = false) -> bool:
	var e = _enemy_in(dir)
	if e != null:
		e.take_damage(dmg)
		if bone:
			_break_bones(e)
		GameState.shake.emit(clampf(0.9 + float(dmg) * 0.22, 0.9, 9.5))
		return true
	return false


func _apply_entry(dir: Vector2, smashes: bool, unstoppable: bool, dmg: int,
		bone: bool = false) -> void:
	var target_tile := GameState.tile_of(global_position + dir * GameState.TILE)
	_apply_hit_at(target_tile, dmg, smashes, unstoppable, bone)


func _apply_hit_at(tile: Vector2i, dmg: int, smashes: bool = true,
		unstoppable: bool = true, bone: bool = false) -> void:
	var center := _tile_center(tile)
	var e = GameState.occupant_at(tile, self)
	if e != null and e.is_in_group("enemy"):
		e.take_damage(dmg)             # _can_enter already checked this kills it
		if bone:
			_break_bones(e)
		# Heavy dials should feel heavy, even when the rock simply rolls through.
		GameState.shake.emit(clampf(0.9 + float(dmg) * 0.22, 0.9, 9.5))
	if smashes:
		var b = GameState.node_at("breakable", center)
		if b != null:
			b.smash()
			GameState.shake.emit(2.5)
	if unstoppable:
		for g in ["door", "lever"]:
			var n = GameState.node_at(g, center)
			if n != null:
				n.queue_free()
				GameState.shake.emit(2.0)


func _bounce_dir(dir: Vector2, smashes: bool, dmg: int) -> Vector2:
	# try turning right, then left, then straight back
	var options := [dir.rotated(PI / 2).round(), dir.rotated(-PI / 2).round(), -dir]
	for o in options:
		if _can_enter(o, smashes, false, dmg):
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
	GameState.shake.emit(clampf(3.0 + float(dmg) * 0.14, 3.0, 8.0))


func _impact_ring(pos: Vector2, radius_tiles: float, color: Color) -> void:
	var fx := ImpactRingScript.new()
	fx.radius = GameState.TILE * radius_tiles
	fx.color = color
	get_parent().add_child(fx)
	fx.global_position = pos
