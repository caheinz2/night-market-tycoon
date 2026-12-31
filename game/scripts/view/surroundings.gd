class_name Surroundings
extends Node2D
## What lies around the lot: a street and the station beyond the upper-left
## edge, homes on the other sides. Only for looks; nothing here has rules.
##
## The far half is drawn behind the lot and the near half in front of it.

## How far the ground reaches: enough for the largest view at the lot's edge.
const REACH := Rect2i(-860, -480, 1720, 1160)
const NIGHT := Color("1f1b3a")
## Sinks far things into the night. A plain tint would turn them black instead.
const DISTANCE_SHADER := "
shader_type canvas_item;
uniform vec3 night : source_color;
varying float nearness;
void vertex() {
	nearness = COLOR.r;
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(mix(night, texel.rgb, nearness), texel.a);
}"
const LIT := Color("ffcf73")
const UNLIT := Color("4c4a5e")

const ROOFS: Array[Color] = [Color("59627d"), Color("6b5a55"), Color("4f6a72"), Color("7a5548")]
const WALLS: Array[Color] = [Color("c9b590"), Color("a5825d"), Color("b9b4a4"), Color("8f6f52")]


class Piece:
	var depth: float
	var texture: Texture2D
	var at: Vector2
	## 1 beside the lot, 0 where the night has swallowed it.
	var nearness: float


var lot_size: Vector2i
var _ground: ImageTexture
var _pieces: Array[Piece] = []


func _init(near: bool, size: Vector2i) -> void:
	lot_size = size
	var shader := Shader.new()
	shader.code = DISTANCE_SHADER
	var fading := ShaderMaterial.new()
	fading.shader = shader
	fading.set_shader_parameter("night", NIGHT)
	material = fading
	if near:
		_add_near_homes()
	else:
		_paint_ground()
		_add_station()
		_add_far_homes()
		_add_fence()
	_pieces.sort_custom(func(a: Piece, b: Piece) -> bool: return a.depth < b.depth)


func _draw() -> void:
	if _ground:
		draw_texture(_ground, REACH.position)
	for piece in _pieces:
		draw_texture(piece.texture, piece.at, Color(piece.nearness, 0, 0))


## The gate, for LotView.things. It comes in two halves, each sorted by
## itself, so that people can walk through between the posts.
static func add_gate(things: Node2D) -> void:
	for half in MarketLayout.GATE.size():
		var m := SolidModel.new(Vector2(16, 16))
		m.box(Vector3(7, 0, 24), Vector3(2, 16, 3), ItemArt.RED)
		m.box(Vector3(7, 0, 19), Vector3(1, 16, 3), ItemArt.CREAM).striped(ItemArt.RED, 1, 4)
		m.box(Vector3(7, 0 if half == 0 else 14, 0), Vector3(2, 2, 29), ItemArt.RED.darkened(0.15))
		m.ball(Vector3(9, 4 if half == 0 else 12, 15), Vector3(2.5, 2.5, 3.5), ItemArt.PAPER).glow()
		var art := m.paint()
		var sprite := Sprite2D.new()
		sprite.texture = art.texture
		sprite.centered = false
		sprite.offset = art.offset
		sprite.position = IsoGrid.point_to_screen(Vector2(MarketLayout.GATE[half]) - Vector2(0.5, 0))
		things.add_child(sprite)


func _kind_at(cell: Vector2i) -> GroundArt.Kind:
	if Rect2i(Vector2i.ZERO, lot_size).has_point(cell):
		return GroundArt.Kind.DIRT
	if cell.x < -13:
		return GroundArt.Kind.GRASS
	match cell.x:
		-1, -5:
			return GroundArt.Kind.KERB
		-2, -3, -4:
			return GroundArt.Kind.STREET
		-10, -12:
			return GroundArt.Kind.RAIL
	if cell.x < 0:
		return GroundArt.Kind.GRAVEL
	if cell.y == lot_size.y + 1 or (cell.x == lot_size.x + 1 and cell.y <= lot_size.y):
		return GroundArt.Kind.STREET
	if cell.y == -1 or cell.y == lot_size.y or cell.x == lot_size.x:
		return GroundArt.Kind.GRASS
	return GroundArt.Kind.YARD


