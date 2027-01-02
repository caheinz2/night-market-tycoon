class_name Surroundings
extends Node2D
## Draws what lies around the lot: a street and the station beyond the upper-left
## edge, homes on the other sides. Only for looks; nothing here has rules.
##
## The far half is drawn behind the lot and the near half in front of it. What stands
## where is up to Town, and the ground to Neighbourhood.

## How far the ground reaches: enough for the largest view at the lot's edge.
const REACH := Rect2i(-1720, -960, 3440, 2320)
const WIRE := Color(0.07, 0.06, 0.12, 0.75)
## How far a wire hangs through, for each unit it is long.
const SAG := 0.05
const NIGHT := Color("1f1b3a")
## Sinks far things into the night. A plain tint would turn them black instead.
## COLOR holds the nearness, how far down REACH a piece stands, and 1 if it does stand.
## Its alpha is 0 where nobody has a light on.
const DISTANCE_SHADER := "
uniform vec3 night : source_color;
uniform float top;
uniform float height;
// A window with no light behind it.
const vec3 GLASS = vec3(0.17, 0.16, 0.24);
varying float nearness;
varying float is_lit;
varying vec2 spot;
void vertex() {
	nearness = COLOR.r;
	is_lit = COLOR.a;
	spot = on_map(vec2(VERTEX.x, COLOR.b > 0.5 ? top + COLOR.g * height : VERTEX.y));
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (glows(texel.a) && is_lit < 0.5) {
		COLOR = vec4(mix(night * sky, in_light(GLASS * (0.6 + 0.5 * texel.g), spot), nearness), 1.0);
	} else if (glows(texel.a)) {
		COLOR = vec4(mix(night * sky, texel.rgb, nearness), 1.0);
	} else {
		COLOR = vec4(mix(night * sky, in_light(texel.rgb, spot), nearness), texel.a);
	}
}"


class Piece:
	## In town.png, in pixels.
	var source: Rect2
	var at: Vector2
	## In units, like the place.
	var size: Vector2
	## 1 beside the lot, 0 where the night has swallowed it.
	var nearness: float
	## The height on screen of the ground it stands on.
	var foot: float
	var is_lit: bool


## Tiles of ground as one list of triangles, so that drawing them costs next to nothing.
class Tiles:
	var _corners := PackedVector2Array()
	# As the shader wants them.
	var _colors := PackedColorArray()
	var _places := PackedVector2Array()
	var _indices := PackedInt32Array()
	# In units, which is the size of the small one.
	var _sheet_size := Vector2(GroundArt.sheet(true).get_size())

	## `darkness` tells how far into the night a place is.
	func add(cell: Vector2i, in_sheet: Vector2i, darkness: Callable) -> void:
		var first := _corners.size()
		var middle := IsoGrid.cell_to_screen(cell)
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var at := IsoGrid.point_to_screen(corner)
			_corners.append(middle + at)
			_colors.append(Color(1.0 - darkness.call(Vector2(cell) + corner), 0, 0))
			_places.append((Vector2(in_sheet * GroundArt.SIZE) + at - GroundArt.OFFSET) / _sheet_size)
		for i: int in [0, 1, 2, 0, 2, 3]:
			_indices.append(first + i)

	func draw_on(canvas: CanvasItem, sheet: Texture2D) -> void:
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, _corners, _colors, _places,
				PackedInt32Array(), PackedFloat32Array(), sheet.get_rid())


# Each by the name of its file, and "small/" before it for the small ones.
static var _sheets: Dictionary[String, ImageTexture] = {}
var lot_size: Vector2i
var _near: bool
var _small := false
var _pieces: Array[Piece] = []
# The ground, and the grass that grows over the sides of it.
var _soil: Node2D
var _tiles := Tiles.new()
var _edges := Tiles.new()
# Above everything else on this side of the lot.
var _wires := Node2D.new()
# Each from one end to the other, hanging through.
var _wire_lines: Array[PackedVector2Array] = []


