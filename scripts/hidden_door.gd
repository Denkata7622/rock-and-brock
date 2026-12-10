extends StaticBody2D
# A secret door disguised as a normal wall tile.
#   lever / pressure-plate doors: set link_id and leave needs_key off. These follow their
#   mechanism: they slide open when the linked lever or plate fires and slide shut again
#   when the weight leaves the plate (or the lever's hold time runs out). Once the secret
#   is discovered the journal keeps the entry, but the door is re-armed on every visit.
#   keyed secret doors: set needs_key = true and key_id to bone/silver/ember. These are
#   sold by the smuggler and persist between rooms; unlocking one is permanent.
# The sprite uses the same wall texture as the tileset, so it blends in.

@export var link_id := "secret"
@export var secret_id := ""
@export var secret_name := "Hidden chamber"
@export var needs_key := false
@export var key_id := "bone"

const CLOSE_RETRY := 0.25

var opened := false
var unlocked := false
var _tween: Tween


func _ready() -> void:
	if secret_id.is_empty():
		secret_id = name
	if needs_key:
		# A locked secret door must not be opened by a lever or plate sharing its link.
		add_to_group("hidden_door")
		add_to_group("locked_secret")
	else:
		add_to_group("door_" + link_id)
		add_to_group("hidden_door")
	global_position = GameState.snap(global_position)
	if needs_key and GameState.has_secret(secret_id):
		# A keyed door stays open for good: the key was spent, so leave the wall gap.
		opened = true
		queue_free()


# Called by player.gd when the player tries to step into this wall tile.
func try_open() -> bool:
	if opened:
		return true
	if needs_key and not unlocked:
		if not GameState.use_key(key_id):
			return false
		unlocked = true
	open()
	return true


# Called by the linked lever / pressure plate.
func open() -> void:
	if opened:
		return
	if needs_key and not unlocked:
		return
	opened = true
	if GameState.discover_secret(secret_id, secret_name):
		GameState.popup("Secret discovered: " + secret_name, global_position + Vector2(0, -20))
	_set_solid(false)
	_fade_to(0.0, 0.25)


# Called by the linked plate when its weight leaves, and by a timed lever when it resets.
# Plate/lever doors genuinely close again; keyed doors never do.
func close() -> void:
	if not opened or needs_key:
		return
	if _blocked():
		# Never squash the player — or anything else — inside the doorway. Retry shortly.
		var t := create_tween()
		t.tween_interval(CLOSE_RETRY)
		t.tween_callback(close)
		return
	opened = false
	_set_solid(true)
	_fade_to(1.0, 0.2)


func _blocked() -> bool:
	var here := GameState.tile_of(global_position)
	var p = get_tree().get_first_node_in_group("player")
	if p != null:
		# tile based, not radius based: a player half-way into the doorway is still inside
		if GameState.tile_of(p.global_position) == here:
			return true
		if p.moving and GameState.tile_of(p.step_target) == here:
			return true
	var b = get_tree().get_first_node_in_group("boulder")
	if b != null:
		if GameState.tile_of(b.global_position) == here:
			return true
		if b.moving and b._move_to_tile == here:
			return true
	return GameState.occupant_at(here, self) != null


func _set_solid(value: bool) -> void:
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", not value)


func _fade_to(alpha: float, time: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha, time)
