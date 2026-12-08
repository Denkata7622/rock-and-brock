extends "res://scripts/enemy.gd"
# Scene: Boss (CharacterBody2D) > Sprite2D (scale it up ~2x), CollisionShape2D (28x28)
# Put this script on the root INSTEAD of enemy.gd. Logically it fills one tile.
#
# Hunts you with pathfinding. Three phases (by hp):
#   1  bolt fan (3)
#   2  below 66%: alternates fan (5) and mortar volley (3)
#   3  below 33%: bolt ring, mortar volley (5), wide fan (7); moves faster
# Each phase change: 1.2s invulnerable + a shockwave around the boss. Step away!
# Boulder damage is capped at damage_cap, so dial 11 is not an instant kill.
# Dies -> restores stamina. Put a "Require Clear" exit behind it.

@export var boss_name := "THE FURNACE"
@export var boss_hp := 24
@export var damage_cap := 4
@export var visual_size := 64.0   # sprite is drawn this many pixels wide; hitbox stays 1 tile

var phase := 1
var attack_clock := 2.5
var attack_count := 0
var busy := false


func _ready() -> void:
	scale = Vector2.ONE            # NEVER scale the root: it would scale the hitbox too
	bar_y = -visual_size / 2.0 - 8.0
	max_hp = boss_hp
	mode = Mode.HUNTER
	attack = Attack.NONE
	contact_damage = 2
	stuns = false
	super._ready()
	attack_clock = 2.5 * Settings.cooldown_mult()
	base_color = Color(1.0, 0.6, 0.3)
	modulate = base_color
	_apply_visuals()
	GameState.boss_changed.emit(hp, max_hp, boss_name)


func _apply_visuals() -> void:
	var s := get_node_or_null("Sprite2D") as Sprite2D
	if s and s.texture:
		s.scale = Vector2.ONE * (visual_size / float(s.texture.get_width()))
	for c in get_children():
		if c is CollisionShape2D:
			c.scale = Vector2.ONE
			if c.shape is RectangleShape2D:
				var rs := (c.shape as RectangleShape2D).duplicate() as RectangleShape2D
				rs.size = Vector2(28, 28)
				c.shape = rs


func would_die(dmg: int) -> bool:
	return alive and invuln <= 0.0 and hp <= mini(dmg, damage_cap)


func take_damage(n: int) -> void:
	if not alive or invuln > 0.0:
		return
	super.take_damage(mini(n, damage_cap))
	if alive:
		GameState.boss_changed.emit(hp, max_hp, boss_name)
		_check_phase()


func die() -> void:
	if not alive:
		return
	GameState.boss_changed.emit(0, 0, "")
	GameState.add_stamina(60.0)
	GameState.shake.emit(10.0)
	GameState.spawn_blood(global_position, 60, 170.0, Color(1.0, 0.12, 0.08))
	super.die()


func _check_phase() -> void:
	var frac := float(hp) / float(max_hp)
	var np := 1
	if frac <= 0.33:
		np = 3
	elif frac <= 0.66:
		np = 2
	if np > phase:
		phase = np
		invuln = 1.2
		step_time *= 0.8
		attack_clock = 1.5 * Settings.cooldown_mult()
		GameState.shake.emit(5.0)
		_blast(global_position, 0.6, 80.0, 1, Color(1.0, 0.2, 0.2))


func _tick(delta: float) -> void:
	if busy or not alive:
		return
	attack_clock -= delta
	if attack_clock > 0.0:
		return
	attack_clock = [2.4, 1.9, 1.4][phase - 1] * Settings.cooldown_mult()
	attack_count += 1
	busy = true
	modulate = Color(1.0, 0.3, 0.3)       # telegraph
	var t := create_tween()
	t.tween_interval(0.5 * Settings.telegraph_mult())
	t.tween_callback(_do_attack)


func _do_attack() -> void:
	busy = false
	if not alive:
		return
	modulate = base_color
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var aim: Vector2 = (p.global_position - global_position).normalized()
	match phase:
		1:
			_fan(aim, 3, 0.4)
		2:
			if attack_count % 2 == 0:
				_fan(aim, 5, 0.35)
			else:
				_mortars(p, 3)
		_:
			match attack_count % 3:
				0:
					_ring(10)
				1:
					_mortars(p, 5)
				2:
					_fan(aim, 7, 0.3)


func _fan(aim: Vector2, n: int, spread: float) -> void:
	for i in n:
		var angle := (i - (n - 1) / 2.0) * spread
		_bolt(aim.rotated(angle), 130.0 + phase * 20.0)


func _ring(n: int) -> void:
	var off := randf() * 0.5
	for i in n:
		_bolt(Vector2.RIGHT.rotated(TAU * i / n + off), 120.0)


func _mortars(p, n: int) -> void:
	for i in n:
		var offset := Vector2.ZERO
		if i > 0:
			offset = Vector2(randi_range(-3, 3), randi_range(-3, 3)) * GameState.TILE
		_blast(GameState.snap(p.global_position + offset), 1.0 + i * 0.15, 40.0, 1, Color(1.0, 0.6, 0.2))
