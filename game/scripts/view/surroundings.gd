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
## COLOR is made by standing_color(): the nearness, how far down REACH a piece stands, and when its
## lights go on and off. Its blue is 0 for what lies on the ground.
const STANDING_SHADER := "
uniform vec3 night : source_color;
uniform float top;
uniform float height;
uniform float evening;
// A window with no light behind it.
const vec3 GLASS = vec3(0.17, 0.16, 0.24);
varying float nearness;
varying flat float is_lit;
varying vec2 spot;
void vertex() {
	nearness = COLOR.r;
	is_lit = evening >= COLOR.b * 2.0 - 1.001 && evening < COLOR.a * 1.001 ? 1.0 : 0.0;
	spot = on_map(vec2(VERTEX.x, COLOR.b > 0.25 ? top + COLOR.g * height : VERTEX.y));
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	bool is_window = glows(texel.a);
	vec3 color = is_window && is_lit < 0.5 ? GLASS * (0.6 + 0.5 * texel.g) : texel.rgb;
	vec3 shown = is_window && is_lit > 0.5 ? color : in_light(color, spot);
	COLOR = vec4(mix(night * sky, shown, nearness), is_window ? 1.0 : texel.a);
}"
## The same for the ground, which covers the whole window and has nothing that glows.
const GROUND_SHADER := "
render_mode blend_disabled;
uniform vec3 night : source_color;
varying float nearness;
varying vec2 spot;
void vertex() {
	nearness = COLOR.r;
	spot = on_map(VERTEX);
}
void fragment() {
	COLOR = vec4(mix(night * sky, in_light(texture(TEXTURE, UV).rgb, spot), nearness), 1.0);
}"


## Something that stands, in units.
class Piece:
	## In town.png.
	var source: Rect2
	## From its top left.
	var outline: PackedVector2Array
	var at: Vector2
	## 1 beside the lot, 0 where the night has swallowed it.
	var nearness: float
	## The height on screen of the ground it stands on.
	var foot: float
	var lit_from: float
	var lit_until: float
	## Which of the layers it is in, from the back.
	var layer := 0


## Parts of one picture as one list of triangles, so that drawing them costs next to nothing.
class Patchwork:
	var _corners := PackedVector2Array()
	# As the shader wants them.
	var _colors := PackedColorArray()
	var _places := PackedVector2Array()
	var _indices := PackedInt32Array()
	# In units.
	var _sheet_size: Vector2

	func _init(sheet_size: Vector2) -> void:
		_sheet_size = sheet_size

	## `outline` may have any number of corners, but no dents. `in_sheet` is where its own (0, 0) is in the picture.
	func add(outline: PackedVector2Array, at: Vector2, in_sheet: Vector2, colors: PackedColorArray) -> void:
		var first := _corners.size()
		for corner in outline:
			_corners.append(at + corner)
			_places.append((in_sheet + corner) / _sheet_size)
		_colors.append_array(colors)
		for i in range(2, outline.size()):
			_indices.append_array([first, first + i - 1, first + i])

	func draw_on(canvas: CanvasItem, sheet: Texture2D) -> void:
		if not _indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, _corners, _colors, _places,
					PackedInt32Array(), PackedFloat32Array(), sheet.get_rid())


## What stands with its far side beyond each of these, along x, is drawn before what moves
## there: the train, people on the pavement, and bicycles on the street.
const LAYERS: Dictionary[TownTraffic.Kind, float] = {
	TownTraffic.Kind.TRAIN: -10.0, TownTraffic.Kind.WALKERS: -5.0, TownTraffic.Kind.CYCLISTS: -3.0,
}

# Each by the name of its file, and "small/" before it for the small ones.
static var _sheets: Dictionary[String, ImageTexture] = {}
var lot_size: Vector2i
var _near: bool
var _small := false
var _pieces: Array[Piece] = []
# The pieces by layer, from the back: the first is drawn on this node, and each other on one of its own.
var _layers: Array[Array] = [[]]
var _layer_nodes: Array[Node2D] = []
var _traffic: Array[TownTraffic] = []
var _chimney: Smoke
# The ground, and the grass that grows over the sides of it.
var _soil: Node2D
var _tiles: Patchwork
var _edges: Patchwork
# Above everything else on this side of the lot.
var _wires := Node2D.new()
# Each from one end to the other, hanging through.
var _wire_lines: Array[PackedVector2Array] = []


func _init(near: bool, size: Vector2i) -> void:
	lot_size = size
	_near = near
	material = _fading(&"distance", STANDING_SHADER)
	if not near:
		_soil = Node2D.new()
		# Without blending, which it doesn't need and which takes a while on so large an area.
		_soil.material = _fading(&"soil", GROUND_SHADER)
		_soil.show_behind_parent = true
		add_child(_soil)
		_soil.draw.connect(func() -> void: _tiles.draw_on(_soil, sheet("ground", _small)))
		_lay_ground()
		EveningLight.show_beyond(NIGHT)
		_add_layers()
	_wires.draw.connect(_draw_wires)
	add_child(_wires)
	if not near:
		_light_chimney()
	_add_pieces()


