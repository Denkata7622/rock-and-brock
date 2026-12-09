extends Node2D
# Pale bone shards and a fracture ring, played when the bone breaker connects.

var life := 0.55
var color := Color(0.92, 0.9, 0.78)
var t := 0.0
var shards: Array = []


func _ready() -> void:
	z_index = 22
	for i in 8:
		var a := TAU * float(i) / 8.0 + randf_range(-0.25, 0.25)
		shards.append({
			"p": Vector2.ZERO,
			"v": Vector2.from_angle(a) * randf_range(55.0, 105.0),
			"a": randf_range(0.0, TAU),
			"spin": randf_range(-8.0, 8.0),
			"len": randf_range(4.0, 8.0),
		})
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	for q in shards:
		q["p"] += q["v"] * delta
		q["v"] *= exp(-4.5 * delta)
		q["a"] += q["spin"] * delta
	queue_redraw()
	if t >= life:
		queue_free()


func _draw() -> void:
	var f := clampf(t / maxf(life, 0.01), 0.0, 1.0)
	draw_arc(Vector2.ZERO, 8.0 + 26.0 * f, 0.0, TAU, 26,
		Color(color, (1.0 - f) * 0.8), 2.0)
	for q in shards:
		var p: Vector2 = q["p"]
		var a: float = q["a"]
		var d := Vector2.from_angle(a) * float(q["len"])
		draw_line(p - d, p + d, Color(color, (1.0 - f) * 0.9), 2.0)
		draw_circle(p - d, 1.6, Color(color, (1.0 - f) * 0.9))
		draw_circle(p + d, 1.6, Color(color, (1.0 - f) * 0.9))
