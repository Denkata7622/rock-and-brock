extends Node2D
# Root script of every room scene (scenes/levels/level_XX.tscn).
# Scene root must be at position (0,0).

@export var room_title := "Room 1"
@export_range(1, 11) var start_dial := 1
@export var start_charges := 0
@export_range(1, 11) var max_dial := 11   # "crank limit" of this room
@export var overheat_seconds := 0.0       # >0: dial rises by itself every N seconds (F cools it)

var _heat := 0.0


func _enter_tree() -> void:
	# drop stale tile claims from the previous room before the new occupants claim theirs
	GameState.tile_owner.clear()


func _ready() -> void:
	GameState.sync_level(scene_file_path)
	GameState.setup_room(start_dial, start_charges, max_dial)
	if get_node_or_null("Floor") == null:
		var floor_node = preload("res://scripts/floor.gd").new()
		floor_node.name = "Floor"
		add_child(floor_node)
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
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	# camera_rig owns the shake offset; a plain Camera2D gets the fallback tween
	if cam.has_method("add_shake"):
		cam.add_shake(amount)
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(cam, "offset",
			Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)
