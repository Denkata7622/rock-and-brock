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
# Normal enemies are melee-only: the old SHOOT and MORTAR attacks were removed.
# Bishops, turrets and the boss keep their special ranged patterns.
#
# Boulder damage scales with the dial. Hitting an enemy interrupts its attack.
# The bone-breaker dials apply a 20% movement slow for 3s (a pale fracture mark).
# Elite enemies use the same script with `elite = true`: bigger sprite, gold aura,
# always-visible health bar and a much larger HP pool. They are melee-only too.
# Enemy movement speed is static otherwise: the dial never speeds enemies up.
#
# SPRITES: the Orc strips in assets/art/enemies/orc/ (built by tools/build_enemy_art.py)
# are played on the scene's Sprite2D: idle, walk, attack01/attack02, hurt and death.
# The sprite is mirrored for left/right movement and stays on the tile's ground line.

enum Mode { PATROL, HUNTER, AMBUSH, GUARD }
enum Attack { NONE, MELEE, CHARGE }
enum State { IDLE, WINDUP, DASH }

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const BoltScript := preload("res://scripts/bolt.gd")
const BlastScript := preload("res://scripts/blast.gd")
const KeyPickupScript := preload("res://scripts/key_pickup.gd")
const LootPickupScript := preload("res://scripts/loot_pickup.gd")

# Orc animation strips built by tools/build_enemy_art.py. Each frame is a cell
# from a single horizontal strip (Sprite2D hframes), so the script only has to
# swap the texture and step sprite.frame.
const ENEMY_ART_DIR := "res://assets/art/enemies/orc/"
const ENEMY_ANIMS := {
	"idle": {"file": "orc_idle.png", "frames": 6, "fps": 6.0, "loop": true},
	"walk": {"file": "orc_walk.png", "frames": 8, "fps": 10.0, "loop": true},
	"attack01": {"file": "orc_attack01.png", "frames": 6, "fps": 12.0, "loop": false},
	"attack02": {"file": "orc_attack02.png", "frames": 6, "fps": 10.0, "loop": false},
	"hurt": {"file": "orc_hurt.png", "frames": 4, "fps": 12.0, "loop": false},
	"death": {"file": "orc_death.png", "frames": 4, "fps": 8.0, "loop": false},
}
# Geometry shared with tools/build_enemy_art.py (all measurements are in the
# generated 80x70 cell, which already includes the 2x pixel scale).
const ART_CELL_H := 70.0
const ART_FEET_Y := 50.0
const ART_GROUND_Y := 14.0      # bottom of the 28x28 collision box

@export var mode: Mode = Mode.PATROL
@export var attack: Attack = Attack.NONE
@export var max_hp := 3
@export var direction := Vector2.RIGHT   # idle walk: (1,0) (-1,0) (0,1) (0,-1)
@export var step_time := 0.32
@export var contact_damage := 1
@export var sight_tiles := 8             # GUARD
@export var alert_time := 5.0            # GUARD
@export var ambush_lead := 3             # AMBUSH
@export_group("Attack")
@export var attack_range := 7            # tiles
@export var attack_cooldown := 2.5
@export var telegraph := 0.5
@export var attack_damage := 1
@export var stamina_on_kill := 0.25       # chance to restore some stamina on death
@export var drops_key := ""              # "", "gold", "red", "blue" or "green"
@export var xp_reward := 0                # 0 = derive from max HP / elite / attack
@export var elite := false               # tougher melee brute with a big HP pool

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
var slow_time := 0.0                     # bone breaker debuff: 0.8 = 20% slower
var slow_mult := 1.0
var sprite: Sprite2D
var art_loaded := false
var anim := "idle"
var anim_time := 0.0
var anim_frames := 1
var anim_fps := 6.0
var anim_loop := true
var anim_done := false
var walk_grace := 0.0
var _anim_textures := {}


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 3   # layer 4
	collision_mask = 1
	global_position = GameState.snap(global_position)
	direction = direction.round()
	if elite:
		add_to_group("elite")
		max_hp = maxi(max_hp, 10)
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
	_setup_sprite()
	if art_loaded:
		# The placeholder icon was flat green, so the old archetype tints were very
		# strong. Soften them on the detailed pixel art: the hue still marks the
		# archetype, but the orc keeps enough brightness to read in the dark rooms.
		base_color = base_color.lerp(Color.WHITE, 0.3)
	if elite:
		base_color = base_color.lerp(Color(1.0, 0.78, 0.32), 0.65)
		bar_y = -32.0
		stamina_on_kill = maxf(stamina_on_kill, 0.45)
		if sprite != null:
			if art_loaded:
				_fit_sprite_scale(1.3)
			else:
				sprite.scale *= 1.35
				sprite.position.y = -3.0
	modulate = base_color


