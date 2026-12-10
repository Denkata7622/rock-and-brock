extends StaticBody2D
# Scene: BreakableWall (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
# Boulder at dial 5+ smashes it (ricochet, impact, bone breaker and forbidden included).


var smashed := false


func _ready() -> void:
    add_to_group("breakable")
    global_position = GameState.snap(global_position)


func smash() -> void:
    if smashed:
        return                     # a ricochet can call this twice in one slide
    smashed = true
    remove_from_group("breakable")
    for c in get_children():
        if c is CollisionShape2D:
            c.set_deferred("disabled", true)
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 0.0, 0.15)
    tw.finished.connect(queue_free)
