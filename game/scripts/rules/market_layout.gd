class_name MarketLayout
extends RefCounted
## What stands where on the lot, and what is allowed to.
##
## Reasons are short texts to show the player; "" means there is no objection.

## Where visitors come and go. Only paths may lie here.
const GATE: Array[Vector2i] = [Vector2i(0, 5), Vector2i(0, 6)]

var size: Vector2i
## Goes up with every change, so others can tell that they must look again.
var version := 0

var _items: Dictionary[int, PlacedItem] = {}
var _standing: Dictionary[Vector2i, PlacedItem] = {}
var _ground: Dictionary[Vector2i, PlacedItem] = {}
# Ids are never reused, so nobody mistakes a new stall for one that was removed.
var _next_id := 1


func _init(p_size := Land.SMALLEST) -> void:
	size = p_size


## Why an item can't go here, or "" if it can. When moving something, pass its
## id so that it isn't in its own way.
func why_not(type_id: StringName, cell: Vector2i, facing := 0, moving_id := 0) -> String:
	var type := Catalogue.find(type_id)
	if type == null:
		return "There is no such item"
	var cells := type.cells(cell, facing)
	# The whole footprint is checked for each reason in turn, so the reason
	# doesn't depend on which of its cells comes first.
	for covered in cells:
		if not is_inside(covered):
			return "Outside the lot"
	if not type.is_ground():
		for covered in cells:
			if covered in GATE:
				return "Keep the gate clear"
	var layer := _layer(type)
	for covered in cells:
		var other: PlacedItem = layer.get(covered)
		if other != null and other.id != moving_id:
			return "In the way: %s" % other.type.name
	return ""


## Places an item and returns its id, or 0 if it doesn't fit; why_not() says why.
func place(type_id: StringName, cell: Vector2i, facing := 0) -> int:
	if why_not(type_id, cell, facing) != "":
		return 0
	var item := PlacedItem.new()
	item.id = _next_id
	item.type = Catalogue.find(type_id)
	_next_id += 1
	_items[item.id] = item
	_put(item, cell, facing)
	return item.id


## Moves an item, and turns it too if the facing differs. Returns why it can't,
## in which case nothing has changed, or "".
func move(id: int, cell: Vector2i, facing: int) -> String:
	var item := find(id)
	if item == null:
		return "It is no longer there"
	var reason := why_not(item.type.id, cell, facing, id)
	if reason == "":
		_lift(item)
		_put(item, cell, facing)
	return reason


## Turns an item a quarter clockwise. Returns the same as move().
func turn(id: int) -> String:
	var item := find(id)
	if item == null:
		return "It is no longer there"
	return move(id, item.cell, item.facing + 1)


## Returns false if there was nothing with this id.
func remove(id: int) -> bool:
	var item := find(id)
	if item == null:
		return false
	_lift(item)
	_items.erase(id)
	return true


## The item with this id, or null if it has gone.
func find(id: int) -> PlacedItem:
	return _items.get(id)


## Everything on the lot, oldest first.
func items() -> Array[PlacedItem]:
	return _items.values()


## What stands on a cell, not counting ground; null if nothing does.
func standing_at(cell: Vector2i) -> PlacedItem:
	return _standing.get(cell)


## The path on a cell, even if something stands on it; null if there is none.
func ground_at(cell: Vector2i) -> PlacedItem:
	return _ground.get(cell)


## Every cell with a path, even if something stands on it, in no particular order.
func paved_cells() -> Array[Vector2i]:
	return _ground.keys()


## Every cell that something stands on, in no particular order.
func taken_cells() -> Array[Vector2i]:
	return _standing.keys()


func is_inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func is_walkable(cell: Vector2i) -> bool:
	return is_inside(cell) and not _standing.has(cell)


## The cells along an item's front that are on the lot. Something may be
## standing on them: a stall can be blocked off. Empty for things with no front.
func front_cells(id: int) -> Array[Vector2i]:
	var front: Array[Vector2i] = []
	var item := find(id)
	if item != null and item.type.has_front():
		for cell in item.cells():
			var ahead := cell + Facing.ahead(item.facing)
			if is_inside(ahead):
				front.append(ahead)
	return front


## Adds land. Everything stays where it is, so this can't make the lot smaller.
func grow(to: Vector2i) -> void:
	if to != size and to == to.max(size):
		version += 1
		size = to


## The same things with the same ids, to try something out on.
func copy() -> MarketLayout:
	var twin := MarketLayout.new(size)
	for item in items():
		twin._next_id = item.id
		twin.place(item.type.id, item.cell, item.facing)
	twin._next_id = _next_id
	return twin


## Takes over the size and the things of another layout, which mustn't be used
## any more. Everyone who holds on to this one then sees those.
func become(other: MarketLayout) -> void:
	version += 1
	size = other.size
	_items = other._items
	_standing = other._standing
	_ground = other._ground
	_next_id = maxi(_next_id, other._next_id)


## Only holds values that survive being written as JSON.
func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for item in items():
		saved.append({
			"id": item.id,
			"type": String(item.type.id),
			"cell": [item.cell.x, item.cell.y],
			"facing": item.facing,
		})
	return {"size": [size.x, size.y], "next_id": _next_id, "items": saved}


## The layout described by to_dict(), or null if it breaks the rules or isn't
## one at all. It may come from a damaged file, so nothing is taken for granted.
static func from_dict(data: Dictionary) -> MarketLayout:
	if not (_is_pair(data.get("size"), 1) and SavedMarket.is_whole(data.get("next_id"), 1) and data.get("items") is Array):
		push_warning("This is not a layout")
		return null
	var layout := MarketLayout.new(Vector2i(int(data.size[0]), int(data.size[1])))
	for saved: Variant in data.items:
		if not (saved is Dictionary and SavedMarket.is_whole(saved.get("id"), 1) and saved.get("type") is String
				and _is_pair(saved.get("cell"), 0) and SavedMarket.is_whole(saved.get("facing"), 0)):
			push_warning("Layout has something that is not an item: %s" % str(saved))
			return null
		# place() hands out the next id, so aim it at the one to restore.
		layout._next_id = int(saved.id)
		if layout._items.has(layout._next_id):
			push_warning("Layout has a repeated id: %s" % saved)
			return null
		var cell := Vector2i(int(saved.cell[0]), int(saved.cell[1]))
		if layout.place(StringName(saved.type), cell, int(saved.facing)) == 0:
			push_warning("%s: %s" % [layout.why_not(StringName(saved.type), cell, int(saved.facing)), saved])
			return null
	layout._next_id = int(data.next_id)
	for id in layout._items:
		layout._next_id = maxi(layout._next_id, id + 1)
	return layout


static func _is_pair(value: Variant, least: int) -> bool:
	return value is Array and value.size() == 2 and value.all(SavedMarket.is_whole.bind(least))


func _layer(type: ItemType) -> Dictionary[Vector2i, PlacedItem]:
	return _ground if type.is_ground() else _standing


func _put(item: PlacedItem, cell: Vector2i, facing: int) -> void:
	version += 1
	item.cell = cell
	# Things without a front look the same from every side, so keep one facing.
	item.facing = Facing.normalized(facing) if item.type.has_front() else 0
	for covered in item.cells():
		_layer(item.type)[covered] = item


func _lift(item: PlacedItem) -> void:
	version += 1
	for covered in item.cells():
		_layer(item.type).erase(covered)
