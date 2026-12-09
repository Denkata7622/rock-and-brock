extends Node2D
# Expanding ring used by the impact throw and the forbidden technique.

var radius := 80.0
var color := Color(1.0, 0.72, 0.3)
var life := 0.38
var t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 24
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t >= life:
		queue_free()


func _draw() -> void:
	var f := clampf(t / maxf(life, 0.01), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * (0.12 + 0.88 * f), Color(color, 0.16 * (1.0 - f)))
	draw_arc(Vector2.ZERO, radius * f, 0.0, TAU, 40,
		Color(color, 0.9 * (1.0 - f)), 3.0)
	draw_arc(Vector2.ZERO, radius * f * 0.72, 0.0, TAU, 32,
		Color(1.0, 1.0, 1.0, 0.5 * (1.0 - f)), 1.0)
