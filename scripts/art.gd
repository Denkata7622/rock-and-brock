@tool
extends Node

const ART_DIR := "res://assets/art/"
const PACK_DIR := "res://assets/free-2d-top-down-pixel-dungeon-asset-pack/PNG/"
const DECOR_NAMES := [
	"shield", "torch", "rubble", "crate", "pillar", "barrel", "pot", "clay_pot", "gold", "ladder",
]
const SOLDIER_IDLE := preload(
	"res://assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Characters(100x100 split)/Soldier/Soldier/Soldier_Idle.png")
const SOLDIER_REGION := Rect2(41, 38, 17, 22)

var _cache := {}
var _pack_cache := {}


func texture(relative_path: String) -> Texture2D:
	if _cache.has(relative_path):
		return _cache[relative_path]
	var path := ART_DIR + relative_path
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_cache[relative_path] = tex
	return tex


func item_texture(item_id: String) -> Texture2D:
	return texture("items/%s.png" % item_id)


func decor_texture(kind: int) -> Texture2D:
	if kind < 0 or kind >= DECOR_NAMES.size():
		return null
	return texture("decor/%s.png" % DECOR_NAMES[kind])


func floor_texture(dark: bool) -> Texture2D:
	return texture("floor_dark.png" if dark else "floor_light.png")


func wall_texture() -> Texture2D:
	return texture("wall.png")


func pack_texture(sheet_name: String) -> Texture2D:
	if _pack_cache.has(sheet_name):
		return _pack_cache[sheet_name]
	var path := PACK_DIR + sheet_name + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_pack_cache[sheet_name] = tex
	return tex


func draw_pack(canvas: CanvasItem, sheet_name: String, region: Rect2, dest: Rect2,
		modulate: Color = Color.WHITE) -> bool:
	var tex := pack_texture(sheet_name)
	if tex == null:
		return false
	canvas.draw_texture_rect_region(tex, dest, region, modulate)
	return true


func draw_soldier(canvas: CanvasItem, dest: Rect2, modulate: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(SOLDIER_IDLE, dest, SOLDIER_REGION, modulate)
