class_name GroundArt
extends RefCounted
## Ground tiles: 32×16 diamonds that meet without gaps or overlaps.

enum Kind { DIRT, PATH, STREET, KERB, GRASS, GRAVEL, RAIL, YARD }

## From the centre of a cell to the top-left of its tile.
const OFFSET := Vector2(-16, -8)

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

static var _overlays: Dictionary[String, Texture2D] = {}


## `variant` changes the speckles, so that large areas don't show a pattern.
static func tile(kind: Kind, variant: int) -> SolidModel.Picture:
	var rng := RandomNumberGenerator.new()
	rng.seed = kind * 100 + variant
	var image := Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	for row in 16:
		for column in 32:
			var at := _ground_at(column, row)
			var speckle := rng.randf()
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
		return color if absf(x - y) < 1.5 or absf(x + y - 16.0) < 1.5 else Color.TRANSPARENT)


## A line along the edge of a cell that a front faces.
static func front_edge(facing: int, color: Color) -> Texture2D:
	var ahead := Vector2(Facing.ahead(facing))
	return _overlay("edge %s %d" % [color.to_html(), facing], func(x: float, y: float) -> Color:
		var from_middle := Vector2(x - 8.0, y - 8.0).dot(ahead)
		return color if from_middle > 6.0 else Color.TRANSPARENT)


## Kept once painted: drawing a texture doesn't keep it alive.
static func _overlay(key: String, color_at: Callable) -> Texture2D:
	if _overlays.has(key):
		return _overlays[key]
	var image := Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	for row in 16:
		for column in 32:
			var at := _ground_at(column, row)
			if _is_on_tile(at):
				image.set_pixel(column, row, color_at.call(at.x, at.y))
	_overlays[key] = ImageTexture.create_from_image(image)
	return _overlays[key]


## The spot on a 16×16 cell that a tile pixel shows.
static func _ground_at(column: int, row: int) -> Vector2:
	var across := (column + 0.5 - 16.0) / 2.0
	return Vector2(row + 0.5 + across, row + 0.5 - across)


static func _is_on_tile(at: Vector2) -> bool:
	return at.x >= 0.0 and at.x < 16.0 and at.y >= 0.0 and at.y < 16.0


static func _color_at(kind: Kind, x: float, y: float, speckle: float) -> Color:
	var color := COLORS[kind]
	match kind:
		Kind.PATH:
			# Flagstones: two rows, with the joints staggered.
			var along := fposmod(x + (4.0 if y < 8.0 else 0.0), 8.0)
			if along < 1.0 or fposmod(y, 8.0) < 1.0:
				return color.darkened(0.35)
			return color.darkened(0.06) if speckle < 0.2 else color
		Kind.RAIL:
			if absf(x - 4.5) < 0.8 or absf(x - 11.5) < 0.8:
				return Color("b7b3c0")
			if x > 2.0 and x < 14.0 and fposmod(y, 4.0) < 1.6:
				return Color("4b3a33")
	if speckle < 0.08:
		return color.darkened(0.14)
	return color.lightened(0.07) if speckle > 0.94 else color
