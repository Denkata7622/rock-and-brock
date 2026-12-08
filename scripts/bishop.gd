extends "res://scripts/enemy.gd"
# The Bishop: a tall, hooded sniper. It is stationary and only ever damages the player
# along a clear diagonal. The boulder blocks the shot; Rock Jr. can parry it.

@export var range_tiles := 10
@export var snipe_cooldown := 2.6
@export var snipe_telegraph := 0.7

var attack_clock := 2.0
var winding := false
var windup := 0.0
var aim_dir := Vector2.ZERO
var anim_t := 0.0


func _ready() -> void:
	attack = Attack.NONE
	contact_damage = 0          # no touch damage: only the diagonal shot hurts
	attack_damage = 2
	bar_y = -38.0
	super._ready()
	base_color = Color(1, 1, 1)
	modulate = base_color
	queue_redraw()


func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()


func _choose_dir() -> Vector2:
	return Vector2.ZERO


func _tick(delta: float) -> void:
	if not alive:
		return
	if stun > 0.0:
		winding = false
		modulate = base_color
		return
	if winding:
		windup -= delta
		if windup <= 0.0:
			_fire_snipe()
		return
	attack_clock -= delta
	if attack_clock > 0.0:
		return
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var diff: Vector2 = p.global_position - global_position
	if absf(absf(diff.x) - absf(diff.y)) > GameState.TILE * 0.3:
		return
	var max_range := float(range_tiles + Settings.bishop_range_bonus()) * GameState.TILE
	if diff.length() > max_range:
		return
	if not _clear_line(p.global_position):
		return
	aim_dir = Vector2(signf(diff.x), signf(diff.y)).normalized()
	winding = true
	windup = snipe_telegraph * Settings.telegraph_mult()
	modulate = Color(1.0, 0.4, 1.0)
	queue_redraw()


func _fire_snipe() -> void:
	winding = false
	modulate = base_color
	_bolt(aim_dir, 220.0)
	GameState.shake.emit(2.0)
	attack_clock = snipe_cooldown * Settings.cooldown_mult()
	queue_redraw()


func _draw() -> void:
	var o := Vector2(0, sin(anim_t * 2.2) * 2.0)
	var pulse := 0.5 + 0.5 * sin(anim_t * 6.0)

	# shadow aura and tendrils
	draw_circle(o + Vector2(0, 14), 20.0 + sin(anim_t * 3.0) * 2.0,
		Color(0.12, 0.0, 0.2, 0.25 + pulse * 0.08))
	for i in 4:
		var x := -12.0 + i * 8.0
		var sway := sin(anim_t * 2.5 + i) * 3.0
		draw_line(o + Vector2(x, 10), o + Vector2(x + sway, 20),
			Color(0.08, 0.0, 0.14, 0.8), 2.0)

	# tattered robe
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-13, 15), o + Vector2(-9, -3), o + Vector2(-5, -9),
		o + Vector2(5, -9), o + Vector2(9, -3), o + Vector2(13, 15),
		o + Vector2(7, 12), o + Vector2(4, 17), o + Vector2(0, 12),
		o + Vector2(-4, 17), o + Vector2(-7, 12),
	]), Color(0.08, 0.04, 0.12))
	# inner robe highlight
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-7, 13), o + Vector2(-5, -2), o + Vector2(5, -2), o + Vector2(7, 13),
	]), Color(0.16, 0.08, 0.24))

	# sleeves / claws
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-13, -2), o + Vector2(-16, 8), o + Vector2(-10, 6),
	]), Color(0.1, 0.05, 0.15))
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(13, -2), o + Vector2(16, 8), o + Vector2(10, 6),
	]), Color(0.1, 0.05, 0.15))
	draw_line(o + Vector2(-13, 5), o + Vector2(-17, 9), Color(0.75, 0.7, 0.72), 2.0)
	draw_line(o + Vector2(13, 5), o + Vector2(17, 9), Color(0.75, 0.7, 0.72), 2.0)

	# hood
	draw_circle(o + Vector2(0, -12), 11.0, Color(0.06, 0.03, 0.1))
	# mask
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-6, -16), o + Vector2(0, -10), o + Vector2(6, -16),
		o + Vector2(4, -7), o + Vector2(0, -4), o + Vector2(-4, -7),
	]), Color(0.82, 0.78, 0.76))
	# eyes
	var eye_glow := 0.45 + pulse * 0.35
	draw_circle(o + Vector2(-2.5, -12), 2.8, Color(1.0, 0.1, 0.2, eye_glow * 0.35))
	draw_circle(o + Vector2(2.5, -12), 2.8, Color(1.0, 0.1, 0.2, eye_glow * 0.35))
	draw_circle(o + Vector2(-2.5, -12), 1.2, Color(1.0, 0.15, 0.2))
	draw_circle(o + Vector2(2.5, -12), 1.2, Color(1.0, 0.15, 0.2))
	# mouth slit
	draw_line(o + Vector2(-3, -7), o + Vector2(3, -7), Color(0.2, 0.05, 0.08), 1.0)

	# jagged crown / halo
	var crown := PackedVector2Array([
		o + Vector2(-11, -20), o + Vector2(-8, -30), o + Vector2(-4, -22),
		o + Vector2(0, -34), o + Vector2(4, -22), o + Vector2(8, -30),
		o + Vector2(11, -20),
	])
	draw_polyline(crown, Color(0.55, 0.45, 0.25), 2.0)
	draw_arc(o + Vector2(0, -24), 16.0 + pulse * 1.5, 0.0, TAU, 24,
		Color(0.9, 0.1, 0.2, 0.18 + pulse * 0.12), 1.5)

	if hp < max_hp:
		var w := 30.0
		draw_rect(Rect2(-w / 2.0, bar_y, w, 4.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, bar_y, w * float(hp) / float(max_hp), 4.0),
			Color(1.0, 0.3, 0.3))

	if winding:
		var beam_len := float(range_tiles + Settings.bishop_range_bonus()) * GameState.TILE
		var glow := 0.5 + pulse * 0.5
		draw_line(o, o + aim_dir * beam_len, Color(1.0, 0.05, 0.2, 0.18 * glow), 9.0)
		draw_line(o, o + aim_dir * beam_len, Color(1.0, 0.1, 0.25, 0.7), 2.5)
		draw_arc(Vector2.ZERO, 24.0, anim_t * 2.0, anim_t * 2.0 + TAU * 0.7, 24,
			Color(1.0, 0.15, 0.3, 0.7), 2.0)
