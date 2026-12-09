extends CanvasLayer
# Cinematic partial darkness.
#
# A full-screen shader overlay sits above the world (layer 5) and below the HUD (layer 10).
# It darkens everything, adds a soft vignette, and cuts out light pools around:
#   - the player (a small, warm light so you can always read your own tile)
#   - the player's carried torch (a wider pool while GameState.torch_lit is true)
#   - every wall torch (decor kind 1, in the "torch" group), with a slow flicker
#   - anything else that joins the "torch" group
#
# Turn it off in Settings > Mood lighting for a flat, fully readable map.

const MAX_LIGHTS := 32
const PLAYER_LIGHT_TILES := 4.2
const CARRIED_LIGHT_TILES := 7.2
const TORCH_LIGHT_TILES := 5.2

const SHADER_CODE := """
shader_type canvas_item;
render_mode unshaded;

uniform float ambient : hint_range(0.0, 1.0) = 0.74;
uniform float vignette : hint_range(0.0, 1.5) = 0.62;
uniform vec2 screen_size = vec2(800.0, 450.0);
uniform vec2 map_center = vec2(0.4, 0.391111);   // 640x352 room inside 800x450
uniform vec3 shade_color : source_color = vec3(0.020, 0.018, 0.034);
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform vec4 lights[32];
uniform int light_count = 0;

float light_pool(vec2 px) {
	float lit = 0.0;
	for (int i = 0; i < 32; i++) {
		if (i >= light_count) {
			break;
		}
		vec4 l = lights[i];
		float radius = max(l.z, 1.0);
		float d = distance(px, l.xy) / radius;
		lit += l.w * (1.0 - smoothstep(0.10, 1.0, d));
	}
	return clamp(lit, 0.0, 1.0);
}

void fragment() {
	vec2 px = UV * screen_size;
	float lit = light_pool(px);
	vec2 from_center = UV - map_center;
	float vg = smoothstep(0.28, 0.86, length(from_center * vec2(1.22, 1.0)));
	float dark = ambient * (1.0 - lit * 0.95) + vignette * vg * (1.0 - lit * 0.7);
	dark = clamp(dark, 0.0, 0.93);
	vec3 tint = mix(shade_color, vec3(0.14, 0.02, 0.012), heat * 0.55);
	COLOR = vec4(tint, dark);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _lights := PackedVector4Array()
var _time := 0.0
var _screen := Vector2(800, 450)


func _ready() -> void:
	layer = 5    # world < darkness < HUD (hud.gd sets layer 10)
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.color = Color(1, 1, 1, 1)

	var shader := Shader.new()
	shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect.material = _mat
	add_child(_rect)

	_lights.resize(MAX_LIGHTS)
	_mat.set_shader_parameter("lights", _lights)
	_mat.set_shader_parameter("light_count", 0)


func _process(delta: float) -> void:
	if not Settings.lighting:
		_rect.visible = false
		return
	_rect.visible = true
	_time += delta

	var view_size := get_viewport().get_visible_rect().size
	if view_size != _screen and view_size.x > 0.0 and view_size.y > 0.0:
		_screen = view_size
		_mat.set_shader_parameter("screen_size", _screen)

	var xform := get_viewport().get_canvas_transform()
	var zoom := maxf(xform.get_scale().x, 0.01)
	var tile_px := float(GameState.TILE) * zoom

	var count := 0
	var player = get_tree().get_first_node_in_group("player")
	if player != null and count < MAX_LIGHTS:
		var p: Vector2 = xform * player.global_position
		var torch_on: bool = GameState.has_torch and GameState.torch_lit
		var radius := CARRIED_LIGHT_TILES if torch_on else PLAYER_LIGHT_TILES
		var strength := 0.95
		if torch_on:
			# carried flame: a little brighter and gently breathing
			strength = 0.97 + 0.02 * sin(_time * 9.3) + 0.01 * sin(_time * 23.0)
		_lights[count] = Vector4(p.x, p.y, tile_px * radius, strength)
		count += 1

	for torch in get_tree().get_nodes_in_group("torch"):
		if count >= MAX_LIGHTS:
			break
		if not (torch is Node2D) or torch.is_queued_for_deletion():
			continue
		var t: Vector2 = xform * torch.global_position
		var phase := float(torch.get_instance_id() % 97) * 0.37
		var flicker := 0.92 + 0.08 * sin(_time * 5.6 + phase) + 0.02 * sin(_time * 17.0 + phase)
		_lights[count] = Vector4(t.x, t.y, tile_px * TORCH_LIGHT_TILES, flicker)
		count += 1

	_mat.set_shader_parameter("lights", _lights)
	_mat.set_shader_parameter("light_count", count)
	_mat.set_shader_parameter("heat", float(GameState.dial - GameState.MIN_DIAL)
		/ float(GameState.MAX_DIAL - GameState.MIN_DIAL))
