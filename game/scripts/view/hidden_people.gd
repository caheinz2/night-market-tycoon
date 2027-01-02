class_name HiddenPeople
extends Node2D
## The heads of the people behind a stall, as light outlines over it. A stall facing away
## has its queue behind it, and that is the crowd the player needs to see. Whole bodies
## would hide the vendor, the food and the sign, and turn into a tangle in a queue.
##
## Belongs in the stall's ItemView, so nearer things still cover it.

const LINE := Color("ffe9b8")
## Only where the stall's own picture is solid: elsewhere the people themselves
## are in plain sight.
const SHADER := "
shader_type canvas_item;
uniform sampler2D cover : filter_nearest;
uniform vec2 cover_at;
uniform vec2 cover_size;
uniform vec4 line : source_color;
// A macro, because TEXTURE can't be passed to a function.
#define SOLID(uv) (textureLod(TEXTURE, uv, 0.0).a > 0.99)
varying vec2 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE;
	bool inside = SOLID(UV);
	bool line_here = inside && !(SOLID(UV + vec2(p.x, 0.0)) && SOLID(UV - vec2(p.x, 0.0)) && SOLID(UV + vec2(0.0, p.y)) && SOLID(UV - vec2(0.0, p.y)));
	vec2 spot = (at - cover_at) / cover_size;
	bool on_cover = all(greaterThan(spot, vec2(0.0))) && all(lessThan(spot, vec2(1.0)));
	bool hidden = on_cover && textureLod(cover, spot, 0.0).a > 0.99 && inside;
	COLOR = vec4(line.rgb, hidden ? (line_here ? 0.6 : 0.16) * COLOR.a : 0.0);
}"

static var _shader: Shader
var people: Array[PersonView] = []


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var see_through := ShaderMaterial.new()
	see_through.shader = _shader
	see_through.set_shader_parameter("line", LINE)
	material = see_through


## The picture that hides them, and where it is within the ItemView.
func set_cover(texture: Texture2D, area: Rect2) -> void:
	var see_through := material as ShaderMaterial
	see_through.set_shader_parameter("cover", texture)
	see_through.set_shader_parameter("cover_at", area.position)
	see_through.set_shader_parameter("cover_size", area.size)


func show_people(behind: Array[PersonView]) -> void:
	if not behind.is_empty() or not people.is_empty():
		people = behind
		queue_redraw()


func _draw() -> void:
	var origin := (get_parent() as Node2D).position
	for person in people:
		person.draw_head_on(self, origin)
