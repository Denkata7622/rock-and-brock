extends Node2D
# Rock Jr.: thrown projectile / dropped pickup / one-shot projectile parry.
# While it is flying it damages the first enemy it touches. When it lands it can be
# picked up by walking over it (after a short lock if it just parried a shot).

var dir := Vector2.ZERO
var speed := 280.0
var life := 0.55
var flying := false
var pickup_lock := 0.0
var damage := 1
var t := 0.0
var floating := false               # landed in water: acts as a one-tile bridge
var bridge_tile := Vector2i(-999, -999)
var _stood_on := false              # the player has walked onto the floating bridge


func _ready() -> void:
	z_index = 2
	add_to_group("rock_jr")


func launch(direction: Vector2, thrown: bool, lock: float) -> void:
	dir = direction
	flying = thrown
	pickup_lock = lock
	life = 0.55
	t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	if pickup_lock > 0.0:
		pickup_lock = maxf(pickup_lock - delta, 0.0)

	if flying:
		life -= delta
		var to := global_position + dir * speed * delta
		if GameState.is_water(GameState.tile_of(to)):
			# The pebble hits the surface, floats, and becomes a one-tile bridge.
			global_position = GameState.snap(to)
			_land(true)
			return
		var q := PhysicsRayQueryParameters2D.create(global_position, to, 1 | 4)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var b = hit.collider
			if b is Node:
				b = b.get_parent()
			if b != null and b.is_in_group("pot"):
				b.smash()
			_land()
			return
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Node2D and e.global_position.distance_to(to) < 18.0:
				e.take_damage(damage)
				_land()
				return
		if life <= 0.0:
			_land()
			return
		global_position = to
	else:
		var p = get_tree().get_first_node_in_group("player")
		if floating:
			# FLOAT: stays put as a bridge. Walk over it, then step off - or use the C wheel near
			# it - to call him back. The bridge tile is cleared on recovery.
			if p != null and p.global_position.distance_to(global_position) < GameState.TILE * 0.5:
				_stood_on = true
			elif _stood_on and p != null \
					and p.global_position.distance_to(global_position) > GameState.TILE * 0.9:
				recover("Rock Jr. hops back to your hand")
				return
			queue_redraw()
			return
		if pickup_lock <= 0.0:
			if p != null and p.global_position.distance_to(global_position) < 20.0:
				recover("Rock Jr. recovered")
				return
	queue_redraw()


# Picks the pebble (and its bridge, if any) back up. Safe to call from anywhere.
func recover(message: String = "") -> void:
	if floating:
		GameState.set_water_bridge(bridge_tile, false)
		floating = false
	GameState.recover_rock_jr()
	if message != "":
		GameState.popup(message, global_position + Vector2(0, -16))
	queue_free()


func _land(in_water: bool = false) -> void:
	flying = false
	dir = Vector2.ZERO
	pickup_lock = maxf(pickup_lock, 0.35)
	floating = in_water
	if in_water:
		bridge_tile = GameState.tile_of(global_position)
		GameState.set_water_bridge(bridge_tile, true)
		GameState.popup("Rock Jr. floats - bridge formed", global_position + Vector2(0, -18))
	queue_redraw()


func _exit_tree() -> void:
	if floating:
		GameState.set_water_bridge(bridge_tile, false)


func _draw() -> void:
	var alpha := 1.0
	if pickup_lock > 0.0 and not floating and int(pickup_lock * 8.0) % 2 == 0:
		alpha = 0.35
	if floating:
		var ring := 12.0 + sin(t * 4.0) * 1.5
		draw_circle(Vector2.ZERO, ring + 4.0, Color(0.4, 0.72, 1.0, 0.10))
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 24, Color(0.6, 0.88, 1.0, 0.55), 1.5)
		draw_arc(Vector2.ZERO, ring + 4.0, 0.0, TAU, 24, Color(0.6, 0.88, 1.0, 0.3), 1.0)
	var rock := PackedVector2Array([
		Vector2(-7, 3), Vector2(-5, -5), Vector2(2, -8),
		Vector2(8, -2), Vector2(7, 5), Vector2(0, 8),
	])
	draw_colored_polygon(rock, Color(0.55, 0.55, 0.6, alpha))
	draw_polyline(rock, Color(0.25, 0.25, 0.3, alpha), 1.0)
	draw_line(Vector2(-3, -3), Vector2(2, -5), Color(0.8, 0.8, 0.85, alpha), 1.0)
