class_name MarketSenses
extends RefCounted
## What can be seen and smelled on a layout as it stood when this was made.


class StallSign:
	var id: int
	var middle: Vector2
	var ahead: Vector2
	var brightness: float
	var smells: bool


var stalls: Array[StallSign] = []

var _size: Vector2i
var _light: PackedFloat64Array
var _glow: PackedFloat64Array
var _smell: PackedFloat64Array


func _init(layout: MarketLayout) -> void:
	_size = layout.size
	_light.resize(_size.x * _size.y)
	_glow.resize(_size.x * _size.y)
	_smell.resize(_size.x * _size.y)
	for item in layout.items():
		var middle := _middle(item)
		if item.type.kind == ItemType.Kind.LIGHT:
			_add_light(middle, CrowdTuning.LANTERN_LIGHT, CrowdTuning.LANTERN_REACH)
		elif item.type.is_stall():
			_add_light(middle, CrowdTuning.STALL_LIGHT, CrowdTuning.STALL_REACH)
			if item.type.kind == ItemType.Kind.FOOD_STALL:
				_add(_smell, middle, CrowdTuning.SMELL, CrowdTuning.SMELL_REACH)
	for item in layout.items():
		if item.type.is_stall():
			stalls.append(_sign(item, layout))


func light_at(cell: Vector2i) -> float:
	return _light[cell.y * _size.x + cell.x]


## How much the strongest light here draws people. It would be 1 in a lantern's
## own cell, where nobody can stand, and stalls glow less. Lights don't add up,
## or a lone lantern would always lose to a lit street.
func glow_at(cell: Vector2i) -> float:
	return _glow[cell.y * _size.x + cell.x]


func smell_at(cell: Vector2i) -> float:
	return _smell[cell.y * _size.x + cell.x]


## The chance that one look around from here is enough to notice a stall.
func chance_to_notice(stall: StallSign, from: Vector2) -> float:
	var away := from - stall.middle
	var distance := away.length()
	var sight := stall.brightness * _fade(distance, CrowdTuning.SIGHT_DARK + CrowdTuning.SIGHT_LIT * stall.brightness)
	if sight > 0.0 and distance > 0.0:
		# From beside or behind the counter there is little to see.
		var in_front := maxf(0.0, away.dot(stall.ahead) / distance)
		sight *= lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, in_front)
	var smell := CrowdTuning.SMELL * _fade(distance, CrowdTuning.SMELL_REACH) if stall.smells else 0.0
	return CrowdTuning.LOOK_CATCHES * _together(sight, smell)


func _sign(item: PlacedItem, layout: MarketLayout) -> StallSign:
	var stall := StallSign.new()
	stall.id = item.id
	stall.middle = _middle(item)
	stall.ahead = Vector2(Facing.ahead(item.facing))
	stall.smells = item.type.kind == ItemType.Kind.FOOD_STALL
	var cells := item.cells() + layout.front_cells(item.id)
	for cell in cells:
		stall.brightness += light_at(cell) / cells.size()
	return stall


func _add_light(middle: Vector2, strength: float, reach: float) -> void:
	_add(_light, middle, strength, reach)
	for y in _size.y:
		for x in _size.x:
			var i := y * _size.x + x
			var glow := strength / CrowdTuning.LANTERN_LIGHT * _fade(middle.distance_to(Vector2(x, y)), reach)
			_glow[i] = maxf(_glow[i], glow)


func _add(map: PackedFloat64Array, middle: Vector2, strength: float, reach: float) -> void:
	for y in _size.y:
		for x in _size.x:
			var i := y * _size.x + x
			map[i] = _together(map[i], strength * _fade(middle.distance_to(Vector2(x, y)), reach))


## Each one only fills part of what is still missing, so more of the same in
## one spot adds less and less.
static func _together(a: float, b: float) -> float:
	return 1.0 - (1.0 - a) * (1.0 - b)


static func _fade(distance: float, reach: float) -> float:
	return maxf(0.0, 1.0 - distance / reach)


static func _middle(item: PlacedItem) -> Vector2:
	var cells := item.cells()
	return (Vector2(cells[0]) + Vector2(cells[-1])) / 2.0
