class_name GroundArt
extends RefCounted
## Ground tiles: 64×32 diamonds that meet without gaps or overlaps.

enum Kind { DIRT, PATH, STREET, KERB, GRASS, GRAVEL, RAIL, YARD }

## From the centre of a cell to the top-left of its tile.
const OFFSET := -IsoGrid.TILE_SIZE / 2.0
const SIZE := Vector2i(IsoGrid.TILE_SIZE)
const CELL := SolidModel.CELL

const COLORS: Dictionary[Kind, Color] = {
	Kind.DIRT: Color("8a6b52"),
	Kind.PATH: Color("b9ad98"),
	Kind.STREET: Color("5d5a66"),
	Kind.KERB: Color("8f8b90"),
	Kind.GRASS: Color("56704a"),
	Kind.GRAVEL: Color("77706e"),
	Kind.RAIL: Color("6b6260"),
	Kind.YARD: Color("6d6a55"),
}

## The stones of a path within its cell.
const STONES: Array[Rect2] = [
	Rect2(0, 0, 20, 12), Rect2(20, 0, 12, 20), Rect2(12, 20, 20, 12), Rect2(0, 12, 12, 20), Rect2(12, 12, 8, 8),
]
const MOSS := Color("6f7a58")

static var _overlays: Dictionary[String, Texture2D] = {}


## `variant` changes the speckles, so that large areas don't show a pattern.
static func tile(kind: Kind, variant: int) -> SolidModel.Picture:
	var rng := RandomNumberGenerator.new()
	rng.seed = kind * 100 + variant
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for row in SIZE.y:
		var speckle := 0.0
		for column in SIZE.x:
			var at := _ground_at(column, row)
			# Specks are two pixels wide, to lie flat.
			if column % 2 == 0:
				speckle = rng.randf()
			if _is_on_tile(at):
				var color := _color_at(kind, at.x, at.y, speckle) * SolidModel.DUSK
				color.a = 1.0
				image.set_pixel(column, row, color)
	return SolidModel.Picture.new(image, OFFSET)


## A see-through colour over a cell.
static func wash(color: Color) -> Texture2D:
	return _overlay("wash " + color.to_html(), func(_x: float, _y: float) -> Color:
		return Color(color, 0.35))


static func cross(color: Color) -> Texture2D:
	return _overlay("cross " + color.to_html(), func(x: float, y: float) -> Color:
		return color if absf(x - y) < 3.0 or absf(x + y - CELL) < 3.0 else Color.TRANSPARENT)


## A line along the edge of a cell that a front faces.
static func front_edge(facing: int, color: Color) -> Texture2D:
	var ahead := Vector2(Facing.ahead(facing))
	return _overlay("edge %s %d" % [color.to_html(), facing], func(x: float, y: float) -> Color:
		var from_middle := Vector2(x - CELL / 2.0, y - CELL / 2.0).dot(ahead)
		return color if from_middle > 12.0 else Color.TRANSPARENT)


## Kept once painted: drawing a texture doesn't keep it alive.
static func _overlay(key: String, color_at: Callable) -> Texture2D:
	if _overlays.has(key):
		return _overlays[key]
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for row in SIZE.y:
		for column in SIZE.x:
			var at := _ground_at(column, row)
			if _is_on_tile(at):
				image.set_pixel(column, row, color_at.call(at.x, at.y))
	_overlays[key] = ImageTexture.create_from_image(image)
	return _overlays[key]


## The spot on a 32×32 cell that a tile pixel shows.
static func _ground_at(column: int, row: int) -> Vector2:
	var across := (column + 0.5 - SIZE.x / 2.0) / 2.0
	return Vector2(row + 0.5 + across, row + 0.5 - across)


static func _is_on_tile(at: Vector2) -> bool:
	return at.x >= 0.0 and at.x < CELL and at.y >= 0.0 and at.y < CELL


static func _color_at(kind: Kind, x: float, y: float, speckle: float) -> Color:
	var color := COLORS[kind]
	match kind:
		Kind.PATH:
			# Cut stones of two sizes, four long ones around a small one, which
			# go on into the next cell whichever way the path runs.
			var stone := STONES.find_custom(func(area: Rect2) -> bool: return area.has_point(Vector2(x, y)))
			var inside := Vector2(x, y) - STONES[stone].position
			if inside.x < 1.0 or inside.y < 1.0:
				return MOSS if speckle < 0.3 else color.darkened(0.42)
			var worn := color.darkened([0.0, 0.07, 0.03, 0.09, 0.16][stone])
			if inside.x < 2.0 or inside.y < 2.0:
				return worn.lightened(0.16)
			return worn.darkened(0.08) if speckle < 0.12 else worn
		Kind.RAIL:
			if absf(x - 9.0) < 1.5 or absf(x - 23.0) < 1.5:
				return Color("b7b3c0") if fposmod(x, 2.0) < 1.0 else Color("8d8898")
			if x > 4.0 and x < 28.0 and fposmod(y, 8.0) < 3.0:
				return Color("4b3a33")
	if speckle < 0.08:
		return color.darkened(0.14)
	return color.lightened(0.07) if speckle > 0.94 else color
