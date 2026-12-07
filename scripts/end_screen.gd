extends Control
# Scene: EndScreen (Control) with this script.


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    center.add_child(box)

    var title := Label.new()
    title.text = "You cranked it to 11.\nThanks for playing!"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    box.add_child(title)

    var back := Button.new()
    back.text = "Main menu"
    back.pressed.connect(GameState.go_menu)
    box.add_child(back)
    back.grab_focus()