static func _fading(called: StringName, code: String) -> ShaderMaterial:
	var fading := EveningLight.material(called, code)
	fading.set_shader_parameter("night", NIGHT)
	fading.set_shader_parameter("top", float(REACH.position.y))
	fading.set_shader_parameter("height", float(REACH.size.y))
	return fading


## Each lane with traffic goes between two layers of what stands.
func _add_layers() -> void:
	for kind in LAYERS:
		var moving := TownTraffic.new(kind)
		var standing := Node2D.new()
		var index := _layers.size()
		_layers.append([])
		standing.draw.connect(func() -> void: _draw_layer(standing, _layers[index]))
		standing.material = material
		if kind != TownTraffic.Kind.WALKERS:  # People have their own.
			moving.material = material
		add_child(moving)
		add_child(standing)
		_traffic.append(moving)
		_layer_nodes.append(standing)


## A thin line of smoke that is there from the start, as the water has been hot for hours.
func _light_chimney() -> void:
	_chimney = Smoke.new()
	_chimney.from = (IsoGrid.point_to_screen(Vector2(Town.BATHHOUSE.position) + Town.CHIMNEY - Vector2(0.5, 0.5)) - Vector2(0, Town.CHIMNEY_HEIGHT)).round()
	_chimney.color = Color(0.66, 0.62, 0.74, 0.3)
	_chimney.every = 0.16
	_chimney.lasts = 5.6
	_chimney.rises = 74.0
	_chimney.drifts = 7.0
	_chimney.sizes = 3
	_chimney.is_on = true
	add_child(_chimney)
	while _chimney.count() < floori(_chimney.lasts / _chimney.every):
		_chimney.pass_time(_chimney.every)


