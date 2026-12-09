extends Node2D
# Fiery wind-up ring for the forbidden technique. Runs while the SceneTree is paused
# so the charge reads clearly during the time-stop.

var duration := 1.0
var color := Color(1.0, 0.18, 0.06)
var t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 25
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t >= duration:
		queue_free()


func _draw() -> void:
	var f := clampf(t / maxf(duration, 0.01), 0.0, 1.0)
	var pulse := 0.75 + 0.25 * sin(t * 36.0)
	draw_circle(Vector2.ZERO, 18.0 + 20.0 * f, Color(color, 0.10 + 0.16 * f))
	draw_arc(Vector2.ZERO, 16.0 + 30.0 * f, 0.0, TAU, 32,
		Color(color, (1.0 - f) * 0.85), 2.0)
	draw_arc(Vector2.ZERO, 10.0 + 14.0 * f, 0.0, TAU, 24,
		Color(1.0, 0.85, 0.55, (1.0 - f) * 0.55 * pulse), 1.0)
	for i in 10:
		var a := TAU * float(i) / 10.0 + t * 5.0
		var inner := Vector2.from_angle(a) * (20.0 + 12.0 * f)
		var outer := Vector2.from_angle(a) * (28.0 + 24.0 * f)
		draw_line(inner, outer, Color(1.0, 0.55, 0.18, (1.0 - f) * 0.7), 2.0)
