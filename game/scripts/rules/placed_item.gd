class_name PlacedItem
extends RefCounted
## Something standing on the lot. Only MarketLayout may change it; everyone
## else reads it, and remembers it by id.

var id: int
var type: ItemType
var cell: Vector2i
var facing: int


func cells() -> Array[Vector2i]:
	return type.cells(cell, facing)


## The middle of what it covers, in cells.
func middle() -> Vector2:
	var covered := cells()
	return (Vector2(covered[0]) + Vector2(covered[-1])) / 2.0
