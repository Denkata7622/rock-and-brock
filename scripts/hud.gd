extends CanvasLayer
# Built entirely in code, created by level.gd. No scene needed.

var room_title := ""
var dial_label: Label
var charges_label: Label
var bar: ProgressBar


func _ready() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(8, 4)
	add_child(box)

	var title := Label.new()
	title.text = room_title
	box.add_child(title)

	dial_label = Label.new()
	box.add_child(dial_label)

	bar = ProgressBar.new()
	bar.min_value = 1
	bar.max_value = 11
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 10)
	box.add_child(bar)

	charges_label = Label.new()
	box.add_child(charges_label)

	var hint := Label.new()
	hint.text = "WASD move | E/F crank | hold Q grab | R restart"
	hint.position = Vector2(8, 340)
	hint.modulate = Color(1, 1, 1, 0.6)
	add_child(hint)

	GameState.dial_changed.connect(_on_dial)
	GameState.charges_changed.connect(_on_charges)
	_on_dial(GameState.dial)
	_on_charges(GameState.charges)


func _on_dial(v: int) -> void:
	dial_label.text = "DIAL %d  (limit %d)" % [v, GameState.max_dial]
	bar.value = v


func _on_charges(v: int) -> void:
	charges_label.text = "Charges: %d" % v