## 0 beside the lot, up to 1 where everything has sunk into the dark.
func _darkness(cell: Vector2) -> float:
	var nearest := cell.clamp(Vector2.ZERO, Vector2(lot_size - Vector2i.ONE))
	return clampf((cell.distance_to(nearest) - 3.0) / 22.0, 0.0, 1.0)


## One picture for all the ground, so that drawing it costs next to nothing.
func _paint_ground() -> void:
	const LEVELS := 12
	const VARIANTS := 4
	var tiles: Dictionary[Vector3i, Image] = {}
	var image := Image.create_empty(REACH.size.x, REACH.size.y, false, Image.FORMAT_RGBA8)
	image.fill(NIGHT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for x in range(-30, lot_size.x + 30):
		for y in range(-30, lot_size.y + 30):
			var cell := Vector2i(x, y)
			var level := roundi(_darkness(cell) * LEVELS)
			if level == LEVELS:
				continue
			var key := Vector3i(_kind_at(cell), rng.randi() % VARIANTS, level)
			if not tiles.has(key):
				tiles[key] = _darkened(GroundArt.tile(key.x as GroundArt.Kind, key.y).image, float(level) / LEVELS)
			var corner := Vector2i(IsoGrid.cell_to_screen(cell)) - Vector2i(16, 8)
			image.blend_rect(tiles[key], Rect2i(0, 0, 32, 16), corner - REACH.position)
	_ground = ImageTexture.create_from_image(image)


func _darkened(image: Image, amount: float) -> Image:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				image.set_pixel(x, y, color.lerp(NIGHT, amount))
	return image


func _add(art: SolidModel.Picture, cell: Vector2, size := Vector2.ONE) -> void:
	var middle := cell + (size - Vector2.ONE) / 2.0
	var darkness := _darkness(middle)
	if darkness == 1.0:
		return
	var piece := Piece.new()
	piece.depth = middle.x + middle.y
	piece.texture = art.texture
	piece.at = IsoGrid.point_to_screen(cell).round() + art.offset
	piece.nearness = 1.0 - darkness
	_pieces.append(piece)


func _add_station() -> void:
	var m := SolidModel.new(Vector2(112, 32))
	m.box(Vector3(0, 4, 0), Vector3(112, 24, 18), Color("b39a72")).striped(Color("a68d67"), 0, 4)
	m.box(Vector3(0, 27, 0), Vector3(112, 1.5, 6), ItemArt.DARK_WOOD)
	for x: float in [6, 20, 82, 96]:
		m.box(Vector3(x, 28, 8), Vector3(9, 0.5, 6), LIT).glow().striped(Color("c98f45"), 0, 3)
	# A wide lit doorway facing the gate, under its own small roof.
	m.box(Vector3(42, 28, 0), Vector3(28, 0.5, 13), Color("ffdf9a")).glow().striped(Color("e0ab5c"), 0, 7)
	m.gable(Vector3(-3, 0, 18), Vector3(118, 32, 13), Color("5a6078")).striped(Color("535970"), 0, 3)
	m.box(Vector3(38, 28, 15), Vector3(36, 6, 2), Color("8a4a3c"))
	# A name board and a clock.
	m.box(Vector3(44, 32, 17), Vector3(24, 1, 6), ItemArt.CREAM)
	m.box(Vector3(47, 33, 19), Vector3(18, 0.5, 2), NIGHT).striped(ItemArt.CREAM, 0, 2)
	m.ball(Vector3(56, 31, 28), Vector3(4, 2, 4), Color("fff3cf")).glow()
	_add(m.face(Facing.DOWN_RIGHT).paint(), Vector2(-8, 2), Vector2(2, 7))

	var p := SolidModel.new(Vector2(32, 16))
	p.box(Vector3(0, 0, 0), Vector3(32, 14, 5), Color("9a959c"))
	p.box(Vector3(15, 6, 5), Vector3(2, 2, 17), ItemArt.CREAM)
	p.awning(Vector2(0, 0), Vector2(32, 14), 25, 22, Color("6d7f86"))
	var platform := p.face(Facing.DOWN_RIGHT).paint()
	for y in range(-6, 18, 2):
		_add(platform, Vector2(-9, y), Vector2(1, 2))

	var pole := _pole()
	var tree := _tree()
	for y in range(-12, 24, 6):
		_add(pole, Vector2(-1, y + 2))
		_add(pole, Vector2(-13, y))
	for y in range(-18, 30, 3):
		_add(tree, Vector2(-15 - posmod(y * 5, 4), y))


func _add_far_homes() -> void:
	var homes := _homes(Facing.DOWN_LEFT)
	var tree := _tree()
	for row in 5:
		for column in 9:
			var cell := Vector2(column * 4 + row % 2, -4 - row * 4)
			_add(homes[(column * 3 + row) % 4], cell, Vector2(3, 2))
			if (column + row) % 2 == 0:
				_add(tree, cell + Vector2(3, 0))


## Homes nearer the viewer stand far enough away not to hide the lot.
func _add_near_homes() -> void:
	var below_left := _homes(Facing.DOWN_LEFT)
	var below_right := _homes(Facing.DOWN_RIGHT)
	var tree := _tree()
	for row in 5:
		for column in 9:
			var along := column * 4 + row % 2
			_add(below_left[(column + row * 3) % 4], Vector2(along, lot_size.y + 4 + row * 4), Vector2(3, 2))
			var cell := Vector2(lot_size.x + 4 + row * 4, lot_size.y - 3 - along)
			if cell.y < -1:
				continue  # The far homes stand here.
			_add(below_right[(column * 3 + row) % 4], cell, Vector2(2, 3))
			if (column + row) % 2 == 1:
				_add(tree, cell + Vector2(0, 3))


## A low bamboo fence along the far edges, open at the gate.
func _add_fence() -> void:
	for facing: int in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT]:
		var m := SolidModel.new(Vector2(16, 16))
		for x: float in [1, 6, 11]:
			m.box(Vector3(x, 13, 0), Vector3(1, 1, 8), Color("a99a5e"))
		m.box(Vector3(0, 14, 5), Vector3(16, 0.5, 1), Color("8f814d"))
		m.box(Vector3(0, 14, 2), Vector3(16, 0.5, 1), Color("8f814d"))
		var art := m.face(facing).paint()
		for i in (lot_size.x if facing == Facing.DOWN_LEFT else lot_size.y):
			var inside := Vector2i(i, 0) if facing == Facing.DOWN_LEFT else Vector2i(0, i)
			if not inside in MarketLayout.GATE:
				_add(art, inside - Facing.ahead(facing))


