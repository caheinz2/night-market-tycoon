class_name EveningLight
extends RefCounted
## How light falls on the picture: the sky, which darkens through the evening,
## and the lamps on the lot, as bright as MarketSenses says they are.
##
## Shared by everything that is drawn on and around the lot. What stands takes
## the light of the ground it stands on, so its node must be at its foot and
## its picture moved into place with an offset.

## The sky's light at the start of the evening, halfway and at closing. Added
## to SolidModel.DUSK, which is already in the pictures.
const SKY: Array[Color] = [Color(1.0, 0.90, 0.94), Color(0.60, 0.57, 0.80), Color(0.40, 0.42, 0.68)]
## The colour that full light gives instead of the sky's. Brighter than any
## sky, so that more light never looks darker.
const LAMP := Color(2.0, 1.5, 0.82)
## Above 1 keeps middling light dimmer, so that lanterns make pools.
const POOLS := 1.5
## Cells around the lot where light from inside fades out. Visitors don't come there.
const SPILL := 3
## Points of light to a cell, so that it falls off in curves and not in facets.
const DETAIL := 4

const SHADER := "
shader_type canvas_item;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec3 sky = vec3(1.0);
uniform vec3 lamp = vec3(1.0);
// The corner of the map and its size, in cells.
uniform vec2 map_from = vec2(0.0);
uniform vec2 map_size = vec2(1.0);

vec2 on_map(vec2 at) {
	vec2 cell = vec2(at.y / TILE_Y + at.x / TILE_X, at.y / TILE_Y - at.x / TILE_X);
	return (cell - map_from) / map_size;
}

// Glowing pixels are marked with an alpha just below full: see SolidModel.
bool glows(float alpha) {
	return alpha > 0.5 && alpha < 0.998;
}

// Of a picture, from how far it is scaled down.
float pixels_to_unit(mat4 model) {
	return 1.0 / length(model[0].xy);
}

