class_name Facing
extends RefCounted
## The four ways an item's front can point, clockwise as seen on screen.

enum { DOWN_RIGHT, DOWN_LEFT, UP_LEFT, UP_RIGHT }

const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]


## Any whole number as a facing, so callers can add and subtract turns freely.
static func normalized(facing: int) -> int:
	return posmod(facing, STEPS.size())


## The step from a cell to the one in front of it.
static func ahead(facing: int) -> Vector2i:
	return STEPS[normalized(facing)]