func _init(near: bool, size: Vector2i) -> void:
	lot_size = size
	_near = near
	material = _fading(&"distance", DISTANCE_SHADER)
	if not near:
		_soil = Node2D.new()
		# Without blending, which it doesn't need and which takes a while on so large an area.
		_soil.material = _fading(&"soil", "render_mode blend_disabled;" + DISTANCE_SHADER)
		_soil.show_behind_parent = true
		add_child(_soil)
		_soil.draw.connect(func() -> void: _tiles.draw_on(_soil, _sheet("ground", _small)))
		_lay_ground()
		EveningLight.show_beyond(NIGHT)
	_wires.draw.connect(_draw_wires)
	add_child(_wires)
	_add_pieces()


static func _fading(called: StringName, code: String) -> ShaderMaterial:
	var fading := EveningLight.material(called, code)
	fading.set_shader_parameter("night", NIGHT)
	fading.set_shader_parameter("top", float(REACH.position.y))
	fading.set_shader_parameter("height", float(REACH.size.y))
	return fading


## Uses the pictures for small windows, or the full ones.
func show_detail(small: bool) -> void:
	if small != _small:
		_small = small
		_add_pieces()
		queue_redraw()
		if _soil != null:
			_soil.queue_redraw()


## The lot has another size: what is in its way goes, and the rest stays.
func show_lot(size: Vector2i) -> void:
	if size == lot_size:
		return
	lot_size = size
	if _soil != null:
		_tiles = Tiles.new()
		_edges = Tiles.new()
		_lay_ground()
		_soil.queue_redraw()
	_add_pieces()
	queue_redraw()


func _add_pieces() -> void:
	_pieces.clear()
	if not _near:
		_add_fence()
	for plot in Town.plots():
		if Town.is_far(plot) != _near and Town.is_shown(plot, lot_size):
			for thing in plot.things:
				_add(thing)
	_string_wires()


func _draw() -> void:
	if not _near:
		_edges.draw_on(self, _sheet("ground", _small))
	var sheet := _sheet("town", _small)
	for piece in _pieces:
		var about := Color(piece.nearness, (piece.foot - REACH.position.y) / REACH.size.y, 1, 1.0 if piece.is_lit else 0.0)
		draw_texture_rect_region(sheet, Rect2(piece.at, piece.size), piece.source, about)


## 0 beside the lot, up to 1 where everything has sunk into the dark.
func _darkness(cell: Vector2) -> float:
	var nearest := cell.clamp(Vector2.ZERO, Vector2(lot_size - Vector2i.ONE))
	return clampf((cell.distance_to(nearest) - 3.0) / 22.0, 0.0, 1.0)


static func _sheet(called: String, small: bool) -> ImageTexture:
	var key := PaintedArt.file(called, small)
	if not _sheets.has(key):
		_sheets[key] = ImageTexture.create_from_image(PaintedArt.image(called, small))
	return _sheets[key]


func _lay_ground() -> void:
	var not_grass: Array[Vector2i] = []
	for x in range(-30, lot_size.x + 30):
		for y in range(-30, lot_size.y + 30):
			var cell := Vector2i(x, y)
			if _darkness(Vector2(cell)) == 1.0:
				continue
			var kind := Neighbourhood.ground_at(cell, lot_size)
			_tiles.add(cell, GroundArt.tile(kind, cell), _darkness)
			if kind != GroundArt.Kind.GRASS:
				not_grass.append(cell)
	for cell in not_grass:
		for side in GroundArt.EDGES_FROM.size():
			var beside := Neighbourhood.ground_at(cell + GroundArt.EDGES_FROM[side], lot_size)
			# Weeds grow along the lanes too, where nobody walks.
			if beside == GroundArt.Kind.GRASS or (beside == GroundArt.Kind.YARD and Neighbourhood.ground_at(cell, lot_size) == GroundArt.Kind.LANE):
				_edges.add(cell, GroundArt.grass_edge(side, cell), _darkness)


