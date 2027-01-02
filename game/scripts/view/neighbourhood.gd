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
## More that never move, and turn corners. They start where the lane around the lot
## is, so each reaches it at every size. The test for lanes says if one doesn't.
const LANES: Array[Rect2i] = [
	# Behind the lot, from the street to the lane that leads away at y = -2.
	Rect2i(0, -9, 11, 1), Rect2i(10, -13, 1, 4), Rect2i(11, -13, 14, 1), Rect2i(25, -16, 1, 14),
	Rect2i(18, -30, 1, 17), Rect2i(0, -21, 18, 1), Rect2i(26, -16, 20, 1),
	Rect2i(7, -8, 1, 6),  # Down to the back of the lot, between the tobacco shop and the bathhouse.
	# To the right of it.
	Rect2i(30, -1, 1, 14), Rect2i(31, 5, 15, 1), Rect2i(34, 14, 1, 13),
	# In front of it.
	Rect2i(20, 14, 1, 14), Rect2i(21, 27, 25, 1), Rect2i(6, 14, 1, 17), Rect2i(0, 25, 6, 1),
	Rect2i(7, 30, 3, 1), Rect2i(9, 31, 1, 19), Rect2i(10, 34, 16, 1), Rect2i(26, 28, 1, 22),
]
## Beyond the tracks.
const FIELDS: Array[Rect2i] = [Rect2i(-21, -17, 6, 9), Rect2i(-20, -6, 4, 7), Rect2i(-21, 12, 6, 6), Rect2i(-20, 22, 5, 9)]


## Whether these cells are free for homes, trees and the like beside a lot of
## this size. Nothing here knows of other homes.
static func is_free(cells: Rect2i, lot: Vector2i) -> bool:
	if cells.position.x <= STREET_FROM or cells.intersects(_kept_clear(lot)):
		return false
	for y in LANES_AWAY:
		if cells.position.y <= y and y < cells.end.y and cells.end.x > lot.x + 1:
			return false
	for lane in LANES:
		if lane.intersects(cells):
			return false
	return true


## Whether anything tall here could hide the lot, or would stand on land that is for sale.
static func is_kept_clear(cell: Vector2i, lot: Vector2i) -> bool:
	return _kept_clear(lot).has_point(cell)


static func ground_at(cell: Vector2i, lot: Vector2i) -> GroundArt.Kind:
	if Rect2i(Vector2i.ZERO, lot).has_point(cell):
		return GroundArt.Kind.DIRT
	if cell.x < -13:
		return GroundArt.Kind.FIELD if _has_cell(FIELDS, cell) else GroundArt.Kind.GRASS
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
	# Within the lane around the lot there is no other.
	if cell.x <= beside.x and cell.y >= LANES_AWAY[0] and cell.y <= beside.y:
		return cell.y == beside.y or cell.x == beside.x
	if cell.x > beside.x and cell.y in LANES_AWAY:
		return true
	return _has_cell(LANES, cell)


static func _has_cell(areas: Array[Rect2i], cell: Vector2i) -> bool:
	for area in areas:
		if area.has_point(cell):
			return true
	return false


static func _kept_clear(lot: Vector2i) -> Rect2i:
	return Rect2i(0, -CLEAR_FAR, lot.x + CLEAR_NEAR, lot.y + CLEAR_FAR + CLEAR_NEAR)
