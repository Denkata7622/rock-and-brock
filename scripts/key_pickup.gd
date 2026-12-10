extends Area2D
# Scene: KeyPickup (Area2D) with this script. NO children needed: it makes its own
# hitbox and draws a pixel key. (Add a Sprite2D child if you want your own art.)
# Also spawned by enemies/bosses with Drops Key ticked.
# key_id picks the colour and which doors it opens: gold, red, blue, green.

@export var key_id := "gold"

var t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1   # player
	global_position = GameState.snap(global_position)
	z_index = 1
	var has_shape := false
	for c in get_children():
		if c is CollisionShape2D:
			has_shape = true
	if not has_shape:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 10.0
		cs.shape = circle
		add_child(cs)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if get_node_or_null("Sprite2D") != null:
		return
	var tex := Art.item_texture("key_" + key_id)
	var bob := roundf(sin(t * 4.0) * 1.5)
	var o := Vector2(0.0, bob)
	if tex != null:
		draw_texture_rect(tex, Rect2(o - Vector2(13, 13), Vector2(26, 26)), false)
		return
	var c: Color = GameState.KEY_COLORS.get(key_id, Color(1.0, 0.85, 0.3))
	var dark := c.darkened(0.55)
	draw_rect(Rect2(Vector2(-8, -4) + o, Vector2(8, 8)), c)         # head
	draw_rect(Rect2(Vector2(-6, -2) + o, Vector2(4, 4)), dark)      # hole
	draw_rect(Rect2(Vector2(0, -1) + o, Vector2(10, 2)), c)         # shaft
	draw_rect(Rect2(Vector2(5, 1) + o, Vector2(2, 4)), c)           # teeth
	draw_rect(Rect2(Vector2(8, 1) + o, Vector2(2, 3)), c)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.add_key(key_id)
		var key_name := str(GameState.KEY_NAMES.get(key_id, key_id.capitalize()))
		GameState.popup("%s key!" % key_name, global_position + Vector2(0, -12))
		queue_free()
