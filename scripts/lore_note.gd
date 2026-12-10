extends Area2D
# Scene: LoreNote (Area2D). No children needed: it makes its own hitbox and draws a paper scrap.
# Walk over it to collect the note. Collected notes stay in the inventory across rooms.

@export var note_id := ""
@export_multiline var note_text := ""

var t := 0.0


func _ready() -> void:
	if note_id.is_empty():
		note_id = name
	if GameState.has_note(note_id):
		queue_free()
		return
	# One editable text file per note: res://lore/<note_id>.txt
	var path := "res://lore/%s.txt" % note_id
	if FileAccess.file_exists(path):
		var file_text := FileAccess.get_file_as_string(path).strip_edges()
		if not file_text.is_empty():
			note_text = file_text
	if note_text.is_empty():
		note_text = "A blank page. Whatever was written here has faded."
	add_to_group("note")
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
		circle.radius = 11.0
		cs.shape = circle
		add_child(cs)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var bob := roundf(sin(t * 3.0) * 1.0)
	var o := Vector2(0, bob)
	var tex := Art.item_texture("note")
	if tex != null:
		draw_texture_rect(tex, Rect2(o - Vector2(13, 13), Vector2(26, 26)), false)
		return
	# paper scrap
	draw_rect(Rect2(Vector2(-7, -9) + o, Vector2(14, 18)), Color(0.9, 0.86, 0.72))
	draw_rect(Rect2(Vector2(-7, -9) + o, Vector2(14, 18)), Color(0.45, 0.38, 0.25), false, 1.0)
	# folded corner
	draw_colored_polygon(PackedVector2Array([
		Vector2(4, -9) + o, Vector2(7, -9) + o, Vector2(7, -5) + o
	]), Color(0.72, 0.66, 0.52))
	for i in 3:
		draw_line(Vector2(-4, -3 + i * 4) + o, Vector2(4, -3 + i * 4) + o, Color(0.35, 0.3, 0.22), 1.0)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	# collect_note emits note_collected, which opens the reading overlay and pauses the
	# world. No floating popup here: the note itself is the feedback.
	GameState.collect_note(note_id, note_text)
	queue_free()
