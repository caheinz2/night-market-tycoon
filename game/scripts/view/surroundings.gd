class_name Surroundings
extends Node2D
## What lies around the lot: a street and the station beyond the upper-left
## edge, homes on the other sides. Only for looks; nothing here has rules.
##
## The far half is drawn behind the lot and the near half in front of it. Which
## cells are free for homes at each size of the lot is up to Neighbourhood.

## How far the ground reaches: enough for the largest view at the lot's edge.
const REACH := Rect2i(-1720, -960, 3440, 2320)
## Rows of homes, and homes in each: enough to reach into the dark around the largest lot.
const ROWS := 7
const COLUMNS := 12
const NIGHT := Color("1f1b3a")
## Sinks far things into the night. A plain tint would turn them black instead.
## COLOR holds the nearness, how far down REACH a piece stands, and 1 if it does stand.
const DISTANCE_SHADER := "
uniform vec3 night : source_color;
uniform float top;
uniform float height;
varying float nearness;
varying vec2 spot;
void vertex() {
	nearness = COLOR.r;
	spot = on_map(vec2(VERTEX.x, COLOR.b > 0.5 ? top + COLOR.g * height : VERTEX.y));
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (glows(texel.a)) {
		COLOR = vec4(mix(night * sky, texel.rgb, nearness), 1.0);
	} else {
		COLOR = vec4(mix(night * sky, in_light(texel.rgb, spot), nearness), texel.a);
	}
}"


class Piece:
	var depth: float
	var texture: Texture2D
	var at: Vector2
	## In units, like the place.
	var size: Vector2
	## 1 beside the lot, 0 where the night has swallowed it.
	var nearness: float
	## The height on screen of the ground it stands on.
	var foot: float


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


static var _painted: Dictionary[StringName, SolidModel.Picture] = {}
# The ground sheets, full and small.
static var _sheets: Dictionary[bool, ImageTexture] = {}
var lot_size: Vector2i
var _near: bool
var _small := false
var _pieces: Array[Piece] = []
# The ground, and the grass that grows over the sides of it.
var _soil: Node2D
var _tiles := Tiles.new()
var _edges := Tiles.new()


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
		_soil.draw.connect(func() -> void: _tiles.draw_on(_soil, _sheet(_small)))
		_lay_ground()
		EveningLight.show_beyond(NIGHT)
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
	if _near:
		_add_near_homes()
	else:
		_add_station()
		_add_far_homes()
		_add_fence()
	_pieces.sort_custom(func(a: Piece, b: Piece) -> bool: return a.depth < b.depth)


func _draw() -> void:
	if not _near:
		_edges.draw_on(self, _sheet(_small))
	for piece in _pieces:
		draw_texture_rect(piece.texture, Rect2(piece.at, piece.size), false, Color(piece.nearness, (piece.foot - REACH.position.y) / REACH.size.y, 1))


## The gate, for LotView.things. It is cut in two halves, each sorted by
## itself, so that people can walk through between the posts.
static func add_gate(things: Node2D) -> void:
	var art := _paint_gate()
	# Where the two cells meet, which is the same column all the way up.
	var seam := int(-SolidModel.CELL - art.offset.x) + 16
	var width := art.image.get_width()
	for half in MarketLayout.GATE.size():
		var part := Rect2i(seam, 0, width - seam, art.image.get_height()) if half == 0 \
				else Rect2i(0, 0, seam, art.image.get_height())
		var sprite := Sprite2D.new()
		sprite.texture = ImageTexture.create_from_image(art.image.get_region(part))
		sprite.centered = false
		sprite.material = EveningLight.standing_along_y()
		sprite.position = IsoGrid.point_to_screen(Vector2(MarketLayout.GATE[half]) - Vector2(0.5, 0))
		sprite.offset = art.offset + Vector2(part.position) \
				+ IsoGrid.point_to_screen(Vector2(MarketLayout.GATE[0]) - Vector2(0.5, 0)) - sprite.position
		things.add_child(sprite)


