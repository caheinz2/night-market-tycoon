class_name ShadowView
extends Node2D
## The shadows on the ground, turned away from the light: soft, simple shapes. Belongs in
## a LotView, over the paths and under everything that stands.

const COLOR := Color(0.08, 0.05, 0.14)
## Around someone's feet, in cells. It is this dark where no lamp shines, and darker in lamplight.
const PERSON := 0.25
const PERSON_LENGTH := 0.95
const FAINT := 0.34
const IN_LIGHT := 0.42
## Each person's square, which the shader bends into place. In units.
const SQUARE := 16.0
const PEOPLE_SHADER := "
varying vec2 place;
varying float dark;
void vertex() {
	vec2 corner = UV * 2.0 - 1.0;
	vec2 foot = VERTEX - corner * SQUARE / 2.0;
	vec4 light = textureLod(light_map, on_map(foot), 0.0);
	vec2 away = -on_lot(light.gba * 2.0 - 1.0);
	float far = length(away);
	vec2 along = far > 0.01 ? away / far : vec2(1.0, 0.0);
	float stretch = far * PERSON_LENGTH / 2.0;
	vec2 cell = along * (corner.x * (PERSON + stretch) + stretch) + vec2(-along.y, along.x) * corner.y * PERSON;
	VERTEX = foot + vec2((cell.x - cell.y) * TILE_X, (cell.x + cell.y) * TILE_Y) / 2.0;
	place = corner;
	dark = (FAINT + IN_LIGHT * light.r) * COLOR.a;
}
void fragment() {
	float inside = max(0.0, 1.0 - dot(place, place));
	COLOR = vec4(SHADE, dark * min(1.0, inside * 1.6));
}"
## By kind: how far the foot of a thing is from the edges of its cells, how long its
## shadow gets, and how dark, for what is thin.
const STALL: Array[float] = [0.08, 0.95, 1.0]
const BENCH: Array[float] = [0.14, 0.45, 0.8]
const LANTERN: Array[float] = [0.38, 1.0, 0.7]
const SOFT := 0.16

var _people := Node2D.new()
var _spots := PackedVector2Array()
var _fades := PackedFloat32Array()
var _dot: PlaceholderTexture2D
# What stands casts the same shadow until the layout changes.
var _corners := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _init() -> void:
	_dot = PlaceholderTexture2D.new()
	_people.material = EveningLight.material(&"shadows", PEOPLE_SHADER \
			.replace("PERSON_LENGTH", "%.3f" % PERSON_LENGTH).replace("PERSON", "%.3f" % PERSON) \
			.replace("SQUARE", "%.1f" % SQUARE).replace("FAINT", "%.3f" % FAINT).replace("IN_LIGHT", "%.3f" % IN_LIGHT) \
			.replace("SHADE", "vec3(%.3f, %.3f, %.3f)" % [COLOR.r, COLOR.g, COLOR.b]))
	_people.draw.connect(_draw_people)
	add_child(_people)


## Once a frame: where people stand, and how much of them has come into view.
func show_people(spots: PackedVector2Array, fades: PackedFloat32Array) -> void:
	if spots.is_empty() and _spots.is_empty():
		return
	_spots = spots
	_fades = fades
	_people.queue_redraw()


func _draw_people() -> void:
	for i in _spots.size():
		_people.draw_texture_rect(_dot, Rect2(_spots[i] - Vector2.ONE * SQUARE / 2.0, Vector2.ONE * SQUARE), false, Color(1, 1, 1, _fades[i]))


func show_layout(layout: MarketLayout) -> void:
	_corners.clear()
	_colors.clear()
	_indices.clear()
	var ways := LampWays.new(layout)
	for item in layout.items():
		if not item.type.is_ground():
			_add(item, ways)
	queue_redraw()


func _draw() -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _corners, _colors)


func _add(item: PlacedItem, ways: LampWays) -> void:
	var shape := STALL if item.type.is_stall() else LANTERN if item.type.kind == ItemType.Kind.LIGHT else BENCH
	# Its own lamp throws no shadow of it.
	var reaching := 0.0
	for lamp in ways.lamps:
		if lamp.id != item.id:
			reaching += lamp.weight(lamp.at.distance_to(item.middle()))
	var way := ways.at(item.middle(), item.id)
	var away := -Vector2(way.x, way.y) * shape[1]
	var near := (FAINT + IN_LIGHT * minf(1.0, reaching * 2.0)) * shape[2]
	var cells := item.cells()
	var foot := Rect2(Vector2(cells[0]), Vector2(cells[-1] - cells[0])).grow(0.5 - shape[0])
	_add_shape(foot, away, near)


## What the foot covers on its way to `away`, fading out as it goes, with a soft edge.
func _add_shape(foot: Rect2, away: Vector2, near: float) -> void:
	var corners := PackedVector2Array()
	for corner: Vector2 in [foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y)]:
		corners.append(corner)
		corners.append(corner + away)
	var outline := Geometry2D.convex_hull(corners)
	outline.remove_at(outline.size() - 1)  # The first once more.
	var middle := foot.get_center() + away / 2.0
	var count := outline.size()
	var first := _corners.size()
	_put(middle, near * 0.75)
	for corner in outline:
		var shade := near * (1.0 if foot.grow(0.01).has_point(corner) else 0.35)
		_put(corner, shade)
		_put(corner + (corner - middle).normalized() * SOFT, 0.0)
	for i in count:
		var here := first + 1 + i * 2
		var next := first + 1 + (i + 1) % count * 2
		for corner: int in [first, here, next, here, here + 1, next, next, here + 1, next + 1]:
			_indices.append(corner)


func _put(spot: Vector2, shade: float) -> void:
	_corners.append(IsoGrid.point_to_screen(spot))
	_colors.append(Color(COLOR, shade))
