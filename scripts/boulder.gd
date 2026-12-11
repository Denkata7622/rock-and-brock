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
# A kick also smashes cracked/breakable walls, which keeps masonry rooms solvable even
# if the player enters with a low dial.
#
# GRAB (hold Q) is the free option: dragging and pulling always move the rock one tile,
# always cost nothing, and always behave like dial 1, whatever the dial is set to.
# Holding Q also catches the rock MID-SLIDE (including ricochets): the slide is cancelled
# and it settles on the nearest tile so it can be dragged normally.
# Ctrl toggles Q between corners + sides (8-way) and sides only (4-way).
#
# ROTATE (R) is a free quarter-turn around the player. It only ever runs while the player
# stands on a whole tile, always orbits that tile, and keeps the rock on a slot the player
# can actually grab. If neither side is free the rock stays put.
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
var _last_tile := Vector2i(-999, -999)
var _last_dir := Vector2.ZERO
var _move_to_tile := Vector2i(-999, -999)   # tile the current drag/pull/slide is entering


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
	# Catching a sliding rock should not leave it nose-to-nose with the player (or,
	# worse, rounded onto the player's own tile). If the slide was closing on the
	# player, settle one tile back along the slide so the rock lands in the hands
	# from behind instead of stopping in front of them.
	var settle_tile := GameState.tile_of(global_position)
	var p = get_tree().get_first_node_in_group("player")
	if p != null:
		var p_now: Vector2i = GameState.tile_of(p.global_position)
		var p_next: Vector2i = GameState.tile_of(p.step_target) if p.moving else p_now
		var ahead := _player_ahead(settle_tile, p_now) or _player_ahead(settle_tile, p_next)
		if settle_tile == p_now or settle_tile == p_next or ahead:
			var back := _last_tile
			if back.x < -100:
				back = GameState.tile_of(global_position - _last_dir * GameState.TILE)
			if back != p_now and back != p_next and not _tile_solid(back) \
					and GameState.occupant_at(back, self) == null:
				settle_tile = back
			elif settle_tile == p_now or settle_tile == p_next:
				# last resort: pick any free neighbour that is not a player tile
				for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var t: Vector2i = GameState.tile_of(global_position + d * GameState.TILE)
					if t != p_now and t != p_next and not _tile_solid(t) \
							and GameState.occupant_at(t, self) == null:
						settle_tile = t
						break
	global_position = _tile_center(settle_tile)
	GameState.release_all(self)
	GameState.claim_tile(settle_tile, self)
	moving = false
	interrupted = false


func _player_ahead(rock_tile: Vector2i, player_tile: Vector2i) -> bool:
	# True when the player is the next tile in the direction the rock is travelling.
	var dir := _last_dir
	if dir == Vector2.ZERO:
		dir = Vector2(rock_tile - _last_tile)
	if dir == Vector2.ZERO:
		return false
	var step: Vector2i = Vector2i(dir.round())
	return rock_tile + step == player_tile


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
	return maxi(1, roundi(float(GameState.dial_damage(d)) * GameState.damage_mult()))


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

	# A low dial cannot crack masonry. Point the player at the kick instead of leaving
	# them pushing a wall that will never move.
	if d < 5:
		var wall = GameState.node_at("breakable", global_position + dir * GameState.TILE)
		if wall != null and not wall.is_in_group("pot"):
			GameState.popup("Cracked wall - power kick (Shift/E) or dial 5+",
				global_position + dir * GameState.TILE)
			return false
	if not _can_enter(dir, d >= 5, false, dmg):
		if _hit_enemy(dir, dmg, _is_bone_breaker(d)):
			GameState.spend_dial_stamina()
		return false
	if not GameState.spend_dial_stamina():
		return false
	_slide(dir)
	return true