## Red posts and a tiled ridge, 夜市 on the board and a string of lanterns below it.
static func _paint_gate() -> SolidModel.Picture:
	var m := SolidModel.new(Vector2(32, 64))
	var dark := NIGHT.lightened(0.1)
	for y: float in [1, 59]:
		m.box(Vector3(14, y, 4), Vector3(4, 4, 62), ItemArt.RED.darkened(0.1))
		m.box(Vector3(13, y - 1.0, 0), Vector3(6, 6, 5), dark)
	m.box(Vector3(14, 0, 43), Vector3(4, 64, 3), ItemArt.RED)
	m.box(Vector3(13, -4, 65), Vector3(6, 72, 4), ItemArt.RED)
	m.box(Vector3(12, -6, 69), Vector3(8, 76, 2), dark)
	m.box(Vector3(15, 5, 46), Vector3(2, 54, 19), ItemArt.CREAM.lightened(0.3)) \
			.drawn(SignArt.board("夜市", Vector2i(54, 19), SignArt.LARGE, 8), {SignArt.INK: NIGHT}, SolidModel.RIGHT)
	for i in 6:
		var at := Vector3(19, 9.5 + i * 9.0, 37)
		var is_red := i % 2 == 0
		m.box(at + Vector3(-1, -1, 4), Vector3(2, 2, 2), SolidModel.OUTLINE)
		m.ball(at, Vector3(3.5, 3.5, 4.5), StallArt.LANTERN_RED if is_red else ItemArt.PAPER).glow() \
				.lined(Color("d23a26") if is_red else Color("f5bd62"), 2, 3)
	return m.paint()


## 0 beside the lot, up to 1 where everything has sunk into the dark.
func _darkness(cell: Vector2) -> float:
	var nearest := cell.clamp(Vector2.ZERO, Vector2(lot_size - Vector2i.ONE))
	return clampf((cell.distance_to(nearest) - 3.0) / 22.0, 0.0, 1.0)


static func _sheet(small: bool) -> ImageTexture:
	if not _sheets.has(small):
		_sheets[small] = ImageTexture.create_from_image(GroundArt.sheet(small))
	return _sheets[small]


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
			if Neighbourhood.ground_at(cell + GroundArt.EDGES_FROM[side], lot_size) == GroundArt.Kind.GRASS:
				_edges.add(cell, GroundArt.grass_edge(side, cell), _darkness)


func _add(art: SolidModel.Picture, cell: Vector2, size := Vector2.ONE) -> void:
	var middle := cell + (size - Vector2.ONE) / 2.0
	var darkness := _darkness(middle)
	if darkness == 1.0:
		return
	var piece := Piece.new()
	piece.depth = middle.x + middle.y
	piece.texture = art.texture
	piece.size = art.size()
	piece.at = IsoGrid.point_to_screen(cell).round() + art.offset
	piece.nearness = 1.0 - darkness
	piece.foot = IsoGrid.point_to_screen(middle).y
	_pieces.append(piece)


func _add_station() -> void:
	_add(_shared(&"station", _paint_station), Vector2(-8, 2), Vector2(2, 7))
	var platform := _shared(&"platform", _paint_platform)
	for y in range(-6, 18, 2):
		_add(platform, Vector2(-9, y), Vector2(1, 2))

	var pole := _shared(&"pole", _paint_pole)
	var tree := _shared(&"tree", _paint_tree)
	for y in range(-12, 48, 6):
		_add(pole, Vector2(-1, y + 2))
		_add(pole, Vector2(-13, y))
	for y in range(-18, 48, 3):
		_add(tree, Vector2(-15 - posmod(y * 5, 4), y))


## What belongs around the lot, unless the lot needs the room. `at` may not depend
## on the size of the lot: homes don't move when the player buys land.
func _add_if_free(art: SolidModel.Picture, at: Vector2i, size := Vector2i.ONE) -> void:
	if Neighbourhood.is_free(Rect2i(at, size), lot_size):
		_add(art, Vector2(at), Vector2(size))


func _add_far_homes() -> void:
	var homes := HomeArt.pictures(Facing.DOWN_LEFT)
	var tree := _shared(&"tree", _paint_tree)
	for row in 5:
		for column in COLUMNS:
			var cell := Vector2i(column * 4 + row % 2, -4 - row * 4)
			_add_if_free(homes[(column * 3 + row) % 4], cell, Vector2i(3, 2))
			if (column + row) % 2 == 0:
				_add_if_free(tree, cell + Vector2i(3, 0))