func _add(thing: Town.Thing) -> void:
	# A place counts from the corner of a cell, and the map from its middle.
	var middle := thing.area.get_center() - Vector2(0.5, 0.5)
	var darkness := _darkness(middle)
	if darkness == 1.0:
		return
	var in_sheet := PaintedArt.town_area(thing.art, _small)
	var detail := PaintedArt.detail(_small)
	var piece := Piece.new()
	piece.source = Rect2(in_sheet.position * detail, in_sheet.size * detail)
	piece.size = in_sheet.size
	piece.at = IsoGrid.point_to_screen(thing.at - Vector2(0.5, 0.5)).round() + PaintedArt.town_offset(thing.art, _small)
	piece.nearness = 1.0 - darkness
	piece.foot = IsoGrid.point_to_screen(middle).y
	piece.is_lit = thing.is_lit
	_pieces.append(piece)


## A low bamboo fence along the far edges, open at the gate.
func _add_fence() -> void:
	for facing: int in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT]:
		for i in (lot_size.x if facing == Facing.DOWN_LEFT else lot_size.y):
			var inside := Vector2i(i, 0) if facing == Facing.DOWN_LEFT else Vector2i(0, i)
			if not inside in MarketLayout.GATE:
				var cell := Vector2(inside - Facing.ahead(facing))
				_add(Town.Thing.new("fence-%d" % facing, Rect2(cell, Vector2.ONE), cell + Vector2(0.5, 0.5)))


func _string_wires() -> void:
	_wire_lines.clear()
	for line in Town.lines():
		for i in line.poles.size() - 1:
			if _has_pole(line.poles[i]) and _has_pole(line.poles[i + 1]):
				var across := Vector2(0.2, 0) if line.poles[i].x == line.poles[i + 1].x else Vector2(0, 0.2)
				for side: Vector2 in [across, -across]:
					_hang_wire(line.poles[i] + side, Town.WIRE_HEIGHT, line.poles[i + 1] + side, Town.WIRE_HEIGHT)
	for wire in Town.home_wires():
		var home := Rect2i(Vector2i(wire[1].floor()), Vector2i.ONE)
		if _has_pole(wire[0]) and (home.end.x <= 0 or Neighbourhood.is_free(home, lot_size)):
			_hang_wire(wire[0], Town.WIRE_HEIGHT - 8.0, wire[1].lerp(wire[0], 0.2), Town.EAVES + 12.0)
	_wires.queue_redraw()


## Whether a pole stands there, and on this side of the lot.
func _has_pole(at: Vector2) -> bool:
	var cell := Vector2i(at.floor())
	return (cell.x < 0 or cell.y < 0) != _near and not Neighbourhood.is_kept_clear(cell, lot_size) and _darkness(at) < 0.9


func _hang_wire(from: Vector2, from_height: float, to: Vector2, to_height: float) -> void:
	const PARTS := 10
	var a := IsoGrid.point_to_screen(from - Vector2(0.5, 0.5)) - Vector2(0, from_height)
	var b := IsoGrid.point_to_screen(to - Vector2(0.5, 0.5)) - Vector2(0, to_height)
	var points := PackedVector2Array()
	for i in PARTS + 1:
		var part := float(i) / PARTS
		points.append(a.lerp(b, part) + Vector2(0, 4.0 * part * (1.0 - part) * SAG * a.distance_to(b)))
	_wire_lines.append(points)


func _draw_wires() -> void:
	for points in _wire_lines:
		var darkness := _darkness(IsoGrid.screen_to_point(points[points.size() / 2] + Vector2(0, Town.WIRE_HEIGHT)))
		_wires.draw_polyline(points, Color(WIRE, WIRE.a * (1.0 - darkness)))  # A window pixel wide at every zoom.
