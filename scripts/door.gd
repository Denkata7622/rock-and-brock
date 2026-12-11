extends StaticBody2D
# Scene: Door (StaticBody2D) > Sprite2D, CollisionShape2D (32x32)
# Opened by a Lever with the same link_id. Boulder at dial 11 destroys it.
# Closes again if its lever has a Hold Time (waits while something stands in it).
# needs_key: locked door, opens when the player walks into it holding a matching colour.
# key_id: gold, red, blue or green. A lever cannot bypass a locked door.
#
# The five opening frames are sliced from the free CraftPix door sheet
# (doors_lever_chest_animation.png, stone-arch wooden door row at y = 96).
# Frames are 32x32 at x = 0, 32, 64, 96, 128. That row's arch fills the whole
# tile, so the door does not leave the transparent rows that the shorter
# y = 32 row has under it. Key doors use the same animation with a colour tint.

@export var link_id := "a"
@export var needs_key := false
@export var key_id := "gold"

const OPEN_FRAMES := 5

var opened := false
var unlocked := false
var lock_marker: Control
var _sprite: Sprite2D
var _frame := 0
var _frame_tween: Tween


func _ready() -> void:
	add_to_group("door")
	add_to_group("door_" + link_id)
	global_position = GameState.snap(global_position)
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite != null:
		_sprite.region_enabled = true
		_sprite.region_rect = _frame_rect(0)
	if needs_key:
		modulate = GameState.KEY_COLORS.get(key_id, Color(1.0, 0.85, 0.3))
		lock_marker = Panel.new()
		lock_marker.position = Vector2(-7, -7)
		lock_marker.size = Vector2(14, 14)
		lock_marker.z_index = 5
		lock_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = GameState.KEY_COLORS.get(key_id, Color(1.0, 0.85, 0.3))
		st.border_color = Color(0, 0, 0, 0.8)
		st.set_border_width_all(2)
		lock_marker.add_theme_stylebox_override("panel", st)
		add_child(lock_marker)


func try_open() -> bool:
	# called by the player: consumes one matching key the first time
	if opened:
		return true
	if needs_key and not unlocked:
		if not GameState.use_key(key_id):
			return false
		unlocked = true
	open()
	return true


func open() -> void:
	if opened:
		return
	if needs_key and not unlocked:
		return
	opened = true
	if lock_marker != null:
		lock_marker.queue_free()
		lock_marker = null
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	_animate_to(OPEN_FRAMES - 1, 0.24)


func close() -> void:
	if not opened or needs_key:
		return
	if GameState.node_at("player", global_position) != null \
			or GameState.node_at("boulder", global_position) != null:
		var t := create_tween()
		t.tween_interval(0.3)
		t.tween_callback(close)
		return
	opened = false
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", false)
	_animate_to(0, 0.22)


func _frame_rect(frame: int) -> Rect2:
	# y = 96: the full-height stone-arch door row (the y = 32 row is cropped
	# 5 px short and leaves transparent pixels below the door).
	return Rect2(frame * 32, 96, 32, 32)


func _animate_to(target: int, duration: float) -> void:
	if _frame_tween != null and _frame_tween.is_valid():
		_frame_tween.kill()
	_frame_tween = create_tween()
	_frame_tween.tween_method(_set_frame, _frame, target, duration)


func _set_frame(value: float) -> void:
	_frame = clampi(roundi(value), 0, OPEN_FRAMES - 1)
	if _sprite != null:
		_sprite.region_rect = _frame_rect(_frame)
