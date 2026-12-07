extends StaticBody2D
# Scene: Door (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
# Opened by a Lever with the same link_id. Boulder at dial 11 destroys it.
# Closes again if its lever has a Hold Time (waits while something stands in it).

@export var link_id := "a"

var opened := false


func _ready() -> void:
	add_to_group("door")
	add_to_group("door_" + link_id)
	global_position = GameState.snap(global_position)


func open() -> void:
	if opened:
		return
	opened = true
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	create_tween().tween_property(self, "modulate:a", 0.25, 0.2)


func close() -> void:
	if not opened:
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
