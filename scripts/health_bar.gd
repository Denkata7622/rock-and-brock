extends Control
# Segmented player health bar for the bottom-left HUD corner.
# One cell = one HP. The bar is built for the 7-cell ceiling (3 base cells plus four
# relic blessings), so the player can read exactly how much of the cap they have earned.

const BAR_BG := Color(0.035, 0.04, 0.055, 0.97)
const BAR_EMPTY := Color(0.12, 0.065, 0.08, 1.0)
const BAR_FILL := Color(0.82, 0.16, 0.2, 1.0)
const BAR_LOW := Color(0.96, 0.38, 0.12, 1.0)
const GHOST := Color(0.98, 0.72, 0.32, 0.5)
const FRAME := Color(0.35, 0.33, 0.36, 0.95)
const TEXT := Color(0.97, 0.95, 0.89)
const CELL_GAP := 2.0
const DISPLAY_CELLS := 7   # 3 base cells + 4 relic cells; locked cells stay visible

var hp := 3
var max_hp := 3
var _ghost_hp := 3.0
var _flash := 0.0
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_hp = float(hp)


func set_health(value: int, maximum: int, animate: bool = true) -> void:
	var new_max := clampi(maximum, 1, 7)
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

	var units := DISPLAY_CELLS
	var cell_w := (inner.size.x - CELL_GAP * float(units - 1)) / float(units)
	var fill_col := BAR_LOW if hp <= 1 else BAR_FILL
	if hp <= 1 and hp > 0:
		fill_col = fill_col.lightened(0.08 + 0.08 * sin(_pulse * 6.5))

	for i in range(units):
		var x := inner.position.x + float(i) * (cell_w + CELL_GAP)
		var cell := Rect2(Vector2(x, inner.position.y), Vector2(cell_w, inner.size.y))
		# empty socket
		draw_rect(cell, Color(0.06, 0.05, 0.065, 0.95))
		if i >= max_hp:
			# locked cells: the 7-cell cap is always legible, even before the relics
			draw_rect(cell, Color(0.035, 0.03, 0.04, 0.95))
			draw_line(cell.position + Vector2(3, cell.size.y - 3),
				cell.end - Vector2(3, 3), Color(0.2, 0.17, 0.19, 0.65), 1.0)
			continue
		# amber damage trail
		if _ghost_hp > float(i):
			var ghost_w := cell_w * clampf(_ghost_hp - float(i), 0.0, 1.0)
			draw_rect(Rect2(cell.position, Vector2(ghost_w, cell.size.y)), GHOST)
		# filled cell
		if hp > i:
			draw_rect(cell, fill_col)
			draw_rect(Rect2(cell.position, Vector2(cell.size.x, maxf(cell.size.y * 0.3, 1.0))),
				Color(1, 1, 1, 0.16))
			draw_rect(cell, fill_col.darkened(0.35), false, 1.0)
		else:
			draw_rect(cell, Color(0.22, 0.1, 0.12, 0.5), false, 1.0)
		# a subtle relic notch on cells above the base 3
		if i >= 3:
			draw_circle(Vector2(cell.get_center().x, cell.end.y - 3.0), 1.3,
				Color(0.98, 0.84, 0.4, 0.85))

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
