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
