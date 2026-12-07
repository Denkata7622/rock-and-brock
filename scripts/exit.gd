extends Area2D
# Scene: Exit (Area2D) > Sprite2D, CollisionShape2D (24x24)

@export var require_clear := false   # tick to require all enemies dead

var done := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1   # player
	global_position = GameState.snap(global_position)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if done or not body.is_in_group("player"):
		return
	if require_clear and not get_tree().get_nodes_in_group("enemy").is_empty():
		return
	done = true
	GameState.next_level()
