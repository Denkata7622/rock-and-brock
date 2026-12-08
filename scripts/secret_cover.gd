extends Node2D
# Covers a secret alcove with wall tiles until its secret is discovered.
# Place at the centre of the covered area and set Size Tiles (default 3x3).

const WALL_TEXTURE := preload("res://scenes/levels/icon.svg")

@export var secret_id := ""
@export var size_tiles := Vector2i(3, 3)


func _ready() -> void:
	if secret_id.is_empty():
		secret_id = name
	z_index = 5
	if GameState.has_secret(secret_id):
		queue_free()
		return
	GameState.secrets_changed.connect(_on_secrets_changed)
	queue_redraw()


func _on_secrets_changed(_count: int) -> void:
	if not GameState.has_secret(secret_id):
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.finished.connect(queue_free)


func _draw() -> void:
	var origin := -Vector2(size_tiles) * GameState.TILE / 2.0
	for y in size_tiles.y:
		for x in size_tiles.x:
			draw_texture_rect_region(
				WALL_TEXTURE,
				Rect2(origin + Vector2(x, y) * GameState.TILE, Vector2(GameState.TILE, GameState.TILE)),
				Rect2(96, 32, 32, 32))
