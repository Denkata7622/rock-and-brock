extends Area2D
# Scene: Exit (Area2D) > Sprite2D, CollisionShape2D (24x24)
# The exit ONLY opens when every enemy in the level is dead. `require_clear` stays for
# older scenes, but GameState.next_level() enforces room clear as a hard rule as well.
# Standing on a sealed exit gives a live "enemies left" hint.

@export var require_clear := true

var done := false
var hint_cd := 0.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1   # player
	global_position = GameState.snap(global_position)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if done:
		return
	hint_cd = maxf(hint_cd - delta, 0.0)
	var remaining := GameState.enemies_remaining()
	if require_clear and remaining > 0:
		if hint_cd <= 0.0 and _player_standing():
			hint_cd = 1.4
			GameState.popup("Exit sealed - %d enem%s left" % [
				remaining, "y" if remaining == 1 else "ies"],
				global_position + Vector2(0, -20))
		return
	# The room just became clear while the player was already standing on the exit.
	if _player_standing():
		_try_advance()


func _draw() -> void:
	# A warm portal behind the pack's open stone arch. The exit is a way out, not a
	# wall, so it gets a soft beacon even when it is sealed.
	var pulse := 0.5 + 0.5 * sin(_t * 3.2)
	var col := Color(1.0, 0.42, 0.12, 0.10 + 0.06 * pulse)
	draw_circle(Vector2.ZERO, 22.0 + pulse * 3.0, col)
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 24, Color(1.0, 0.72, 0.35, 0.18), 1.5)


func _on_body_entered(body: Node) -> void:
	if done or not body.is_in_group("player"):
		return
	_try_advance()


func _player_standing() -> bool:
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			return true
	return false


func _try_advance() -> void:
	if done:
		return
	var remaining := GameState.enemies_remaining()
	if require_clear and remaining > 0:
		return
	if GameState.next_level():
		done = true
