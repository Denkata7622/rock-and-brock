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

    var play := Button.new()
    play.text = "Play"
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
    settings_menu.closed.connect(func(): play.grab_focus())

    play.grab_focus()


func _on_play() -> void:
    Music.start()
    GameState.start_game()


func _on_settings() -> void:
    settings_menu.open()

