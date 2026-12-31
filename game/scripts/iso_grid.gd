class_name IsoGrid
extends RefCounted
## Converts between lot cells and screen positions for the angled view.

const TILE_SIZE := Vector2(32, 16)


## The centre of a cell on screen, relative to the centre of cell (0, 0).
static func cell_to_screen(cell: Vector2i) -> Vector2:
	return Vector2(cell.x - cell.y, cell.x + cell.y) * TILE_SIZE / 2.0


## The cell under a screen position; the inverse of cell_to_screen.
static func screen_to_cell(point: Vector2) -> Vector2i:
	var across := point.x / TILE_SIZE.x
	var down := point.y / TILE_SIZE.y
	return Vector2i(roundi(down + across), roundi(down - across))
