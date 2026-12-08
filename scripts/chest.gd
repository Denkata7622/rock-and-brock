extends StaticBody2D
# Scene: Chest (StaticBody2D) > Sprite2D, CollisionShape2D (28x28)
# Walk into it to open it. Set Loot + Amount in the Inspector.
#   CHARGES  +amount crank charges (this room)
#   HEAL     +amount hp (this room)
#   KEY      a key for a gold door (this room)
#   MAX_HP   +amount max hp for the rest of the run (can only be taken once)
#   BANDAGE  +amount bandages (heal 1 hp each)
#   FLASK    +amount crank flasks (+1 charge each)
# Hide chests behind breakable walls, doors and enemies to reward exploring.

enum Loot { CHARGES, HEAL, KEY, MAX_HP, BANDAGE, FLASK }

@export var loot: Loot = Loot.CHARGES
@export var amount := 2

var opened := false


func _ready() -> void:
	add_to_group("chest")
	global_position = GameState.snap(global_position)
	if loot == Loot.MAX_HP and GameState.opened_chests.has(_id()):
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
		Loot.CHARGES:
			GameState.add_charges(amount)
			_popup("+%d charges" % amount)
		Loot.HEAL:
			GameState.heal(amount)
			_popup("+%d hp" % amount)
		Loot.KEY:
			GameState.add_key("gold")
			_popup("Gold key!")
		Loot.MAX_HP:
			GameState.add_max_hp(amount)
			GameState.opened_chests[_id()] = true
			_popup("+%d max hp" % amount)
		Loot.BANDAGE:
			GameState.add_item("bandage", amount)
			_popup("+%d bandage" % amount)
		Loot.FLASK:
			GameState.add_item("flask", amount)
			_popup("+%d crank flask" % amount)


func _show_open() -> void:
	modulate = Color(0.55, 0.55, 0.55)
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)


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
