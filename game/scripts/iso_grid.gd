class_name IsoGrid
extends RefCounted
## Converts between lot cells and screen positions for the angled view.

## In units, like every size in the view scripts. Pictures have one or two pixels
## to a unit: see PaintedArt.
const TILE_SIZE := Vector2(64, 32)


## The centre of a cell on screen, relative to the centre of cell (0, 0).
static func cell_to_screen(cell: Vector2i) -> Vector2:
	return point_to_screen(Vector2(cell))


## Like cell_to_screen, for places between cell centres.
static func point_to_screen(point: Vector2) -> Vector2:
	return Vector2(point.x - point.y, point.x + point.y) * TILE_SIZE / 2.0


## The cell under a screen position; the inverse of cell_to_screen.
static func screen_to_cell(point: Vector2) -> Vector2i:
	return Vector2i(screen_to_point(point).round())


## Like screen_to_cell, without rounding to a whole cell.
static func screen_to_point(point: Vector2) -> Vector2:
	var across := point.x / TILE_SIZE.x
	var down := point.y / TILE_SIZE.y
	return Vector2(down + across, down - across)
