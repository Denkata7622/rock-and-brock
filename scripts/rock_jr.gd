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


func _ready() -> void:
	z_index = 2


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
		var q := PhysicsRayQueryParameters2D.create(global_position, to, 1 | 4)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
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
		if pickup_lock <= 0.0:
			var p = get_tree().get_first_node_in_group("player")
			if p != null and p.global_position.distance_to(global_position) < 20.0:
				GameState.recover_rock_jr()
				GameState.popup("Rock Jr. recovered", global_position + Vector2(0, -16))
				queue_free()
				return
	queue_redraw()


func _land() -> void:
	flying = false
	dir = Vector2.ZERO
	pickup_lock = maxf(pickup_lock, 0.35)
	queue_redraw()


func _draw() -> void:
	var alpha := 1.0
	if pickup_lock > 0.0 and int(pickup_lock * 8.0) % 2 == 0:
		alpha = 0.35
	var rock := PackedVector2Array([
		Vector2(-7, 3), Vector2(-5, -5), Vector2(2, -8),
		Vector2(8, -2), Vector2(7, 5), Vector2(0, 8),
	])
	draw_colored_polygon(rock, Color(0.55, 0.55, 0.6, alpha))
	draw_polyline(rock, Color(0.25, 0.25, 0.3, alpha), 1.0)
	draw_line(Vector2(-3, -3), Vector2(2, -5), Color(0.8, 0.8, 0.85, alpha), 1.0)
