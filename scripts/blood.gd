extends Node2D
# Pixelated blood: square particles fly out, slow down, and some stay as fading stains.
# Created in code by GameState.spawn_blood(). No scene needed.

const PIXEL := 2.0          # everything is snapped to this grid, so it looks like pixel art
const STAIN_TIME := 10.0
const SIZES := [2.0, 2.0, 4.0, 4.0, 6.0]

var parts: Array = []


func _ready() -> void:
	z_index = 1


func burst(count: int, speed: float, color: Color) -> void:
	for i in count:
		var spd := speed * randf_range(0.25, 1.0)
		parts.append({
			"p": Vector2.ZERO,
			"v": Vector2.from_angle(randf() * TAU) * spd,
			"s": SIZES[randi() % SIZES.size()],
			"life": randf_range(0.25, 0.7),
			"t": 0.0,
			"c": color.lerp(Color(0.25, 0.0, 0.03), randf() * 0.7),
			"stain": false,
		})


func _process(delta: float) -> void:
	var keep: Array = []
	for q in parts:
		q["t"] += delta
		if q["stain"]:
			if q["t"] < STAIN_TIME:
				keep.append(q)
			continue
		q["v"] *= exp(-6.0 * delta)
		q["p"] += q["v"] * delta
		if q["t"] >= q["life"]:
			if randf() < 0.45:           # lands and becomes a stain
				q["stain"] = true
				q["t"] = 0.0
				keep.append(q)
		else:
			keep.append(q)
	parts = keep
	if parts.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for q in parts:
		var size: float = q["s"]
		var c: Color = q["c"]
		if q["stain"]:
			c.a = (1.0 - q["t"] / STAIN_TIME) * 0.7
			size = maxf(2.0, size - 2.0)
		var pos: Vector2 = ((q["p"] as Vector2) / PIXEL).floor() * PIXEL
		draw_rect(Rect2(pos - Vector2(size, size) / 2.0, Vector2(size, size)), c)