# ---------- sprite animation ----------

func _setup_sprite() -> void:
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	var idle_tex := _anim_texture("idle")
	if idle_tex == null:
		return                  # keep the scene's placeholder texture
	art_loaded = true
	_play_anim("idle", true)
	_fit_sprite_scale(1.0)
	_face(direction)


func _anim_texture(name: String) -> Texture2D:
	if _anim_textures.has(name):
		return _anim_textures[name]
	var tex: Texture2D = null
	if ENEMY_ANIMS.has(name):
		var path := ENEMY_ART_DIR + str(ENEMY_ANIMS[name]["file"])
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
	_anim_textures[name] = tex
	return tex


func _play_anim(name: String, restart := false) -> void:
	if not art_loaded or sprite == null:
		return
	if name == anim and not restart:
		return
	var cfg: Dictionary = ENEMY_ANIMS.get(name, ENEMY_ANIMS["idle"])
	var tex := _anim_texture(name)
	if tex == null:
		if name != "idle":
			_play_anim("idle", true)
		return
	anim = name
	anim_time = 0.0
	anim_frames = int(cfg["frames"])
	anim_fps = float(cfg["fps"])
	anim_loop = bool(cfg["loop"])
	anim_done = false
	sprite.texture = tex
	sprite.hframes = anim_frames
	sprite.vframes = 1
	sprite.frame = 0


func _default_anim() -> String:
	return "walk" if moving else "idle"


func _animate(delta: float) -> void:
	if not art_loaded or sprite == null:
		return
	anim_time += delta
	var step := int(anim_time * anim_fps)
	if anim_loop:
		sprite.frame = step % anim_frames
		return
	if step >= anim_frames:
		sprite.frame = anim_frames - 1
		if not anim_done:
			anim_done = true
			if anim == "hurt":
				_play_anim(_default_anim())
	else:
		sprite.frame = step


func _face(dir: Vector2) -> void:
	if not art_loaded or sprite == null:
		return
	if absf(dir.x) > 0.01:
		sprite.flip_h = dir.x < 0.0


func _fit_sprite_scale(k: float) -> void:
	if sprite == null:
		return
	sprite.scale = Vector2.ONE * k
	if art_loaded:
		# Keep the orc's feet on the ground line when the visual size changes.
		sprite.position.y = ART_GROUND_Y - (ART_FEET_Y - ART_CELL_H * 0.5) * k


func _fit_sprite_width(width: float) -> void:
	if sprite == null or sprite.texture == null:
		return
	var frame_w := sprite.texture.get_width() / float(maxi(sprite.hframes, 1))
	_fit_sprite_scale(width / frame_w)


func _tick(_delta: float) -> void:
	pass   # boss.gd overrides this


func _physics_process(delta: float) -> void:
	if not alive:
		_animate(delta)          # let the death animation finish after removal
		return
	_animate(delta)
	walk_grace = maxf(walk_grace - delta, 0.0)
	if walk_grace <= 0.0 and not moving and anim == "walk" and state == State.IDLE:
		_play_anim("idle")
	# only the room the player is in is active (the camera shows one room at a time)
	var p = get_tree().get_first_node_in_group("player")
	var ppos: Vector2 = p.step_target if (p != null and p.moving) else (p.global_position if p != null else Vector2.ZERO)
	if p == null or p.dead or not GameState.same_room(global_position, ppos):
		return
	var was_alerted := alert > 0.0
	alert = maxf(alert - delta, 0.0)
	if mode == Mode.GUARD and was_alerted != (alert > 0.0):
		queue_redraw()
	invuln = maxf(invuln - delta, 0.0)
	cooldown = maxf(cooldown - delta, 0.0)
	if slow_time > 0.0:
		slow_time = maxf(slow_time - delta, 0.0)
		if slow_time <= 0.0:
			slow_mult = 1.0
		queue_redraw()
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
	_play_anim("hurt", true)
	if stuns:
		stun = maxf(stun, 0.3)
		state = State.IDLE            # a hit interrupts the attack
		cooldown = maxf(cooldown, 0.6)
	queue_redraw()


