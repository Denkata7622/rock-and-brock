extends Node2D
# Root script of every room scene (scenes/levels/level_XX.tscn).
# Scene root must be at position (0,0).

@export var room_title := "Room 1"
@export_range(1, 11) var start_dial := 1
@export_range(1, 11) var max_dial := 11   # highest dial selectable in this room
# Optional gods' PA announcement, shown as a subtitle when the room starts.
@export var pa_speaker := ""
@export_multiline var pa_line := ""


func _enter_tree() -> void:
	# drop stale tile claims from the previous room before the new occupants claim theirs
	GameState.tile_owner.clear()
	GameState.water_tiles.clear()
	GameState.water_bridges.clear()


func _ready() -> void:
	GameState.sync_level(scene_file_path)
	GameState.setup_room(start_dial, max_dial)
	if get_node_or_null("Floor") == null:
		var floor_node = preload("res://scripts/floor.gd").new()
		floor_node.name = "Floor"
		add_child(floor_node)
	# walls sit between the floor and the wall-mounted decor (-1), behind actors (0)
	var walls := get_node_or_null("Walls")
	if walls is CanvasItem:
		walls.z_index = -2
	var hud := preload("res://scripts/hud.gd").new()
	hud.room_title = room_title
	hud.pa_speaker = pa_speaker
	hud.pa_text = pa_line
	add_child(hud)
	add_child(preload("res://scripts/darkness.gd").new())
	GameState.shake.connect(_on_shake)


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
