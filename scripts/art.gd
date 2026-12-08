extends Node
# Optional art override library. Drop PNGs into assets/art/ and they are picked up
# automatically; missing files fall back to the procedural placeholder drawings.

const ART_DIR := "res://assets/art/"
const DECOR_NAMES := [
	"banner", "torch", "bones", "crate", "statue", "cobweb", "chains", "rug", "pillar",
]

var _cache := {}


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
