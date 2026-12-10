extends Area2D
# A necklace or ring pickup. Walk over it to add it to the accessory pouch; the first
# free matching slot is filled automatically. Equip/swap later from the Inventory or the
# Journal's Relics tab.

@export var accessory_id := "ring_ram"

var t := 0.0


func _ready() -> void:
	if not GameState.ACCESSORY_DEFS.has(accessory_id):
		# Fail loudly in the editor, but never crash a running room.
		push_warning("Unknown accessory id: %s" % accessory_id)
		queue_free()
		return
	if GameState.has_accessory(accessory_id):
		# Already collected earlier in the run (for example before a room restart).
		queue_free()
		return
	add_to_group("accessory")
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
	var def: Dictionary = GameState.accessory_def(accessory_id)
	var color: Color = def.get("color", Color(0.95, 0.8, 0.4))
	var bob := roundf(sin(t * 3.2) * 2.0)
	var o := Vector2(0, bob)
	var tex := Art.item_texture("accessory_" + accessory_id)
	if tex == null:
		tex = Art.item_texture("accessory")
	if tex != null:
		draw_texture_rect(tex, Rect2(o - Vector2(14, 14), Vector2(28, 28)), false)
		return
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	draw_circle(o, 14.0, Color(color, 0.10 + pulse * 0.10))
	if GameState.accessory_slot(accessory_id) == "necklace":
		# a chain with a hanging pendant
		draw_arc(o + Vector2(0, -2), 10.0, 0.15, PI - 0.15, 20, color, 1.5)
		draw_colored_polygon(PackedVector2Array([
			o + Vector2(0, 4), o + Vector2(5, 9), o + Vector2(0, 15), o + Vector2(-5, 9),
		]), color)
		draw_polyline(PackedVector2Array([
			o + Vector2(0, 4), o + Vector2(5, 9), o + Vector2(0, 15), o + Vector2(-5, 9),
			o + Vector2(0, 4),
		]), color.darkened(0.45), 1.0)
	else:
		# a ring with a bright stone
		draw_arc(o + Vector2(0, 2), 9.0, 0.0, TAU, 24, color, 2.5)
		draw_circle(o + Vector2(0, -7), 4.0, color)
		draw_circle(o + Vector2(-1, -8), 1.4, Color(1, 1, 1, 0.7))


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	var display_name := GameState.accessory_name(accessory_id)
	if GameState.add_accessory(accessory_id):
		GameState.popup("%s equipped" % display_name, global_position + Vector2(0, -18))
	queue_free()
