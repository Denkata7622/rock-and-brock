extends StaticBody2D
# Scene: Chest (StaticBody2D) > Sprite2D, CollisionShape2D (28x28)
# Walk into it to open it. Set Loot + Amount in the Inspector.
#   STAMINA  +amount stamina (this room)
#   HEAL     +amount hp (this room)
#   KEY      a key for a gold door (this room)
#   MAX_HP   legacy slot: now a stamina surge (max HP is relic-only)
#   BANDAGE  +amount bandages (heal 1 hp each)
#   FLASK    +amount stamina flasks (restore stamina)
#   CACHE    secret-room payout: 2 bandages + 1 flask + 40 stamina. One-time per run.
# Hide chests behind breakable walls, doors and enemies to reward exploring.
#
# Art: closed/open chest components from the free CraftPix Tiled object atlas.

enum Loot { STAMINA, HEAL, KEY, MAX_HP, BANDAGE, FLASK, CACHE }

@export var loot: Loot = Loot.STAMINA
@export var amount := 2

var opened := false
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("chest")
	global_position = GameState.snap(global_position)
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite != null:
		_sprite.region_enabled = true
		_sprite.region_rect = Rect2(0, 128, 32, 32)
	if (loot == Loot.MAX_HP or loot == Loot.CACHE) and GameState.opened_chests.has(_id()):
		opened = true
		_show_open()


func _id() -> String:
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene else ""
	return path + ":" + str(name)


func open() -> void:
	if opened:
		return
	opened = true
	_show_open()
	match loot:
		Loot.STAMINA:
			GameState.add_stamina(amount * 4.0)
			_popup("+%d stamina" % (amount * 4))
		Loot.HEAL:
			GameState.heal(amount)
			_popup("+%d hp" % amount)
		Loot.KEY:
			GameState.add_key("gold")
			_popup("Gold key!")
		Loot.MAX_HP:
			GameState.add_stamina(amount * 15.0)
			_popup("+%d stamina" % (amount * 15))
		Loot.BANDAGE:
			GameState.add_item("bandage", amount)
			_popup("+%d bandage" % amount)
		Loot.FLASK:
			GameState.add_item("flask", amount)
			_popup("+%d stamina flask" % amount)
		Loot.CACHE:
			GameState.add_item("bandage", 2)
			GameState.add_item("flask", 1)
			GameState.add_stamina(40.0)
			GameState.opened_chests[_id()] = true
			GameState.save_run()
			_popup("Secret cache: +2 bandage, +1 flask")


func _show_open() -> void:
	if _sprite != null:
		# The open frame shows the lid up and the cache glowing inside.
		_sprite.region_rect = Rect2(64, 128, 32, 32)
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.06)
	tw.tween_property(self, "scale", Vector2.ONE, 0.10)


func _popup(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(-24, -30)
	l.z_index = 10
	add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", -54.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)
