extends Area2D
# Scene: CrankPickup (Area2D) > Sprite2D, CollisionShape2D (20x20)
# Gives crank charges. Each charge = +1 dial notch.

@export var amount := 1


func _ready() -> void:
    collision_layer = 0
    collision_mask = 1 << 1   # player
    global_position = GameState.snap(global_position)
    body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        GameState.add_charges(amount)
        queue_free()