# Called by the player on Shift/E. Fixed-strength burst: always 2 tiles, base 3 damage
# plus any relic/ring kick bonus, and it does not trigger the dial's slide/ricochet.
# A power kick also cracks breakable walls, so a room that needs masonry broken can never
# soft-lock a player who arrived with a low dial.
func kick(dir: Vector2) -> bool:
	if moving or not GameState.can_afford_kick():
		return false
	var dmg := _kick_damage()
	if not _can_enter(dir, true, false, dmg):
		return _hit_enemy(dir, dmg)
	_kick_slide(dir)
	return true


func _kick_damage() -> int:
	return KICK_DAMAGE + GameState.kick_damage_bonus()


func _kick_slide(dir: Vector2) -> void:
	moving = true
	interrupted = false
	for i in KICK_TILES:
		if interrupted:
			_settle_interrupt()
			return
		if not _can_enter(dir, true, false, _kick_damage()):
			_hit_enemy(dir, _kick_damage())
			break
		_apply_entry(dir, true, false, _kick_damage())
		var from_tile := GameState.tile_of(global_position)
		_last_tile = from_tile
		_last_dir = dir
		_move_to_tile = from_tile + Vector2i(dir)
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
	_last_tile = from_tile
	_last_dir = dir
	_move_to_tile = from_tile + Vector2i(dir)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + dir * GameState.TILE, _step_t())
	tw.finished.connect(_finish_move.bind(from_tile))
	active_tween = tw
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
	_last_tile = from_tile
	_last_dir = (pos - global_position).normalized()
	_move_to_tile = GameState.tile_of(pos)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", pos, _step_t())
	tw.finished.connect(_finish_move.bind(from_tile))
	active_tween = tw
	return true


func _finish_move(from_tile: Vector2i) -> void:
	moving = false
	active_tween = null
	_move_to_tile = Vector2i(-999, -999)
	GameState.release_tile(from_tile, self)


# Called when a grab drag/pull tween is still in flight for a frame or two after the
# player's step ended. Cancels that tween and parks the rock on the tile it was already
# entering - never back on the tile it came from, which is how a rotation used to leave
# the rock stranded behind the player. Returns false (rock untouched) if that tile is
# not free to stand on, so the rotation can be retried once the rock settles.
func _settle_for_rotation(player_tile: Vector2i) -> bool:
	if interrupted:
		return false
	var dest := _move_to_tile
	if dest.x < -100:
		return false
	if dest == GameState.tile_of(global_position):
		return false
	var rel := Vector2(dest - player_tile)
	if rel == Vector2.ZERO or absf(rel.x) > 1.0 or absf(rel.y) > 1.0:
		return false
	var p = get_tree().get_first_node_in_group("player")
	if p != null:
		# never park the rock on the player, or on the tile they are walking into
		if dest == GameState.tile_of(p.global_position):
			return false
		if p.moving and dest == GameState.tile_of(p.step_target):
			return false
	if _station_blocked(dest):
		return false
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
	active_tween = null
	GameState.release_all(self)
	global_position = _tile_center(dest)
	GameState.claim_tile(dest, self)
	moving = false
	interrupted = false
	return true


# True when the boulder's body would overlap a wall, water, or another occupant at that
# tile. Uses the real collision shape instead of a center point probe, so a rotation can
# never park the rock half-inside a wall corner.
func _station_blocked(tile: Vector2i) -> bool:
	if GameState.is_water(tile) and not GameState.is_water_bridge(tile):
		return true
	if GameState.occupant_at(tile, self) != null:
		return true
	var center := _tile_center(tile)
	if GameState.node_at("player", center) != null:
		return true
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null or shape.shape == null:
		return _tile_solid(tile)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape.shape
	q.transform = Transform2D(0.0, center)
	q.collision_mask = 1
	var ignore_body: Array[RID] = [get_rid()]
	q.exclude = ignore_body
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