vec3 in_light(vec3 color, vec2 spot) {
	return color * mix(sky, lamp, textureLod(light_map, spot, 0.0).r);
}
"
## `slope` is how far down the foot of a picture goes for every pixel to the
## right, for what is wider than its cell. `flat_ground` is for what lies on the
## ground instead of standing on it, and `sway` how many units the top of a
## picture moves to each side.
const THINGS := "
uniform bool flat_ground = false;
uniform float sway = 0.0;
uniform float slope = 0.0;
varying vec2 spot;
varying vec4 tint;
varying float own_time;
varying float sway_pixels;
void vertex() {
	sway_pixels = sway * pixels_to_unit(MODEL_MATRIX);
	vec2 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 here = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	spot = on_map(vec2(here.x, flat_ground ? here.y : foot.y + (here.x - foot.x) * slope));
	tint = COLOR;
	// Neighbours shouldn't move as one.
	own_time = TIME + foot.x * 0.37 + foot.y * 0.73;
}
void fragment() {
	vec2 uv = UV;
	if (sway > 0.0) {
		uv.x += round(sin(own_time * 1.1) * sway_pixels * (1.0 - UV.y)) * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 texel = texture(TEXTURE, uv);
	if (glows(texel.a)) {
		float flicker = 1.0 + 0.035 * sin(own_time * 2.3) + 0.025 * sin(own_time * 5.9);
		COLOR = vec4(texel.rgb * flicker, 1.0) * tint;
	} else {
		COLOR = vec4(in_light(texel.rgb, spot), texel.a) * tint;
	}
}"

static var _materials: Dictionary[StringName, ShaderMaterial] = {}
static var _sky := SKY[0]
static var _beyond := Color.BLACK
static var _map: ImageTexture
static var _map_from := Vector2.ZERO
static var _map_size := Vector2.ONE
static var _shown_layout: WeakRef
static var _shown_version := -1


## For what stands on the lot.
static func standing() -> ShaderMaterial:
	return material(&"standing", THINGS)


## For what lies flat.
static func lying() -> ShaderMaterial:
	var lit := material(&"lying", THINGS)
	lit.set_shader_parameter("flat_ground", true)
	return lit


## For something long that runs along the y of the lot. In parts, the light
## goes on from one into the next.
static func standing_along_y() -> ShaderMaterial:
	var lit := material(&"standing along y", THINGS)
	lit.set_shader_parameter("slope", -IsoGrid.TILE_SIZE.y / IsoGrid.TILE_SIZE.x)
	return lit


## For what hangs on a thin pole.
static func swaying() -> ShaderMaterial:
	var lit := material(&"swaying", THINGS)
	lit.set_shader_parameter("sway", 1.4)
	return lit


## The material with this name, made from SHADER and `code` the first time. It
## follows the light from then on.
static func material(name: StringName, code: String) -> ShaderMaterial:
	if not _materials.has(name):
		var lit := ShaderMaterial.new()
		lit.shader = Shader.new()
		lit.shader.code = SHADER.replace("TILE_X", "%.1f" % IsoGrid.TILE_SIZE.x) \
				.replace("TILE_Y", "%.1f" % IsoGrid.TILE_SIZE.y) + code
		lit.set_shader_parameter("lamp", _rgb(LAMP))
		_materials[name] = lit
		_show_sky(lit)
		_show_map(lit)
	return _materials[name]


## Lights the lot the way visitors find it.
static func show_layout(layout: MarketLayout) -> void:
	if _shown_layout != null and _shown_layout.get_ref() == layout and _shown_version == layout.version:
		return
	_shown_layout = weakref(layout)
	_shown_version = layout.version
	_map = ImageTexture.create_from_image(light_map(layout.size, MarketSenses.new(layout)))
	_map_from = Vector2.ONE * (-SPILL - 0.5)
	_map_size = Vector2(layout.size + Vector2i.ONE * SPILL * 2)
	for lit: ShaderMaterial in _materials.values():
		_show_map(lit)


## `evening` is how much of it has passed, from 0 to 1.
static func show_sky(evening: float) -> void:
	var now := sky_at(evening)
	if now != _sky:
		_sky = now
		_show_beyond()
		for lit: ShaderMaterial in _materials.values():
			_show_sky(lit)


## What is seen where nothing is drawn, in this colour under the evening's sky. The
## window is cleared with it, as drawing it under the ground would cost a lot.
static func show_beyond(color: Color) -> void:
	_beyond = color
	_show_beyond()


static func _show_beyond() -> void:
	RenderingServer.set_default_clear_color(_beyond * _sky)


static func sky_at(evening: float) -> Color:
	var part := clampf(evening, 0.0, 1.0) * (SKY.size() - 1)
	var from := mini(int(part), SKY.size() - 2)
	return SKY[from].lerp(SKY[from + 1], part - from)


## How much of the sky's light gives way to lamplight, on every spot of the lot
## and a little around it. DETAIL × DETAIL pixels to a cell.
static func light_map(size: Vector2i, senses: MarketSenses) -> Image:
	var all := size + Vector2i.ONE * SPILL * 2
	var image := Image.create_empty(all.x, all.y, false, Image.FORMAT_L8)
	for y in all.y:
		for x in all.x:
			var cell := Vector2i(x, y) - Vector2i.ONE * SPILL
			var nearest := cell.clamp(Vector2i.ZERO, size - Vector2i.ONE)
			var fade := maxf(0.0, 1.0 - Vector2(cell - nearest).length() / SPILL)
			var light := pow(senses.light_at(nearest) * fade, POOLS)
			image.set_pixel(x, y, Color(light, light, light))
	image.resize(all.x * DETAIL, all.y * DETAIL, Image.INTERPOLATE_CUBIC)
	return image


static func _show_map(lit: ShaderMaterial) -> void:
	if _map != null:
		lit.set_shader_parameter("light_map", _map)
		lit.set_shader_parameter("map_from", _map_from)
		lit.set_shader_parameter("map_size", _map_size)


static func _show_sky(lit: ShaderMaterial) -> void:
	lit.set_shader_parameter("sky", _rgb(_sky))


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)
