extends Control
# Scene: MainMenu (Control) with this script. Nothing else needed.
# For Haida's art: add a TextureRect as the FIRST child, Layout > Full Rect.

const SettingsMenu := preload("res://scripts/settings_menu.gd")

var settings_menu


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    center.add_child(box)

    var title := Label.new()
    title.text = "ROCK & BROCK"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 32)
    box.add_child(title)

    var hardcore_label := Label.new()
    hardcore_label.name = "HardcoreLabel"
    hardcore_label.text = "HARDCORE - Ultra Hard, death restarts the run"
    hardcore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hardcore_label.add_theme_font_size_override("font_size", 11)
    hardcore_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))
    hardcore_label.visible = Settings.is_hardcore()
    box.add_child(hardcore_label)

    var continue_button: Button = null
    if GameState.has_save():
        var room := GameState.saved_room_index() + 1
        continue_button = Button.new()
        continue_button.text = "Continue  (room %d of %d)" % [room, GameState.levels.size()]
        continue_button.pressed.connect(_on_continue)
        box.add_child(continue_button)

    var play := Button.new()
    play.text = "New game" if continue_button != null else "Play"
    play.pressed.connect(_on_play)
    box.add_child(play)

    var settings := Button.new()
    settings.text = "Settings"
    settings.pressed.connect(_on_settings)
    box.add_child(settings)

    if not OS.has_feature("web"):
        var quit := Button.new()
        quit.text = "Quit"
        quit.pressed.connect(func(): get_tree().quit())
        box.add_child(quit)

    settings_menu = SettingsMenu.new()
    add_child(settings_menu)
    settings_menu.closed.connect(_on_settings_closed)
    _focus_first()


func _on_settings_closed() -> void:
    var label := find_child("HardcoreLabel", true, false) as Label
    if label != null:
        label.visible = Settings.is_hardcore()
    _focus_first()


func _focus_first() -> void:
    var buttons := []
    for child in get_children():
        if child is CenterContainer:
            for inner in child.get_children():
                for button in inner.get_children():
                    if button is Button:
                        buttons.append(button)
    if not buttons.is_empty():
        buttons[0].grab_focus()


func _on_play() -> void:
    Music.start()
    GameState.start_game()


func _on_continue() -> void:
    Music.start()
    if not GameState.load_run():
        GameState.start_game()


func _on_settings() -> void:
    settings_menu.open()