# Bone breaker: 20% slower movement for a few seconds. Bosses can be slowed too.
func apply_slow(mult: float, duration: float) -> void:
	if not alive:
		return
	slow_mult = minf(slow_mult, clampf(mult, 0.1, 1.0))
	slow_time = maxf(slow_time, duration)
	queue_redraw()


func die() -> void:
	if not alive:
		return
	alive = false
	remove_from_group("enemy")
	GameState.release_all(self)
	GameState.spawn_blood(global_position, 14, 90.0, Color(0.85, 0.08, 0.12))
	GameState.add_xp(_xp_value())
	_drop_key()
	_drop_loot()
	GameState.notify_enemy_killed()
	if move_tween:
		move_tween.kill()
	if randf() < stamina_on_kill:
		GameState.add_stamina(12.0)
	if art_loaded:
		_play_anim("death", true)
		var tw := create_tween()
		tw.tween_interval(0.55)            # four death frames at 8 fps
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.finished.connect(queue_free)
	else:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ZERO, 0.15)
		tw.finished.connect(queue_free)


func _xp_value() -> int:
	if xp_reward > 0:
		return xp_reward
	var value := 5 + max_hp
	if elite:
		value += 10
	if attack == Attack.CHARGE:
		value += 2
	return value


func _drop_loot() -> void:
	if get_parent() == null:
		return
	var coin_amount := randi_range(1, 3)
	if elite:
		coin_amount += randi_range(4, 7)
	if attack == Attack.CHARGE:
		coin_amount += 1
	_spawn_loot("coins", coin_amount)
	var chance := 0.9 if elite else 0.45
	if randf() < chance:
		var pool := ["scrap", "scrap", "bone_charm", "bandage", "flask"]
		if elite or randf() < 0.18:
			pool.append("relic_shard")
		_spawn_loot(pool[randi() % pool.size()], 1)
	if elite and randf() < 0.35:
		_spawn_loot("relic_shard", 1)


func _spawn_loot(kind: String, amount: int) -> void:
	var loot := LootPickupScript.new()
	loot.kind = kind
	loot.amount = amount
	get_parent().add_child(loot)
	loot.global_position = GameState.snap(global_position)


func _drop_key() -> void:
	if drops_key.is_empty() or get_parent() == null:
		return
	var k := KeyPickupScript.new()
	k.key_id = drops_key
	get_parent().add_child(k)
	k.global_position = GameState.snap(global_position)


func _draw() -> void:
	if not alive:
		return
	if mode == Mode.GUARD and alert > 0.0:
		# "!" tell: this guard has spotted you (a lit torch makes that happen much sooner)
		draw_string(ThemeDB.fallback_font, Vector2(-2, bar_y - 6), "!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.86, 0.3, 0.95))
	if elite:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 28,
			Color(1.0, 0.72, 0.22, 0.28 + pulse * 0.18), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(-13, bar_y - 4), "ELITE",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.8, 0.35, 0.95))
	if hp < max_hp or elite:
		var w := 32.0 if elite else 28.0
		draw_rect(Rect2(-w / 2.0, bar_y, w, 4.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, bar_y, w * float(hp) / float(max_hp), 4.0),
			Color(1.0, 0.55, 0.15) if elite else Color(1.0, 0.3, 0.3))
	if slow_time > 0.0:
		# broken bones: a pale fracture mark that lingers for the debuff
		var c := Color(0.95, 0.92, 0.78, 0.95)
		draw_line(Vector2(-5, -18), Vector2(-1, -15), c, 2.0)
		draw_line(Vector2(-1, -15), Vector2(2, -19), c, 2.0)
		draw_line(Vector2(2, -19), Vector2(5, -15), c, 2.0)
		draw_arc(Vector2(0, -16), 8.0, 0.0, TAU, 16, Color(c, 0.5), 1.0)
	if state == State.WINDUP and attack == Attack.CHARGE:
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
		_:
			return false                  # normal enemies have no ranged attack

	state = State.WINDUP
	attack_timer = telegraph * Settings.telegraph_mult()
	modulate = Color(1.0, 0.35, 0.35)
	_face(attack_dir)
	_play_anim("attack01" if attack == Attack.MELEE else "attack02", true)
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
		Attack.CHARGE:
			state = State.DASH
			dash_left = 8
			cooldown = 0.0                # real cooldown starts when the dash ends
		_:
			_play_anim("idle")            # MELEE: the blast is already placed


