extends Area2D
# Scene: Lever (Area2D) > Sprite2D, CollisionShape2D (20x20)
# Triggered by the player OR the boulder touching it (also while sliding through).
# Opens every Door with the same link_id.
# hold_time > 0: the doors close again after that many seconds (race the clock).

@export var link_id := "a"
@export var hold_time := 0.0

var triggered := false


func _ready() -> void:
	add_to_group("lever")
	collision_layer = 0
	collision_mask = (1 << 1) | (1 << 2)   # player + boulder
	global_position = GameState.snap(global_position)
	body_entered.connect(func(_b): trigger())


func trigger() -> void:
	if triggered:
		return
	triggered = true
	get_tree().call_group("door_" + link_id, "open")
	modulate = Color(0.4, 1.0, 0.4)
	if hold_time > 0.0:
		var t := create_tween()
		t.tween_interval(hold_time)
		t.tween_callback(_reset)


func _reset() -> void:
	triggered = false
	modulate = Color(1, 1, 1)
	get_tree().call_group("door_" + link_id, "close")
