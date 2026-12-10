extends Area2D
# A floor plate that opens linked doors while it is weighted down.
#
# By default only the BOULDER presses it (`boulder_only = true`), which makes it a
# positioning puzzle: leave the rock on the plate and the vault door stays open.
# Set `boulder_only` off to let the player press it too.
#
# Link plates and doors with the same `link_id`. Like a lever, the plate calls
# `open` on every door in the `door_<link_id>` group while pressed, and `close`
# when the weight leaves.

@export var link_id := "a"
@export var boulder_only := true
@export var color := Color(0.55, 0.85, 1.0)

var pressed := false
var _announced := false
var _glow := 0.0
var _audit := 0.0


func _ready() -> void:
	add_to_group("pressure_plate")
	collision_layer = 0
	collision_mask = (1 << 1) | (1 << 2)   # player + boulder
	global_position = GameState.snap(global_position)
	z_index = -1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if pressed else 0.0
	if not is_equal_approx(_glow, target):
		_glow = move_toward(_glow, target, delta * 8.0)
		queue_redraw()
	# Safety net: a rock that is rotated, thrown or freed can be moved out of the area
	# without the engine reporting body_exited. Poll the real overlap so the plate (and
	# the door it holds open) can never stay lit after the weight is gone.
	_audit -= delta
	if _audit > 0.0:
		return
	_audit = 0.2
	var weighted := _is_weighted()
	if pressed and not weighted:
		_release()
	elif not pressed and weighted:
		_press()


func _on_body_entered(body: Node) -> void:
	if boulder_only and not body.is_in_group("boulder"):
		return
	_press()


func _on_body_exited(body: Node) -> void:
	if boulder_only and not body.is_in_group("boulder"):
		return
	# Let the physics frame settle before asking who is still standing on us.
	_check_release.call_deferred()


func _check_release() -> void:
	# The deferred check can land after a room change removed the plate from the tree.
	if not is_inside_tree():
		return
	if _is_weighted():
		return
	_release()


func _is_weighted() -> bool:
	for body in get_overlapping_bodies():
		if body == null or not is_instance_valid(body):
			continue
		if not boulder_only or body.is_in_group("boulder"):
			return true
	return false


func _press() -> void:
	if pressed or not is_inside_tree():
		return
	pressed = true
	queue_redraw()
	get_tree().call_group("door_" + link_id, "open")
	if not _announced:
		_announced = true
		GameState.popup("The plate sinks", global_position + Vector2(0, -20))


func _release() -> void:
	if not pressed:
		return
	pressed = false
	queue_redraw()
	if not is_inside_tree():
		return
	get_tree().call_group("door_" + link_id, "close")


func _draw() -> void:
	var r := Rect2(Vector2(-13, -13), Vector2(26, 26))
	draw_rect(r, Color(0.055, 0.065, 0.085, 0.95))
	draw_rect(r, Color(0.28, 0.3, 0.36, 0.9), false, 1.0)
	var c := color
	if not pressed:
		c = c.darkened(0.5)
		c.a = 0.7
	var inset := r.grow(-4.0)
	draw_rect(inset, Color(c, 0.12 + 0.22 * _glow))
	draw_rect(inset, Color(c, 0.45 + 0.35 * _glow), false, 1.0)
	# a simple rune in the middle, brighter while weighted
	draw_line(Vector2(-6, 0), Vector2(6, 0), c, 2.0)
	draw_line(Vector2(0, -6), Vector2(0, 6), c, 2.0)
	draw_circle(Vector2.ZERO, 2.4 + 1.2 * _glow, Color(c, 0.35 + 0.45 * _glow))
	if pressed:
		draw_rect(r.grow(2.0), Color(c, 0.2 + 0.25 * _glow), false, 1.0)