func _dash_step() -> void:
	var tile := GameState.TILE
	var from_tile := _tile_of(global_position)
	var to_tile := from_tile + Vector2i(attack_dir)
	if dash_left <= 0:
		_end_dash(0.8)
		return
	if to_tile == _player_tile():
		# The charge connects, but stops on the border instead of overlapping.
		var p = get_tree().get_first_node_in_group("player")
		if p != null and not p.dead:
			p.hurt(1)
		_end_dash(0.8)
		return
	if GameState.is_water(to_tile):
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
	_face(attack_dir)
	move_tween = create_tween()
	var dash_time := 0.05 if slow_time <= 0.0 else 0.05 / slow_mult
	move_tween.tween_property(self, "global_position", global_position + attack_dir * tile, dash_time)
	move_tween.finished.connect(_finish_step.bind(from_tile))


func _end_dash(stun_time: float) -> void:
	state = State.IDLE
	stun = stun_time
	cooldown = attack_cooldown * Settings.cooldown_mult()
	modulate = base_color
	_play_anim("idle")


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
				if alert <= 0.0:
					queue_redraw()
				alert = alert_time
			hunting = alert > 0.0

	if hunting:
		var d := _path_dir(_goal_tile())
		if d == Vector2.ZERO:
			wait = 0.15
			return Vector2.ZERO
		# Never step into the player's tile. Instead, basic contact enemies bump the
		# player from the neighbouring tile; this keeps the one-tile grid readable.
		if _tile_of(global_position) + Vector2i(d) == _player_tile():
			_bump_player()
			wait = 0.3
			return Vector2.ZERO
		if not _can_step(d):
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
	var target := _tile_of(global_position) + Vector2i(d)
	if target == _player_tile() or GameState.is_water(target):
		return false
	if test_move(global_transform, d * GameState.TILE):
		return false
	# taken by another enemy or the boulder (standing there OR moving in)?
	return GameState.occupant_at(target, self) == null


func _player_tile() -> Vector2i:
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return Vector2i(-999, -999)
	return _tile_of(p.step_target if p.moving else p.global_position)


func _bump_player() -> void:
	# Contact-only enemies deal their single point of damage from the adjacent tile
	# instead of standing inside the player.
	if attack != Attack.NONE or contact_damage <= 0:
		return
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead:
		p.hurt(1)


func _step(dir: Vector2) -> void:
	var from_tile := _tile_of(global_position)
	if not GameState.claim_tile(from_tile + Vector2i(dir), self):
		wait = 0.15                       # someone got there first
		return
	var t := step_time * Settings.enemy_step_mult()
	if slow_time > 0.0:
		t /= slow_mult
	moving = true
	_face(dir)
	_play_anim("walk")
	move_tween = create_tween()
	move_tween.tween_property(self, "global_position", global_position + dir * GameState.TILE, t)
	move_tween.finished.connect(_finish_step.bind(from_tile))


func _finish_step(from_tile: Vector2i) -> void:
	moving = false
	GameState.release_tile(from_tile, self)
	if alive and state == State.IDLE:
		# Keep the walk cycle running between consecutive tiles; if the enemy
		# stops for a moment, _physics_process drops back to idle.
		walk_grace = 0.12


# ---------- smarts ----------

func _tile_of(pos: Vector2) -> Vector2i:
	return Vector2i((pos / GameState.TILE).floor())


func _solid(tile: Vector2i) -> bool:
	if GameState.is_water(tile):
		return true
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
	# A lit carried torch is a beacon: guards notice the player from much farther.
	var sight_px := float(sight_tiles) * GameState.TILE * GameState.torch_sight_mult()
	if global_position.distance_to(p.global_position) > sight_px:
		return false
	return _clear_line(p.global_position)
