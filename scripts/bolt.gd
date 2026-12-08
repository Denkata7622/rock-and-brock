extends Node2D
# Projectile (used by enemies, turrets and bosses). Created in code, no scene needed.
# Stops at walls and at the BOULDER. Hurts the player.

var dir := Vector2.RIGHT
var speed := 150.0
var damage := 1
var life := 4.0
var color := Color(1.0, 0.8, 0.2)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, color)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var to := global_position + dir * speed * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, to, 1)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		queue_free()
		return
	if GameState.node_at("boulder", to) != null:
		queue_free()
		return
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead and GameState.same_room(global_position, p.global_position) \
			and p.global_position.distance_to(to) < 12.0:
		if p.invuln <= 0.0 and GameState.try_parry():
			queue_free()
			return
		p.hurt(damage)
		queue_free()
		return
	global_position = to
