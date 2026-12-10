extends Control
# Character paper-doll for the inventory: the player shown full-figure on a plinth with
# the equipped necklace and rings glinting on the body. It is purely cosmetic; the real
# equipment slots live in inventory_ui.gd around it.

const PLAYER_TEX := preload("res://player_1.png")
# The player portrait has a lot of transparent padding; only draw the figure's pixels.
const CONTENT := Rect2(183, 148, 125, 194)

# Where the jewellery glints sit on the drawn figure: collar, then both hands.
const ANCHORS := {
	"necklace": Vector2(0.5, 0.33),
	"ring1": Vector2(0.14, 0.58),
	"ring2": Vector2(0.86, 0.54),
}


func _ready() -> void:
	custom_minimum_size = Vector2(150, 148)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	# soft vignette + plinth so the figure reads as a character screen
	draw_rect(Rect2(Vector2(0, 0), size), Color(0.07, 0.065, 0.085, 0.85))
	draw_rect(Rect2(Vector2(0, 0), size), Color(0.3, 0.26, 0.2, 0.55), false, 1.0)
	var plinth_y := h - 18.0
	draw_rect(Rect2(Vector2(w * 0.14, plinth_y), Vector2(w * 0.72, 7)), Color(0.19, 0.18, 0.21))
	draw_rect(Rect2(Vector2(w * 0.14, plinth_y), Vector2(w * 0.72, 7)),
		Color(0.55, 0.47, 0.34, 0.7), false, 1.0)

	# full figure, cropped to the character and stood on the plinth
	var char_h := minf(h - 34.0, 132.0)
	var char_w := char_h * CONTENT.size.x / CONTENT.size.y
	var foot := plinth_y - 2.0
	var body := Rect2(Vector2((w - char_w) / 2.0, foot - char_h), Vector2(char_w, char_h))
	draw_texture_rect_region(PLAYER_TEX, body, CONTENT)

	# equipped jewellery glints on the body
	for key in ["necklace", "ring1", "ring2"]:
		var id := str(GameState.equipped.get(key, ""))
		if id.is_empty():
			continue
		var def: Dictionary = GameState.accessory_def(id)
		var col := Color(def.get("color", Color(1.0, 0.85, 0.4)))
		var p := body.position + body.size * Vector2(ANCHORS[key])
		draw_circle(p, 7.0, Color(col, 0.18))
		draw_circle(p, 2.6, col)
		draw_circle(p, 1.1, Color(1, 1, 1, 0.8))
