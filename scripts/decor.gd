@tool
extends Node2D
# Non-colliding set dressing for level designers.
# Instance scenes/decor.tscn, then pick a Kind in the Inspector.
#
# WALL MOUNTING
#   Set Wall Mounted on, or drop the decor directly onto a wall tile. It snaps to the
#   nearest wall face and rotates so its top points into the wall. Use Wall Side to force
#   a particular face, or leave it on Auto. The "Attach to nearest wall" inspector button
#   re-snaps after you move it. Banners, torches, cobwebs and chains are the natural wall
#   pieces; every kind can be mounted, though.

@export_enum("Banner", "Torch", "Bones", "Crate", "Statue", "Cobweb", "Chains", "Rug", "Pillar")
var kind := 0:
	set(value):
		kind = clampi(value, 0, 8)
		if Engine.is_editor_hint():
			_attach_to_wall()
		queue_redraw()
@export var tint := Color(1, 1, 1)
@export var flip := false

@export_group("Wall mounting")
@export var wall_mounted := false:
	set(value):
		wall_mounted = value
		if value and is_inside_tree():
			call_deferred("_attach_to_wall")
@export_enum("Auto", "Top wall", "Bottom wall", "Left wall", "Right wall")
var wall_side := 0
@export var wall_inset := 4.0   # pixels kept between the prop and the wall face
@export var rotate_with_wall := true
@export_tool_button("Attach to nearest wall", "Callable")
var attach_now = _attach_now

const TILE_SIZE := 32.0

var t := 0.0
var _wall_map_cache: TileMapLayer


func _ready() -> void:
	modulate = tint
	z_index = -3 if kind == 7 else -1
	if kind == 1:
		# wall torches are the light sources the darkness overlay looks for
		add_to_group("torch")
	if wall_mounted:
		_attach_to_wall()
	if Engine.is_editor_hint():
		set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var tex := _decor_texture()
	if tex != null:
		draw_texture_rect(tex, Rect2(-16, -16, 32, 32), false)
		return
	var flip_x := -1.0 if flip else 1.0
	match kind:
		0:  # Banner
			draw_line(Vector2(-11 * flip_x, -15), Vector2(-11 * flip_x, 15),
				Color(0.3, 0.22, 0.16), 2.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-11 * flip_x, -15), Vector2(-2 * flip_x, -15),
				Vector2(-2 * flip_x, 1), Vector2(-6.5 * flip_x, -3),
				Vector2(-11 * flip_x, 1),
			]), Color(0.55, 0.12, 0.18))
			draw_line(Vector2(-9 * flip_x, -11), Vector2(-4 * flip_x, -11),
				Color(0.9, 0.75, 0.3), 1.0)
		1:  # Torch
			draw_rect(Rect2(-2, 2, 4, 12), Color(0.28, 0.2, 0.14))
			draw_rect(Rect2(-5, 1, 10, 3), Color(0.38, 0.28, 0.18))
			var flame := 2.0 + sin(t * 9.0) * 1.5
			draw_circle(Vector2(0, -4), 6.0 + flame, Color(1.0, 0.45, 0.1, 0.18))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-4, 1), Vector2(0, -12 - flame), Vector2(4, 1),
			]), Color(1.0, 0.55, 0.12))
		2:  # Bones
			for i in 2:
				var a := -0.6 + i * 1.2
				var d := Vector2.from_angle(a) * 12.0
				draw_line(-d, d, Color(0.82, 0.8, 0.72), 3.0)
				draw_circle(-d, 2.5, Color(0.9, 0.88, 0.8))
				draw_circle(d, 2.5, Color(0.9, 0.88, 0.8))
		3:  # Crate
			draw_rect(Rect2(-12, -12, 24, 24), Color(0.42, 0.28, 0.16))
			draw_rect(Rect2(-12, -12, 24, 24), Color(0.2, 0.13, 0.08), false, 2.0)
			draw_line(Vector2(-12, -12), Vector2(12, 12), Color(0.55, 0.38, 0.2), 1.5)
			draw_line(Vector2(12, -12), Vector2(-12, 12), Color(0.55, 0.38, 0.2), 1.5)
		4:  # Statue
			draw_rect(Rect2(-10, 8, 20, 6), Color(0.35, 0.36, 0.4))
			draw_rect(Rect2(-7, -2, 14, 10), Color(0.55, 0.56, 0.62))
			draw_circle(Vector2(0, -8), 6.0, Color(0.65, 0.66, 0.72))
			draw_line(Vector2(-7, -2), Vector2(-11, 5), Color(0.5, 0.5, 0.56), 2.0)
			draw_line(Vector2(7, -2), Vector2(11, 5), Color(0.5, 0.5, 0.56), 2.0)
		5:  # Cobweb
			var anchor := Vector2(-15, -15)
			for i in 4:
				var p := anchor + Vector2(10 + i * 3, 0).rotated(i * 0.35)
				draw_line(anchor, p, Color(0.8, 0.82, 0.88, 0.55), 1.0)
			for i in 2:
				draw_arc(anchor, 7.0 + i * 6.0, 0.0, PI / 2.0, 8,
					Color(0.8, 0.82, 0.88, 0.45), 1.0)
		6:  # Chains
			for i in 2:
				var x := -5.0 + i * 10.0
				for j in 4:
					var y := -14.0 + j * 7.0 + fmod(t * 6.0 + i * 3.0, 7.0)
					draw_rect(Rect2(x - 2, y, 4, 5), Color(0.45, 0.46, 0.52), false, 1.0)
		7:  # Rug
			draw_rect(Rect2(-14, -9, 28, 18), Color(0.35, 0.1, 0.12))
			draw_rect(Rect2(-14, -9, 28, 18), Color(0.75, 0.6, 0.3), false, 1.0)
			draw_rect(Rect2(-10, -6, 20, 12), Color(0.5, 0.16, 0.18))
			for i in 3:
				draw_line(Vector2(-8, -3 + i * 3), Vector2(8, -3 + i * 3),
					Color(0.7, 0.55, 0.28, 0.7), 1.0)
		8:  # Pillar
			draw_rect(Rect2(-9, 9, 18, 5), Color(0.4, 0.4, 0.46))
			draw_rect(Rect2(-6, -10, 12, 19), Color(0.58, 0.58, 0.64))
			draw_rect(Rect2(-9, -14, 18, 4), Color(0.45, 0.45, 0.52))
			draw_line(Vector2(-4, -8), Vector2(-4, 8), Color(0.7, 0.7, 0.76), 1.0)
			draw_line(Vector2(4, -8), Vector2(4, 8), Color(0.4, 0.4, 0.46), 1.0)


