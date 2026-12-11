@tool
extends Node2D

@export_enum("Shield", "Torch", "Rubble", "Crate", "Pillar", "Barrel", "Pot", "Clay Pot", "Gold", "Ladder")
var kind := 0:
	set(value):
		kind = clampi(value, 0, 9)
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
@export var wall_inset := 4.0
@export var rotate_with_wall := true
@export_tool_button("Attach to nearest wall", "Callable")
var attach_now = _attach_now

const TILE_SIZE := 32.0
const SHIELD := 0
const TORCH := 1
const RUBBLE := 2
const PILLAR := 4
const POT := 6
const CLAY_POT := 7
const SOLID_KINDS := [3, 4, 5, 6, 7]
const BOTTOM_ANCHORED := [3, 5, 6, 7, 8, 9]
const PROP_SIZE := {
	0: Vector2(30, 30),
	3: Vector2(26, 36),
	5: Vector2(32, 54),
	6: Vector2(28, 38),
	7: Vector2(22, 32),
	8: Vector2(38, 34),
	9: Vector2(24, 98),
}

const LootPickupScript := preload("res://scripts/loot_pickup.gd")
const POT_LOOT_COINS := 3          # coins dropped by a smashed pot: 1..3
const POT_LOOT_ITEM_CHANCE := 0.35 # chance of one extra backpack item
const POT_LOOT_ITEMS := ["bandage", "flask", "scrap"]

var t := 0.0
var _art
var _smashed := false
var _body: StaticBody2D
var _wall_map_cache: TileMapLayer


func _ready() -> void:
	_art = get_node_or_null("/root/Art")
	modulate = tint
	z_index = -3 if kind == RUBBLE else -1
	if kind == TORCH:
		add_to_group("torch")
	set_process(kind == TORCH)
	if wall_mounted:
		_attach_to_wall()
	if not Engine.is_editor_hint():
		_add_solid_body()
	queue_redraw()


func _add_solid_body() -> void:
	if not (kind in SOLID_KINDS):
		return
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 24)
	shape.shape = rect
	shape.position = Vector2(0, 4)
	_body.add_child(shape)
	add_child(_body)
	if kind == POT or kind == CLAY_POT:
		add_to_group("breakable")
		add_to_group("pot")


func smash() -> void:
	if _smashed:
		return
	_smashed = true
	remove_from_group("breakable")
	remove_from_group("pot")
	if _body != null:
		_body.queue_free()
	_drop_loot()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.finished.connect(queue_free)


# Pots and clay pots spill their contents when they break. The drop uses the same world
# pickups as enemy loot, so coins and items behave identically.
func _drop_loot() -> void:
	if kind != POT and kind != CLAY_POT:
		return
	var scene := get_tree().current_scene
	if scene == null:
		scene = get_parent()
	if scene == null:
		return
	var pos := GameState.snap(global_position)
	_spawn_loot(scene, "coins", randi_range(1, POT_LOOT_COINS), pos)
	if randf() < POT_LOOT_ITEM_CHANCE:
		_spawn_loot(scene, POT_LOOT_ITEMS[randi() % POT_LOOT_ITEMS.size()], 1, pos)


func _spawn_loot(scene: Node, loot_kind: String, amount: int, pos: Vector2) -> void:
	var loot := LootPickupScript.new()
	loot.kind = loot_kind
	loot.amount = amount
	scene.add_child(loot)
	loot.global_position = pos


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if _art == null:
		return
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	match kind:
		TORCH:
			var frame := int(t * 9.0) % 6
			_art.draw_pack(self, "fire_animation",
				Rect2(132, frame * 48, 44, 48), Rect2(-20, -30, 40, 44))
		RUBBLE:
			var tex: Texture2D = _art.decor_texture(8)
			if tex != null:
				draw_texture_rect(tex, Rect2(-19, -18, 38, 34), false, Color(0.55, 0.55, 0.6))
		PILLAR:
			_art.draw_pack(self, "walls_floor",
				Rect2(0, 192, 16, 48), Rect2(-16, -80, 32, 96))
		_:
			_draw_prop()
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_prop() -> void:
	var tex: Texture2D = _art.decor_texture(kind)
	if tex == null:
		return
	var size: Vector2 = PROP_SIZE.get(kind, Vector2(32, 32))
	var y := 16.0 - size.y if kind in BOTTOM_ANCHORED else -size.y * 0.5
	draw_texture_rect(tex, Rect2(-size.x * 0.5, y, size.x, size.y), false)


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
	var offset_dir := -inward if current_is_wall else inward
	global_position = tile_center + offset_dir * (TILE_SIZE * 0.5 - wall_inset)
	if rotate_with_wall and kind != TORCH and kind != SHIELD:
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
