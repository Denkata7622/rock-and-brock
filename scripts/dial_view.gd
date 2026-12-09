extends Control
# Rotary dial for the boulder's crank. 11 notches, needle swings to the current dial.

var dial := 1
var shown := 1.0

const START_ANGLE := 135.0
const END_ANGLE := 405.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial = GameState.dial
	shown = float(dial)
	GameState.dial_changed.connect(_on_dial)
	queue_redraw()


func _on_dial(value: int) -> void:
	dial = value
	queue_redraw()


func _process(delta: float) -> void:
	var target := float(dial)
	if absf(shown - target) > 0.01:
		shown = lerpf(shown, target, 1.0 - exp(-14.0 * delta))
		queue_redraw()
	elif shown != target:
		shown = target
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var radius: float = minf(size.x, size.y) * 0.42
	var font_size := 8 if size.x < 90.0 else (9 if size.x < 110.0 else 10)
	var t := clampf((shown - 1.0) / 10.0, 0.0, 1.0)
	var hot := Color(1, 1, 1).lerp(Color(1.0, 0.16, 0.08), t)
	var font := ThemeDB.fallback_font

	draw_circle(center, radius + 6.0, Color(0.04, 0.04, 0.06, 0.9))
	draw_circle(center, radius + 2.0, Color(0.12, 0.12, 0.15, 0.95))
	draw_arc(center, radius, deg_to_rad(START_ANGLE), deg_to_rad(END_ANGLE), 72, Color(0.5, 0.5, 0.56), 2.0)

	for i in 11:
		var f := float(i) / 10.0
		var a := deg_to_rad(lerpf(START_ANGLE, END_ANGLE, f))
		var dir := Vector2.from_angle(a)
		var major := i == 0 or i == 10
		var col := Color(1, 1, 1).lerp(Color(1.0, 0.2, 0.1), f)
		if major:
			col = Color(1.0, 0.85, 0.25) if i == 0 else Color(1.0, 0.12, 0.06)
		draw_line(center + dir * (radius - (9.0 if major else 6.0)),
			center + dir * radius, col, 2.0 if major else 1.0)
		var pos := center + dir * (radius - 16.0) + Vector2(-4, 4)
		draw_string(font, pos, str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color(0.88, 0.88, 0.92))

	var na := deg_to_rad(lerpf(START_ANGLE, END_ANGLE, t))
	var nd := Vector2.from_angle(na)
	draw_line(center, center + nd * (radius - 9.0), Color(0, 0, 0, 0.5), 5.0)
	draw_line(center, center + nd * (radius - 9.0), hot, 3.0)
	draw_circle(center, 7.0, Color(0.1, 0.1, 0.12))
	draw_circle(center, 4.0, hot)
	draw_circle(center, 2.0, Color(0.05, 0.05, 0.06))
