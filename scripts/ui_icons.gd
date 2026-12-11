class_name UIIcons
extends RefCounted
# Shared procedural icons for HUD/inventory drawing. Keeping these in one place means the
# key in the HUD, the key in a slot and the key on a pickup all look the same.


static func draw_key(canvas: CanvasItem, center: Vector2, color: Color,
		icon_scale: float = 1.0) -> void:
	var s := icon_scale
	var dark := color.darkened(0.55)
	# bow (the handle end)
	canvas.draw_rect(Rect2(center + Vector2(-11, -10) * s, Vector2(10, 10) * s), color)
	canvas.draw_rect(Rect2(center + Vector2(-8, -7) * s, Vector2(4, 4) * s), dark)
	# shaft and teeth
	canvas.draw_rect(Rect2(center + Vector2(0, -6) * s, Vector2(13, 3) * s), color)
	canvas.draw_rect(Rect2(center + Vector2(7, -3) * s, Vector2(3, 6) * s), color)
	canvas.draw_rect(Rect2(center + Vector2(11, -3) * s, Vector2(2, 4) * s), color)
	# a small highlight so the icon reads at HUD size
	canvas.draw_rect(Rect2(center + Vector2(-10, -9) * s, Vector2(4, 2) * s),
		Color(1, 1, 1, 0.25))


static func draw_torch(canvas: CanvasItem, center: Vector2, lit: bool = true,
		icon_scale: float = 1.0) -> void:
	var s := icon_scale
	# handle
	canvas.draw_rect(Rect2(center + Vector2(-2, 0) * s, Vector2(4, 12) * s),
		Color(0.36, 0.24, 0.14))
	canvas.draw_rect(Rect2(center + Vector2(-5, -1) * s, Vector2(10, 3) * s),
		Color(0.52, 0.37, 0.22))
	if not lit:
		canvas.draw_circle(center + Vector2(0, -4) * s, 2.2 * s, Color(0.18, 0.15, 0.14))
		return
	# glow + flame
	canvas.draw_circle(center + Vector2(0, -7) * s, 8.0 * s, Color(1.0, 0.55, 0.15, 0.13))
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-5, -3) * s,
		center + Vector2(0, -14) * s,
		center + Vector2(5, -3) * s,
	]), Color(1.0, 0.48, 0.08))
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-2, -3) * s,
		center + Vector2(0, -10) * s,
		center + Vector2(2.5, -3) * s,
	]), Color(1.0, 0.86, 0.4))


static func draw_loot(canvas: CanvasItem, center: Vector2, item_id: String) -> void:
	var def: Dictionary = GameState.LOOT_ITEMS.get(item_id, {})
	var c := Color(def.get("color", Color(0.8, 0.8, 0.85)))
	match item_id:
		"scrap":
			# a bundle of bent bars
			canvas.draw_line(center + Vector2(-9, 6), center + Vector2(6, -7), c, 3.0)
			canvas.draw_line(center + Vector2(-6, 9), center + Vector2(9, -3), c.darkened(0.2), 2.0)
			canvas.draw_line(center + Vector2(-10, 0), center + Vector2(2, 9), c.lightened(0.15), 2.0)
			canvas.draw_circle(center + Vector2(7, -8), 2.0, Color(1, 1, 1, 0.3))
		"bone_charm":
			# a small soul charm on a cord (icon intentionally unchanged)
			canvas.draw_line(center + Vector2(-7, -10), center + Vector2(7, -10),
				Color(0.55, 0.45, 0.32), 1.5)
			canvas.draw_rect(Rect2(center + Vector2(-3, -8), Vector2(6, 12)), c)
			canvas.draw_circle(center + Vector2(-4, -9), 3.0, c)
			canvas.draw_circle(center + Vector2(4, -9), 3.0, c)
			canvas.draw_circle(center + Vector2(-4, 6), 3.0, c.darkened(0.08))
			canvas.draw_circle(center + Vector2(4, 6), 3.0, c.darkened(0.08))
		"relic_shard":
			# a blue crystal splinter with a glow
			canvas.draw_circle(center, 11.0, Color(c, 0.16))
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -11), center + Vector2(8, -1),
				center + Vector2(3, 10), center + Vector2(-7, 5), center + Vector2(-8, -3),
			]), c)
			canvas.draw_line(center + Vector2(-2, -7), center + Vector2(2, 4),
				Color(1, 1, 1, 0.55), 1.5)
		"bandage":
			canvas.draw_rect(Rect2(center + Vector2(-9, -7), Vector2(18, 14)),
				Color(0.92, 0.88, 0.78))
			canvas.draw_rect(Rect2(center + Vector2(-2, -7), Vector2(4, 14)),
				Color(0.8, 0.15, 0.15))
			canvas.draw_rect(Rect2(center + Vector2(-8, -2), Vector2(16, 4)),
				Color(0.8, 0.15, 0.15))
		"flask":
			canvas.draw_rect(Rect2(center + Vector2(-3, -11), Vector2(6, 5)),
				Color(0.45, 0.35, 0.3))
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-8, -6), center + Vector2(8, -6),
				center + Vector2(6, 10), center + Vector2(-6, 10),
			]), Color(0.35, 0.55, 0.35))
			canvas.draw_rect(Rect2(center + Vector2(-6, 2), Vector2(12, 7)),
				Color(0.45, 0.95, 0.45))
		_:
			canvas.draw_circle(center, 8.0, c)


static func draw_accessory(canvas: CanvasItem, center: Vector2, accessory_id: String) -> void:
	var def: Dictionary = GameState.accessory_def(accessory_id)
	var c := Color(def.get("color", Color(0.9, 0.8, 0.4)))
	if GameState.accessory_slot(accessory_id) == "necklace":
		canvas.draw_arc(center + Vector2(0, -3), 9.0, 0.15, PI - 0.15, 20, c, 1.5)
		canvas.draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, 3), center + Vector2(5, 8),
			center + Vector2(0, 14), center + Vector2(-5, 8),
		]), c)
		canvas.draw_circle(center + Vector2(-1, 7), 1.4, Color(1, 1, 1, 0.6))
	else:
		canvas.draw_arc(center + Vector2(0, 2), 8.0, 0.0, TAU, 24, c, 2.4)
		canvas.draw_circle(center + Vector2(0, -6), 3.6, c)
		canvas.draw_circle(center + Vector2(-1, -7), 1.2, Color(1, 1, 1, 0.7))
