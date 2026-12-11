extends Area2D
# Scene: Lever (Area2D) > Sprite2D, CollisionShape2D (20x20)
# Triggered by the player OR the boulder touching it (also while sliding through).
# Opens every Door with the same link_id.
# hold_time > 0: the doors close again after that many seconds (race the clock).
#
# Art: five lever frames from the free CraftPix sheet (row 11). Frame 0 is off,
# frame 4 is thrown.

@export var link_id := "a"
@export var hold_time := 0.0

const OFF_FRAME := 0
const ON_FRAME := 4

var triggered := false
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("lever")
	collision_layer = 0
	collision_mask = (1 << 1) | (1 << 2)   # player + boulder
	global_position = GameState.snap(global_position)
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	_set_frame(OFF_FRAME)
	body_entered.connect(func(_b): trigger())


func trigger() -> void:
	if triggered:
		return
	triggered = true
	get_tree().call_group("door_" + link_id, "open")
	_set_frame(ON_FRAME)
	modulate = Color(0.72, 1.0, 0.72)
	if hold_time > 0.0:
		var t := create_tween()
		t.tween_interval(hold_time)
		t.tween_callback(_reset)


func _reset() -> void:
	triggered = false
	modulate = Color(1, 1, 1)
	_set_frame(OFF_FRAME)
	get_tree().call_group("door_" + link_id, "close")


func _set_frame(frame: int) -> void:
	if _sprite != null:
		_sprite.region_enabled = true
		_sprite.region_rect = Rect2(frame * 16, 176, 16, 16)
