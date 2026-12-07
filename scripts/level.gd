extends Node2D
# Root script of every room scene (scenes/levels/level_XX.tscn).
# Scene root must be at position (0,0).

@export var room_title := "Room 1"
@export_range(1, 11) var start_dial := 1
@export var start_charges := 0
@export_range(1, 11) var max_dial := 11   # "crank limit" of this room
@export var overheat_seconds := 0.0       # >0: dial rises by itself every N seconds (F cools it)

var _heat := 0.0


func _ready() -> void:
	GameState.sync_level(scene_file_path)
	GameState.setup_room(start_dial, start_charges, max_dial)
	var hud := preload("res://scripts/hud.gd").new()
	hud.room_title = room_title
	add_child(hud)
	GameState.shake.connect(_on_shake)


func _process(delta: float) -> void:
	if overheat_seconds <= 0.0:
		return
	_heat += delta
	if _heat >= overheat_seconds:
		_heat = 0.0
		GameState.heat_up()


func _on_shake(amount: float) -> void:
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(cam, "offset",
			Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)
