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
	Art.draw_soldier(self, Rect2(o + Vector2(-25.5, -52.0), Vector2(51, 66)),
		Color(0.78, 0.6, 1.0))

	if hp < max_hp:
		var w := 30.0
		draw_rect(Rect2(-w / 2.0, bar_y, w, 4.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, bar_y, w * float(hp) / float(max_hp), 4.0),
			Color(1.0, 0.3, 0.3))

	if winding:
		var pulse := 0.5 + 0.5 * sin(anim_t * 6.0)
		var beam_len := float(range_tiles + Settings.bishop_range_bonus()) * GameState.TILE
		draw_line(o, o + aim_dir * beam_len, Color(1.0, 0.05, 0.2, 0.18 * pulse), 9.0)
		draw_line(o, o + aim_dir * beam_len, Color(1.0, 0.1, 0.25, 0.7), 2.5)
		draw_arc(o, 24.0, anim_t * 2.0, anim_t * 2.0 + TAU * 0.7, 24,
			Color(1.0, 0.15, 0.3, 0.7), 2.0)
