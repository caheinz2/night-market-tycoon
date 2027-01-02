class_name Decorations
extends RefCounted
## What the decorations on a layout do to whoever strolls about, as it stood when this was
## made. What a banner does for a stall is in MarketSenses.


class Spot:
	var id: int
	var type: ItemType
	var middle: Vector2
	## Where people can stand beside it and get home from.
	var around: Array[Vector2i] = []


var _size: Vector2i
var _spots: Dictionary[int, Spot] = {}
var _heard: Array[Spot] = []
var _refreshing: Array[Spot] = []
# By cell, the nearest that cheers people up there, or null. Empty if there is none at all.
var _cheering: Array[Spot] = []


func _init(layout: MarketLayout, map: WalkMap) -> void:
	_size = layout.size
	for item in layout.items():
		if item.type.kind != ItemType.Kind.DECORATION:
			continue
		var spot := Spot.new()
		spot.id = item.id
		spot.type = item.type
		spot.middle = item.middle()
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				var cell := item.cell + Vector2i(x, y)
				if layout.is_walkable(cell) and map.leads_out(cell):
					spot.around.append(cell)
		# One that nobody can get to mustn't keep them from another farther off.
		if spot.around.is_empty():
			continue
		if item.type.cheers > 0.0:
			_mark_cheering(spot)
		elif item.type.heard_from > 0.0:
			_heard.append(spot)
		elif item.type.refreshes > 0.0:
			_refreshing.append(spot)
		else:
			continue
		_spots[spot.id] = spot


## Whether there is none that does anything to strollers.
func is_empty() -> bool:
	return _spots.is_empty()


func find(id: int) -> Spot:
	return _spots.get(id)


func is_around(cell: Vector2i, id: int) -> bool:
	return _spots.has(id) and cell in _spots[id].around


func cheering_at(cell: Vector2i) -> Spot:
	return null if _cheering.is_empty() else _cheering[cell.y * _size.x + cell.x]


func nearest_refreshing(from: Vector2) -> Spot:
	var best: Spot = null
	var nearest := INF
	for spot in _refreshing:
		var distance := from.distance_to(spot.middle)
		if distance <= spot.type.refreshes_within and distance < nearest:
			best = spot
			nearest = distance
	return best


## The nearest chimes that someone with these ears follows, leaving out those that
## sound like some they have followed before.
func nearest_heard(from: Vector2, keen_ears: float, before: Array[Vector2]) -> Spot:
	var best: Spot = null
	var nearest := INF
	for spot in _heard:
		var distance := from.distance_to(spot.middle)
		if distance > spot.type.heard_from * keen_ears or distance >= nearest:
			continue
		if before.any(func(place: Vector2) -> bool: return place.distance_to(spot.middle) < CrowdTuning.CHIMES_BLEND):
			continue
		best = spot
		nearest = distance
	return best


func _mark_cheering(spot: Spot) -> void:
	if _cheering.is_empty():
		_cheering.resize(_size.x * _size.y)
	var reach := ceili(spot.type.cheers_within)
	var middle := Vector2i(spot.middle)
	for y in range(maxi(0, middle.y - reach), mini(_size.y, middle.y + reach + 1)):
		for x in range(maxi(0, middle.x - reach), mini(_size.x, middle.x + reach + 1)):
			var distance := spot.middle.distance_to(Vector2(x, y))
			var other := _cheering[y * _size.x + x]
			if distance <= spot.type.cheers_within and (other == null or distance < other.middle.distance_to(Vector2(x, y))):
				_cheering[y * _size.x + x] = spot
