extends Control
# Bottom-center hotbar: Remote, Rock Jr., Bandage, Torch. Number keys use the slots and
# clicking a slot works too. The torch slot toggles the carried torch on and off.

const SlotScript := preload("res://scripts/item_slot.gd")
const SLOT_COUNT := 4
const SLOT_SIZE := 40.0
const SLOT_STEP := 46.0

var slots: Array = []
var selected := 0


func _ready() -> void:
	var width := SLOT_STEP * (SLOT_COUNT - 1) + SLOT_SIZE + 10.0
	custom_minimum_size = Vector2(width, 44)
	size = Vector2(width, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in SLOT_COUNT:
		var slot := SlotScript.new()
		slot.hotkey = str(i + 1)
		slot.position = Vector2(i * SLOT_STEP, 0)
		slot.pressed.connect(func(_s): _on_slot_pressed(i))
		add_child(slot)
		slot.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		slots.append(slot)
	select(0)


func _on_slot_pressed(index: int) -> void:
	select(index)
	if index == 3:
		GameState.toggle_torch()


func select(index: int) -> void:
	selected = clampi(index, 0, slots.size() - 1)
	for i in slots.size():
		slots[i].set_selected(i == selected)


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var remote_cd := GameState.remote_cd
	slots[0].set_item("remote", "remote", 1 if GameState.has_remote else 0)
	slots[0].set_cooldown(remote_cd / GameState.REMOTE_COOLDOWN,
		"%ds" % ceili(remote_cd) if remote_cd > 0.0 else "")

	var rock_ready: bool = GameState.rock_jr_ready
	slots[1].set_item("rock_jr", "rock_jr", 1 if rock_ready else 0)
	slots[1].set_cooldown(0.0 if rock_ready else 1.0, "" if rock_ready else "lost")

	var bandages := GameState.item_count("bandage")
	slots[2].set_item("bandage", "bandage", bandages)
	slots[2].set_cooldown(0.0, "")
	slots[2].modulate.a = 0.45 if bandages <= 0 else 1.0

	slots[3].set_item("torch", "torch", 1 if GameState.has_torch else 0)
	slots[3].set_cooldown(0.0, "")
	slots[3].set_lit(GameState.torch_lit)
	slots[3].modulate = (Color(1.0, 0.95, 0.82) if GameState.torch_lit
		else Color(0.76, 0.76, 0.82))


func _draw() -> void:
	var w := SLOT_STEP * (SLOT_COUNT - 1) + SLOT_SIZE + 10.0
	draw_rect(Rect2(Vector2(-5, 0), Vector2(w, 45)), Color(0.03, 0.03, 0.05, 0.55))
	draw_rect(Rect2(Vector2(-5, 0), Vector2(w, 45)), Color(0.4, 0.4, 0.46, 0.5), false, 1.0)
