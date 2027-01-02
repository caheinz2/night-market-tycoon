class_name Neighbourhood
extends RefCounted
## What kind of place each cell around the lot is, for every size the lot can have.
## Cells are the lot's own, going on past its edges. Ask is_free() before putting
## a home or a tree anywhere: places stay where they are when the lot grows, and
## only what is then in its way has to go.

## On the near sides, this much beside the lot stays clear: grass, a lane and a
## field. Anything tall would hide the lot. It is also the land that is for sale.
const CLEAR_NEAR := Land.STRIP
## On the far side there is only the fence and some grass.
const CLEAR_FAR := 2
## The street and the railway are on this side of x = 0.
const STREET_FROM := -1
## Two lanes lead away from the market and never move. The lane around the lot
## joins them, however large it is.
const LANES_AWAY: Array[int] = [-2, 13]


## Whether these cells are free for homes, trees and the like beside a lot of
## this size. Nothing here knows of other homes.
static func is_free(cells: Rect2i, lot: Vector2i) -> bool:
	if cells.position.x <= STREET_FROM or cells.intersects(_kept_clear(lot)):
		return false
	for y in LANES_AWAY:
		if cells.position.y <= y and y < cells.end.y and cells.end.x > lot.x + 1:
			return false
	return true


static func ground_at(cell: Vector2i, lot: Vector2i) -> GroundArt.Kind:
	if Rect2i(Vector2i.ZERO, lot).has_point(cell):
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
	if _is_lane(cell, lot):
		return GroundArt.Kind.LANE
	return GroundArt.Kind.GRASS if _kept_clear(lot).has_point(cell) else GroundArt.Kind.YARD


static func _is_lane(cell: Vector2i, lot: Vector2i) -> bool:
	var beside := lot + Vector2i.ONE
	if cell.x > beside.x:
		return cell.y in LANES_AWAY
	return (cell.y == beside.y) or (cell.x == beside.x and cell.y >= LANES_AWAY[0] and cell.y < beside.y)


static func _kept_clear(lot: Vector2i) -> Rect2i:
	return Rect2i(0, -CLEAR_FAR, lot.x + CLEAR_NEAR, lot.y + CLEAR_FAR + CLEAR_NEAR)
