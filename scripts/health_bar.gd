extends Control
# Segmented player health bar for the bottom-left HUD corner.
# Replaces the old "HP 3/4" text line: the same numbers are drawn inside the bar, plus a
# readable one-cell-per-HP readout. Losing HP flashes the bar and leaves a short amber
# trail behind the missing cell.

const BAR_BG := Color(0.035, 0.04, 0.055, 0.97)
const BAR_EMPTY := Color(0.14, 0.075, 0.09, 1.0)
const BAR_FILL := Color(0.82, 0.16, 0.2, 1.0)
const BAR_LOW := Color(0.96, 0.38, 0.12, 1.0)
const GHOST := Color(0.98, 0.72, 0.32, 0.55)
const FRAME := Color(0.32, 0.33, 0.39, 0.9)
const TEXT := Color(0.96, 0.94, 0.88)

var hp := 3
var max_hp := 4
var _ghost_hp := 3.0
var _flash := 0.0
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_hp = float(hp)


func set_health(value: int, maximum: int, animate: bool = true) -> void:
	var new_max := maxi(maximum, 1)
	var new_hp := clampi(value, 0, new_max)
	if not animate:
		_ghost_hp = float(new_hp)
	elif new_hp < hp:
		_flash = 1.0
	hp = new_hp
	max_hp = new_max
	_ghost_hp = clampf(_ghost_hp, 0.0, float(max_hp))
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	var changed := false
	if not is_equal_approx(_ghost_hp, float(hp)):
		_ghost_hp = move_toward(_ghost_hp, float(hp), delta * 7.0)
		changed = true
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 3.2, 0.0)
		changed = true
	if changed or (hp <= 1 and hp > 0):
		queue_redraw()


func _draw() -> void:
	var outer := Rect2(Vector2.ZERO, size)
	draw_rect(outer, BAR_BG)
	var pad := 2.0
	var inner := Rect2(Vector2(pad, pad), size - Vector2(pad, pad) * 2.0)
	draw_rect(inner, BAR_EMPTY)

	var max_units := float(max_hp)
	var unit_w := inner.size.x / max_units

	# amber trail left behind by damage
	var ghost_w := inner.size.x * clampf(_ghost_hp / max_units, 0.0, 1.0)
	if ghost_w > 0.0:
		draw_rect(Rect2(inner.position, Vector2(ghost_w, inner.size.y)), GHOST)

	var fill_col := BAR_LOW if hp <= 1 else BAR_FILL
	if hp <= 1 and hp > 0:
		fill_col.a = 0.7 + 0.3 * sin(_pulse * 6.5)
	var fill_w := inner.size.x * clampf(float(hp) / max_units, 0.0, 1.0)
	if fill_w > 0.0:
		draw_rect(Rect2(inner.position, Vector2(fill_w, inner.size.y)), fill_col)
		draw_rect(Rect2(inner.position, Vector2(fill_w, maxf(inner.size.y * 0.34, 1.0))),
			Color(1, 1, 1, 0.13))

	# one notch per HP cell
	for i in range(1, max_hp):
		var x := inner.position.x + unit_w * i
		draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y),
			Color(0, 0, 0, 0.6), 1.0)

	if _flash > 0.0:
		draw_rect(inner, Color(1.0, 0.86, 0.8, 0.3 * _flash))
	draw_rect(outer, FRAME, false, 1.0)

	var font := ThemeDB.fallback_font
	var text := "HP %d/%d" % [hp, max_hp]
	var pos := Vector2(inner.position.x + 5.0, inner.position.y + inner.size.y * 0.5 + 3.5)
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(0, 0, 0, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT)