# R: pivot the rock one quarter-turn around the player, instantly. This is a pure
# repositioning move (no damage, no stamina, no animation). It makes it possible to
# line the rock up with a plate or a sliding lane that you cannot push it into directly.
#
# The rock always orbits the tile the player is actually standing on. Orbiting the stale
# tile the player just left is what used to flip the rock to the opposite side of them
# (and drag it out of grab range) when R was tapped while running. The turn is also
# all-or-nothing: if neither side is free the rock does not move at all, so a tap can
# never fling it somewhere unexpected.
func rotate_around(player_pos: Vector2, clockwise: bool = true) -> bool:
	if interrupted:
		return false

	var p = get_tree().get_first_node_in_group("player")
	var player_tile := GameState.tile_of(player_pos)
	if p != null:
		# the player's own tile always wins over the position we were handed
		player_tile = GameState.tile_of(p.global_position)

	if moving:
		# A grabbed rock may still be finishing its drag step. A thrown or plain sliding
		# rock cannot be pivoted at all - the caller retries once it settles.
		if not grabbed or not _settle_for_rotation(player_tile):
			return false

	var my_tile := GameState.tile_of(global_position)
	var rel := Vector2(my_tile - player_tile)
	if rel == Vector2.ZERO or absf(rel.x) > 1.0 or absf(rel.y) > 1.0:
		return false
	if not GameState.grab_corners and rel.x != 0.0 and rel.y != 0.0:
		return false

	var p_next := player_tile
	if p != null and p.moving:
		p_next = GameState.tile_of(p.step_target)
	var order := [1, -1] if clockwise else [-1, 1]
	for turn in order:
		var new_rel := rel.rotated(PI / 2.0 * float(turn)).round()
		var target := player_tile + Vector2i(new_rel)
		if target == my_tile or target == player_tile or target == p_next:
			continue
		# Keeping the rock within reach is the whole point of the move: in sides-only
		# grab mode a diagonal slot would drop it out of the player's hands.
		if not GameState.grab_corners and new_rel.x != 0.0 and new_rel.y != 0.0:
			continue
		if _station_blocked(target):
			continue
		GameState.release_all(self)
		global_position = _tile_center(target)
		GameState.claim_tile(target, self)
		var sprite := get_node_or_null("Sprite2D") as Sprite2D
		if sprite != null:
			sprite.rotation = wrapf(sprite.rotation + PI / 2.0 * float(turn), -PI, PI)
		return true
	return false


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
		_last_tile = from_tile
		_last_dir = dir
		_move_to_tile = from_tile + Vector2i(dir)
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
	var dmg := _forbidden_damage()
	var will_move := _can_enter(dir, true, true, dmg)
	if not will_move and _enemy_in(dir) == null:
		return false
	if not GameState.spend_dial_stamina():
		return false
	_forbidden_strike(dir, dmg)
	return will_move


func _forbidden_damage() -> int:
	# The forbidden strike is already the boss-deleting opener; damage buffs do not
	# multiply it, so the 60 HP final boss still has to be finished.
	return FORBIDDEN_DAMAGE


func _forbidden_strike(dir: Vector2, dmg: int) -> void:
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
		if not _can_enter(dir, true, true, dmg):
			impact_pos = global_position + dir * GameState.TILE
			if _hit_enemy(dir, dmg):
				hit_enemy = true
			break
		var from_tile := GameState.tile_of(global_position)
		var target_tile := from_tile + Vector2i(dir)
		var target_pos := _tile_center(target_tile)
		_last_tile = from_tile
		_last_dir = dir
		_apply_entry(dir, true, true, dmg)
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
	var breakable = GameState.node_at("breakable", target)
	if breakable != null and (smashes or breakable.is_in_group("pot")):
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
	var breakable = GameState.node_at("breakable", center)
	if breakable != null and (smashes or breakable.is_in_group("pot")):
		breakable.smash()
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
	for b in get_tree().get_nodes_in_group("pot"):
		if b.global_position.distance_to(global_position) <= r:
			b.smash()
	GameState.shake.emit(clampf(3.0 + float(dmg) * 0.14, 3.0, 8.0))


func _impact_ring(pos: Vector2, radius_tiles: float, color: Color) -> void:
	var fx := ImpactRingScript.new()
	fx.radius = GameState.TILE * radius_tiles
	fx.color = color
	get_parent().add_child(fx)
	fx.global_position = pos