## Shows what goes on around the lot `time` seconds into the night, `seconds` after the last
## time. `evening` is which one it is.
func show_evening(time: float, evening: int, seconds: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("evening", clampf(time / CrowdTuning.OPEN_FOR, 0.0, 1.0))
	for moving in _traffic:
		moving.show_at(time, evening, lot_size, _small)
	if _chimney != null:
		_chimney.pass_time(seconds)


## Uses the pictures for small windows, or the full ones.
func show_detail(small: bool) -> void:
	if small != _small:
		_small = small
		_add_pieces()
		if _soil != null:
			_soil.queue_redraw()


## The lot has another size: what is in its way goes, and the rest stays.
func show_lot(size: Vector2i) -> void:
	if size == lot_size:
		return
	lot_size = size
	if _soil != null:
		_lay_ground()
		_soil.queue_redraw()
	_add_pieces()


func _add_pieces() -> void:
	_pieces.clear()
	if not _near:
		_add_fence()
	for plot in Town.plots():
		if Town.is_far(plot) != _near and Town.is_shown(plot, lot_size):
			for thing in plot.things:
				_add(thing)
	_string_wires()
	for layer in _layers:
		layer.clear()
	for piece in _pieces:
		_layers[piece.layer].append(piece)
	queue_redraw()
	for node in _layer_nodes:
		node.queue_redraw()


func _draw() -> void:
	if not _near:
		_edges.draw_on(self, sheet("ground", _small))
	_draw_layer(self, _layers[0])


func _draw_layer(canvas: CanvasItem, pieces: Array) -> void:
	var town := sheet("town", _small)
	var standing := Patchwork.new(town.get_size() / PaintedArt.detail(_small))
	for piece: Piece in pieces:
		var colors := PackedColorArray()
		colors.resize(piece.outline.size())
		colors.fill(standing_color(piece.nearness, piece.foot, piece.lit_from, piece.lit_until))
		standing.add(piece.outline, piece.at, piece.source.position, colors)
	standing.draw_on(canvas, town)


## What the shader needs to know about something that stands: see STANDING_SHADER.
static func standing_color(nearness: float, foot: float, lit_from := 0.0, lit_until := 1.0) -> Color:
	return Color(nearness, (foot - REACH.position.y) / REACH.size.y, 0.5 + 0.5 * lit_from, lit_until)


func _darkness(cell: Vector2) -> float:
	return darkness(cell, lot_size)


## 0 beside the lot, up to 1 where everything has sunk into the dark.
static func darkness(cell: Vector2, lot: Vector2i) -> float:
	var nearest := cell.clamp(Vector2.ZERO, Vector2(lot - Vector2i.ONE))
	return clampf((cell.distance_to(nearest) - 3.0) / 22.0, 0.0, 1.0)


static func sheet(called: String, small: bool) -> ImageTexture:
	var key := PaintedArt.file(called, small)
	if not _sheets.has(key):
		_sheets[key] = ImageTexture.create_from_image(PaintedArt.image(called, small))
	return _sheets[key]


func _lay_ground() -> void:
	_tiles = Patchwork.new(GroundArt.sheet(true).get_size())  # A pixel of the small one is a unit.
	_edges = Patchwork.new(_tiles._sheet_size)
	var not_grass: Array[Vector2i] = []
	for x in range(-30, lot_size.x + 30):
		for y in range(-30, lot_size.y + 30):
			var cell := Vector2i(x, y)
			if _darkness(Vector2(cell)) == 1.0:
				continue
			var kind := Neighbourhood.ground_at(cell, lot_size)
			_add_tile(_tiles, cell, GroundArt.tile(kind, cell), Rect2(-0.5, -0.5, 1, 1))
			if kind != GroundArt.Kind.GRASS:
				not_grass.append(cell)
	for cell in not_grass:
		for side in GroundArt.EDGES_FROM.size():
			var beside := Neighbourhood.ground_at(cell + GroundArt.EDGES_FROM[side], lot_size)
			# Weeds grow along the lanes too, where nobody walks.
			if beside == GroundArt.Kind.GRASS or (beside == GroundArt.Kind.YARD and Neighbourhood.ground_at(cell, lot_size) == GroundArt.Kind.LANE):
				_add_tile(_edges, cell, GroundArt.grass_edge(side, cell), _strip_beside(GroundArt.EDGES_FROM[side]))


## The part of a cell, from its middle, that grass from the next cell grows over.
static func _strip_beside(next: Vector2i) -> Rect2:
	var size := Vector2(GroundArt.EDGE_DEPTH if next.x != 0 else 1.0, GroundArt.EDGE_DEPTH if next.y != 0 else 1.0)
	return Rect2(Vector2(0.5 - size.x if next.x > 0 else -0.5, 0.5 - size.y if next.y > 0 else -0.5), size)


## `part` is what to draw of it, from the middle of the cell.
func _add_tile(to: Patchwork, cell: Vector2i, in_sheet: Vector2i, part: Rect2) -> void:
	var outline := PackedVector2Array()
	var colors := PackedColorArray()
	for corner: Vector2 in [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]:
		outline.append(IsoGrid.point_to_screen(corner))
		colors.append(Color(1.0 - _darkness(Vector2(cell) + corner), 0, 0))
	to.add(outline, IsoGrid.cell_to_screen(cell), Vector2(in_sheet * GroundArt.SIZE) - GroundArt.OFFSET, colors)


func _add(thing: Town.Thing) -> void:
	# A place counts from the corner of a cell, and the map from its middle.
	var middle := thing.area.get_center() - Vector2(0.5, 0.5)
	var darkness := _darkness(middle)
	if darkness == 1.0:
		return
	var piece := Piece.new()
	piece.source = PaintedArt.town_area(thing.art, _small)
	piece.outline = PaintedArt.town_outline(thing.art, _small)
	piece.at = IsoGrid.point_to_screen(thing.at - Vector2(0.5, 0.5)).round() + PaintedArt.town_offset(thing.art, _small)
	piece.nearness = 1.0 - darkness
	piece.foot = IsoGrid.point_to_screen(middle).y
	piece.lit_from = thing.lit_from
	piece.lit_until = thing.lit_until
	if not _near:
		for from: float in LAYERS.values():
			piece.layer += int(thing.area.end.x > from)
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
	if not _near:
		for track: int in [Town.MASTS - 1, Town.MASTS + 1]:
			for y in range(-30, lot_size.y + 30, 6):
				_hang_wire(Vector2(track + 0.5, y), Town.TRACK_WIRE, Vector2(track + 0.5, y + 6), Town.TRACK_WIRE, 0.0)
	for wire in Town.home_wires():
		var home := Rect2i(Vector2i(wire.home.floor()), Vector2i.ONE)
		if _has_pole(wire.pole) and (home.end.x <= 0 or Neighbourhood.is_free(home, lot_size)):
			_hang_wire(wire.pole, Town.WIRE_HEIGHT - 8.0, wire.home, wire.height)
	_wires.queue_redraw()


## Whether a pole stands there, and on this side of the lot.
func _has_pole(at: Vector2) -> bool:
	var cell := Vector2i(at.floor())
	return (cell.x < 0 or cell.y < 0) != _near and not Neighbourhood.is_kept_clear(cell, lot_size) and _darkness(at) < 0.9


func _hang_wire(from: Vector2, from_height: float, to: Vector2, to_height: float, sag := SAG) -> void:
	const PARTS := 10
	var a := IsoGrid.point_to_screen(from - Vector2(0.5, 0.5)) - Vector2(0, from_height)
	var b := IsoGrid.point_to_screen(to - Vector2(0.5, 0.5)) - Vector2(0, to_height)
	var points := PackedVector2Array()
	for i in PARTS + 1:
		var part := float(i) / PARTS
		points.append(a.lerp(b, part) + Vector2(0, 4.0 * part * (1.0 - part) * sag * a.distance_to(b)))
	_wire_lines.append(points)


func _draw_wires() -> void:
	var ends := PackedVector2Array()
	var colors := PackedColorArray()
	for points in _wire_lines:
		var darkness := _darkness(IsoGrid.screen_to_point(points[points.size() / 2] + Vector2(0, Town.WIRE_HEIGHT)))
		for i in points.size() - 1:
			ends.append_array([points[i], points[i + 1]])
			colors.append(Color(WIRE, WIRE.a * (1.0 - darkness)))
	if not ends.is_empty():
		_wires.draw_multiline_colors(ends, colors)  # A window pixel wide at every zoom.
