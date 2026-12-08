extends Node2D
# Area attack with a warning circle that fills up, then explodes.
# NOT blocked by anything, not even the boulder: you have to MOVE.
# Created in code, no scene needed.

var delay := 0.9
var radius := 40.0
var damage := 1
var color := Color(1.0, 0.5, 0.2)

var t := 0.0
var done := false


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if not done and t >= delay:
		_explode()


func _draw() -> void:
	if done:
		draw_circle(Vector2.ZERO, radius, Color(color, 0.8))
		return
	var f := clampf(t / maxf(delay, 0.01), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(color, 0.12 + 0.25 * f))
	draw_arc(Vector2.ZERO, radius * f, 0.0, TAU, 28, color, 2.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(color, 0.6), 1.0)


func _explode() -> void:
	done = true
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead and GameState.same_room(global_position, p.global_position) \
			and p.global_position.distance_to(global_position) <= radius:
		p.hurt(damage)
	GameState.shake.emit(1.5)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.finished.connect(queue_free)
