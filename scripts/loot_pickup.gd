extends Area2D
# A random enemy drop. Walk over it to collect.
#   kind "coins"  -> GameState.add_coins(amount)
#   any LOOT_ITEMS id (scrap, bone_charm, relic_shard, bandage, flask) -> backpack item
# The smuggler in the Cellar's secret room buys the material drops for coins.

@export var kind := "coins"
@export var amount := 1

var t := randf() * TAU


func _ready() -> void:
	add_to_group("loot")
	collision_layer = 0
	collision_mask = 1 << 1   # player
	global_position = GameState.snap(global_position)
	z_index = 1
	var has_shape := false
	for c in get_children():
		if c is CollisionShape2D:
			has_shape = true
	if not has_shape:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		cs.shape = circle
		add_child(cs)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var bob := roundf(sin(t * 4.0) * 2.0)
	var o := Vector2(0, bob)
	if kind == "coins":
		var coin_tex := Art.item_texture("coins")
		if coin_tex != null:
			draw_texture_rect(coin_tex, Rect2(o - Vector2(13, 13), Vector2(26, 26)), false)
			return
		for i in mini(maxi(amount, 1), 3):
			var off := Vector2(-4 + i * 4, 2 - i * 3)
			draw_circle(o + off, 6.0, Color(0.55, 0.42, 0.12, 0.25))
			draw_circle(o + off, 4.5, Color(0.95, 0.76, 0.22))
			draw_circle(o + off, 2.8, Color(1.0, 0.9, 0.5))
			draw_line(o + off + Vector2(-2, 0), o + off + Vector2(2, 0),
				Color(0.7, 0.52, 0.1), 1.0)
		return
	var tex := Art.item_texture(kind)
	if tex != null:
		draw_texture_rect(tex, Rect2(o - Vector2(13, 13), Vector2(26, 26)), false)
		return
	UIIcons.draw_loot(self, o, kind)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if kind == "coins":
		var gained := maxi(1, roundi(float(amount) * GameState.coin_mult()))
		GameState.add_coins(gained)
		GameState.popup("+%d coin%s" % [gained, "" if gained == 1 else "s"],
			global_position + Vector2(0, -14))
	else:
		GameState.add_item(kind, amount)
		GameState.popup("+%d %s" % [amount, GameState.loot_item_name(kind)],
			global_position + Vector2(0, -14))
	queue_free()