func _decor_texture() -> Texture2D:
	var art = get_node_or_null("/root/Art")
	if art == null:
		return null
	return art.decor_texture(kind)


# ---------- wall mounting ----------

func _attach_now() -> void:
	wall_mounted = true
	_attach_to_wall()


func _attach_to_wall() -> void:
	if not is_inside_tree() or not wall_mounted:
		return
	var map := _find_wall_map()
	if map == null:
		return
	var tile := map.local_to_map(map.to_local(global_position))
	var tile_center := map.to_global(map.map_to_local(tile))
	var current_is_wall := map.get_cell_source_id(tile) != -1
	var dirs := _candidate_dirs()
	var inward := Vector2.ZERO
	if current_is_wall:
		inward = _explicit_dir()
		if inward == Vector2.ZERO:
			var open := _find_open_side(map, tile, dirs)
			if open == Vector2.ZERO:
				return
			inward = -open
	else:
		inward = _explicit_dir()
		if inward == Vector2.ZERO:
			inward = _find_wall_side(map, tile, dirs)
		if inward == Vector2.ZERO:
			return
	# The prop's local "up" points into the wall; on a wall tile we step out toward the room.
	var offset_dir := -inward if current_is_wall else inward
	global_position = tile_center + offset_dir * (TILE_SIZE * 0.5 - wall_inset)
	# Torches keep their flame pointing up; their bracket still rests on the wall face.
	if rotate_with_wall and kind != 1:
		rotation = inward.angle() + PI / 2.0
	else:
		rotation = 0.0
	queue_redraw()


func _candidate_dirs() -> Array:
	var explicit := _explicit_dir()
	if explicit != Vector2.ZERO:
		return [explicit]
	return [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]


func _explicit_dir() -> Vector2:
	match wall_side:
		1:
			return Vector2.UP
		2:
			return Vector2.DOWN
		3:
			return Vector2.LEFT
		4:
			return Vector2.RIGHT
	return Vector2.ZERO


func _find_open_side(map: TileMapLayer, tile: Vector2i, dirs: Array) -> Vector2:
	var used := map.get_used_rect()
	for d in dirs:
		var n := tile + Vector2i(d)
		if not used.has_point(n):
			continue
		if map.get_cell_source_id(n) == -1:
			return d
	return Vector2.ZERO


func _find_wall_side(map: TileMapLayer, tile: Vector2i, dirs: Array) -> Vector2:
	for d in dirs:
		if map.get_cell_source_id(tile + Vector2i(d)) != -1:
			return d
	return Vector2.ZERO


func _find_wall_map() -> TileMapLayer:
	if _wall_map_cache != null and is_instance_valid(_wall_map_cache):
		return _wall_map_cache
	var parent := get_parent()
	if parent == null:
		return null
	var direct := parent.get_node_or_null("Walls")
	if direct is TileMapLayer:
		_wall_map_cache = direct
		return _wall_map_cache
	_wall_map_cache = _first_tilemap(parent)
	return _wall_map_cache


func _first_tilemap(node: Node) -> TileMapLayer:
	for child in node.get_children():
		if child is TileMapLayer:
			return child
		var nested := _first_tilemap(child)
		if nested != null:
			return nested
	return null
