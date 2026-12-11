extends Area2D
# A journal collectible. Designer sets item_id and label; drawn as a small relic.

@export var item_id := ""
@export var label := "Relic"
@export var color := Color(0.9, 0.72, 0.25)

var t := 0.0


func _ready() -> void:
	if item_id.is_empty():
		item_id = name
	if GameState.has_collectible(item_id):
		queue_free()
		return
	if label.is_empty() or label == "Relic":
		label = GameState.relic_label(item_id, label)
	var def: Dictionary = GameState.relic_def(item_id)
	if not def.is_empty():
		color = def.get("color", color)
	add_to_group("collectible")
	collision_layer = 0
	collision_mask = 1 << 1
	global_position = GameState.snap(global_position)
	z_index = 1
	var has_shape := false
	for c in get_children():
		if c is CollisionShape2D:
			has_shape = true
	if not has_shape:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		cs.shape = circle
		add_child(cs)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var bob := roundf(sin(t * 3.0) * 2.0)
	var o := Vector2(0, bob)
	var tex := Art.item_texture("collectible")
	if tex == null:
		tex = Art.item_texture("relic_" + item_id)
	if tex == null:
		tex = Art.item_texture(item_id)
	if tex != null:
		draw_texture_rect(tex, Rect2(o - Vector2(14, 14), Vector2(28, 28)), false)
		return
	var glow := 0.5 + 0.5 * sin(t * 4.0)
	draw_circle(o, 11.0, Color(color, 0.10 + glow * 0.08))
	var gem := PackedVector2Array([
		o + Vector2(0, -9), o + Vector2(7, 0), o + Vector2(0, 9), o + Vector2(-7, 0),
	])
	draw_colored_polygon(gem, color)
	draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]),
		color.darkened(0.45), 1.0)
	draw_line(o + Vector2(-4, 0), o + Vector2(4, 0), Color(1, 1, 1, 0.55), 1.0)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if GameState.collect_collectible(item_id, label):
		GameState.popup(label + " collected", global_position + Vector2(0, -18))
	queue_free()