## One home of each style. Low, with tiled roofs and a few lit windows.
func _homes(facing: int) -> Array[SolidModel.Picture]:
	var homes: Array[SolidModel.Picture] = []
	for style in ROOFS.size():
		var m := SolidModel.new(Vector2(48, 32))
		m.box(Vector3(3, 4, 0), Vector3(42, 24, 14), WALLS[style]).striped(WALLS[style].darkened(0.08), 2, 3)
		m.gable(Vector3(0, 0, 14), Vector3(48, 32, 12), ROOFS[style]).striped(ROOFS[style].darkened(0.12), 0, 3)
		m.box(Vector3(8, 28, 4), Vector3(10, 0.5, 7), UNLIT if style == 1 else LIT).glow()
		m.box(Vector3(26, 28, 0), Vector3(8, 0.5, 11), Color("5a4436"))
		m.box(Vector3(45, 12, 5), Vector3(0.5, 8, 6), LIT if style % 2 == 1 else UNLIT).glow()
		homes.append(m.face(facing).paint())
	return homes


func _pole() -> SolidModel.Picture:
	var wood := Color("6a5a50")
	var m := SolidModel.new(Vector2(16, 16))
	m.box(Vector3(7, 7, 0), Vector3(1.5, 1.5, 46), wood)
	m.box(Vector3(2, 7, 40), Vector3(11, 1, 1.5), wood)
	m.box(Vector3(4, 7, 36), Vector3(7, 1, 1.5), wood)
	return m.paint()


func _tree() -> SolidModel.Picture:
	var m := SolidModel.new(Vector2(16, 16))
	m.box(Vector3(7, 7, 0), Vector3(2, 2, 8), ItemArt.DARK_WOOD)
	m.ball(Vector3(8, 8, 14), Vector3(7, 7, 7), Color("466a45"))
	m.ball(Vector3(6, 9, 19), Vector3(5, 5, 5), Color("547a4c"))
	return m.paint()
