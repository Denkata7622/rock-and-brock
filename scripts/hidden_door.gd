extends StaticBody2D
# A secret door disguised as a normal wall tile. Levers with the same link_id open it.
# The sprite uses the same icon.svg region as the wall tileset, so it blends in.

@export var link_id := "secret"
@export var secret_id := ""
@export var secret_name := "Hidden chamber"

var opened := false


func _ready() -> void:
	if secret_id.is_empty():
		secret_id = name
	add_to_group("door_" + link_id)
	add_to_group("hidden_door")
	global_position = GameState.snap(global_position)
	if GameState.has_secret(secret_id):
		opened = true
		queue_free()


func open() -> void:
	if opened:
		return
	opened = true
	GameState.discover_secret(secret_id, secret_name)
	GameState.popup("Secret discovered: " + secret_name, global_position + Vector2(0, -20))
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.finished.connect(queue_free)


func close() -> void:
	pass   # secret doors do not close again; keeps timed levers safe
