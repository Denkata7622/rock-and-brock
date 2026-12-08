extends StaticBody2D
# Scene: Door (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
# Opened by a Lever with the same link_id. Boulder at dial 11 destroys it.
# Closes again if its lever has a Hold Time (waits while something stands in it).
# needs_key: locked door, opens when the player walks into it holding a matching colour.
# key_id: gold, red, blue or green. A lever cannot bypass a locked door.

@export var link_id := "a"
@export var needs_key := false
@export var key_id := "gold"

var opened := false
var unlocked := false
var lock_marker: Control


func _ready() -> void:
	add_to_group("door")
	add_to_group("door_" + link_id)
	global_position = GameState.snap(global_position)
	if needs_key:
		modulate = GameState.KEY_COLORS.get(key_id, Color(1.0, 0.85, 0.3))
		lock_marker = Panel.new()
		lock_marker.position = Vector2(-7, -7)
		lock_marker.size = Vector2(14, 14)
		lock_marker.z_index = 5
		lock_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = GameState.KEY_COLORS.get(key_id, Color(1.0, 0.85, 0.3))
		st.border_color = Color(0, 0, 0, 0.8)
		st.set_border_width_all(2)
		lock_marker.add_theme_stylebox_override("panel", st)
		add_child(lock_marker)


func try_open() -> bool:
	# called by the player: consumes one matching key the first time
	if opened:
		return true
	if needs_key and not unlocked:
		if not GameState.use_key(key_id):
			return false
		unlocked = true
	open()
	return true


func open() -> void:
	if opened:
		return
	if needs_key and not unlocked:
		return
	opened = true
	if lock_marker != null:
		lock_marker.queue_free()
		lock_marker = null
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	create_tween().tween_property(self, "modulate:a", 0.25, 0.2)


func close() -> void:
	if not opened or needs_key:
		return
	if GameState.node_at("player", global_position) != null \
			or GameState.node_at("boulder", global_position) != null:
		var t := create_tween()
		t.tween_interval(0.3)
		t.tween_callback(close)
		return
	opened = false
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", false)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
