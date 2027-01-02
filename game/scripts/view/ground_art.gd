class_name GroundArt
extends RefCounted
## Ground tiles: diamonds of 64×32 units that meet without gaps or overlaps.
## Those of one kind run on into each other, so each cell has to take the tile
## that belongs there. tools/art/ground.py paints them.

enum Kind { DIRT, YARD, GRASS, STREET, LANE, KERB, GRAVEL, RAIL, FIELD }

## From the centre of a cell to the top-left of its tile.
const OFFSET := -IsoGrid.TILE_SIZE / 2.0
const SIZE := Vector2i(IsoGrid.TILE_SIZE)
const CELL := SolidModel.CELL

## In the sheet, the kinds follow each other in rows of COLUMNS tiles. This is how
## many cells it takes each, along x and along y, to start over.
const COLUMNS := 16
const REPEATS: Dictionary[Kind, int] = {
	Kind.DIRT: 8, Kind.YARD: 8, Kind.GRASS: 8, Kind.STREET: 4, Kind.LANE: 4, Kind.KERB: 4, Kind.GRAVEL: 4, Kind.RAIL: 4, Kind.FIELD: 4,
}
## The last row has grass that grows over from the next cell in each direction.
const EDGES_FROM: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]
const EDGE_REPEATS := 4
## How far into a cell that grass reaches at most. There is nothing in the rest of its tile.
const EDGE_DEPTH := 0.45
const PATH_REPEATS := 4

static var _paths: Dictionary[Vector3i, SolidModel.Picture] = {}
static var _overlays: Dictionary[String, Texture2D] = {}


## Where the tile for a cell is in the sheet, counted in tiles.
static func tile(kind: Kind, cell: Vector2i) -> Vector2i:
	var index := 0
	for other in kind:
		index += REPEATS[other as Kind] * REPEATS[other as Kind]
	var size := REPEATS[kind]
	return _in_sheet(index + posmod(cell.y, size) * size + posmod(cell.x, size))


## Grass over the side of a cell, `side` being one of EDGES_FROM.
static func grass_edge(side: int, cell: Vector2i) -> Vector2i:
	var index := 0
	for size: int in REPEATS.values():
		index += size * size
	var along := cell.y if EDGES_FROM[side].x != 0 else cell.x
	return _in_sheet(index + side * EDGE_REPEATS + posmod(along, EDGE_REPEATS))


static func sheet(small: bool) -> Image:
	return PaintedArt.image("ground", small)


static func _in_sheet(index: int) -> Vector2i:
	return Vector2i(index % COLUMNS, index / COLUMNS)


## The piece of paving that belongs on a cell: stones run on into the next one.
static func path(cell: Vector2i, small: bool) -> SolidModel.Picture:
	var key := Vector3i(posmod(cell.x, PATH_REPEATS), posmod(cell.y, PATH_REPEATS), int(small))
	if not _paths.has(key):
		var detail := PaintedArt.detail(small)
		var area := Rect2i(Vector2i(key.x, key.y) * SIZE * detail, SIZE * detail)
		_paths[key] = SolidModel.Picture.new(PaintedArt.image("path", small).get_region(area), OFFSET, detail)
	return _paths[key]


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