## Homes nearer the viewer stand far enough away not to hide the lot.
func _add_near_homes() -> void:
	var below_left := HomeArt.pictures(Facing.DOWN_LEFT)
	var below_right := HomeArt.pictures(Facing.DOWN_RIGHT)
	var tree := _shared(&"tree", _paint_tree)
	for row in ROWS:
		for column in COLUMNS:
			var along := column * 4 + row % 2
			_add_if_free(below_left[(column + row * 3) % 4], Vector2i(along, 16 + row * 4), Vector2i(3, 2))
			var cell := Vector2i(16 + row * 4, 9 - along)
			if cell.y < -1:
				continue  # The far homes stand here.
			_add_if_free(below_right[(column * 3 + row) % 4], cell, Vector2i(2, 3))
			if (column + row) % 2 == 1:
				_add_if_free(tree, cell + Vector2i(0, 3))


## A low bamboo fence along the far edges, open at the gate.
func _add_fence() -> void:
	for facing: int in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT]:
		var art := PaintedArt.picture("fence-%d" % facing, _small)
		for i in (lot_size.x if facing == Facing.DOWN_LEFT else lot_size.y):
			var inside := Vector2i(i, 0) if facing == Facing.DOWN_LEFT else Vector2i(0, i)
			if not inside in MarketLayout.GATE:
				_add(art, inside - Facing.ahead(facing))


## Painted once, however often the scene is made.
static func _shared(key: StringName, paint: Callable) -> SolidModel.Picture:
	if not _painted.has(key):
		_painted[key] = paint.call()
	return _painted[key]


static func _paint_station() -> SolidModel.Picture:
	var m := SolidModel.small(Vector2(112, 32))
	m.box(Vector3(0, 4, 0), Vector3(112, 24, 18), Color("b39a72")).striped(Color("a68d67"), 0, 4)
	m.box(Vector3(0, 27, 0), Vector3(112, 1.5, 6), ItemArt.DARK_WOOD)
	for x: float in [6, 20, 82, 96]:
		m.box(Vector3(x, 28, 8), Vector3(9, 0.5, 6), HomeArt.LIT).glow().striped(Color("c98f45"), 0, 3)
	# A wide lit doorway facing the gate, under its own small roof.
	m.box(Vector3(42, 28, 0), Vector3(28, 0.5, 13), Color("ffdf9a")).glow().striped(Color("e0ab5c"), 0, 7)
	m.gable(Vector3(-3, 0, 18), Vector3(118, 32, 13), Color("5a6078")).striped(Color("535970"), 0, 3)
	m.box(Vector3(38, 28, 15), Vector3(36, 6, 2), Color("8a4a3c"))
	# A name board and a clock.
	m.box(Vector3(44, 32, 17), Vector3(24, 1, 6), ItemArt.CREAM)
	m.box(Vector3(47, 33, 19), Vector3(18, 0.5, 2), NIGHT).striped(ItemArt.CREAM, 0, 2)
	m.ball(Vector3(56, 31, 28), Vector3(4, 2, 4), Color("fff3cf")).glow()
	return m.face(Facing.DOWN_RIGHT).paint()


static func _paint_platform() -> SolidModel.Picture:
	var p := SolidModel.small(Vector2(32, 16))
	p.box(Vector3(0, 0, 0), Vector3(32, 14, 5), Color("9a959c"))
	p.box(Vector3(15, 6, 5), Vector3(2, 2, 17), ItemArt.CREAM)
	p.awning(Vector2(0, 0), Vector2(32, 14), 25, 22, Color("6d7f86"))
	return p.face(Facing.DOWN_RIGHT).paint()


static func _paint_pole() -> SolidModel.Picture:
	var wood := Color("6a5a50")
	var m := SolidModel.small(Vector2(16, 16))
	m.box(Vector3(7, 7, 0), Vector3(1.5, 1.5, 46), wood)
	m.box(Vector3(2, 7, 40), Vector3(11, 1, 1.5), wood)
	m.box(Vector3(4, 7, 36), Vector3(7, 1, 1.5), wood)
	return m.paint()


static func _paint_tree() -> SolidModel.Picture:
	var m := SolidModel.small(Vector2(16, 16))
	m.box(Vector3(7, 7, 0), Vector3(2, 2, 8), ItemArt.DARK_WOOD)
	m.ball(Vector3(8, 8, 14), Vector3(7, 7, 7), Color("466a45"))
	m.ball(Vector3(6, 9, 19), Vector3(5, 5, 5), Color("547a4c"))
	return m.paint()
