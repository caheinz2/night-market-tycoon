class_name MarketSenses
extends RefCounted
## What can be seen and smelled on a layout as it stood when this was made.


class StallSign:
	var id: int
	var middle: Vector2
	var ahead: Vector2
	var brightness: float
	## How bright it would be with one more lantern, beside it.
	var brightness_if_lit: float
	var smells: bool
	var seen_from: float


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
		if light_reach(item.type) > 0.0:
			var strength := CrowdTuning.STALL_LIGHT if item.type.is_stall() else CrowdTuning.LANTERN_LIGHT
			_add_light(item.middle(), strength, light_reach(item.type))
		if smell_reach(item.type) > 0.0:
			_add(_smell, item.middle(), CrowdTuning.SMELL, smell_reach(item.type))
	for item in layout.items():
		if item.type.is_stall():
			stalls.append(_sign(item, layout))


## How far from its middle a thing gives light, in cells, or 0.
static func light_reach(type: ItemType) -> float:
	if type.is_stall():
		return CrowdTuning.STALL_REACH
	return CrowdTuning.LANTERN_REACH if type.kind == ItemType.Kind.LIGHT else 0.0


## How far from its middle a thing can be smelled, in cells, or 0.
static func smell_reach(type: ItemType) -> float:
	return CrowdTuning.SMELL_REACH if type.kind == ItemType.Kind.FOOD_STALL else 0.0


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
	return _chance(stall, from, stall.brightness, stall.ahead)


## The same if the stall were different, for each StallSpot.Change.
func chances_if_changed(stall: StallSign, from: Vector2) -> PackedFloat64Array:
	var ahead := Vector2i(stall.ahead)
	return PackedFloat64Array([
		_chance(stall, from, stall.brightness_if_lit, stall.ahead),
		_chance(stall, from, stall.brightness, Vector2(-ahead.y, ahead.x)),
		_chance(stall, from, stall.brightness, -stall.ahead),
		_chance(stall, from, stall.brightness, Vector2(ahead.y, -ahead.x)),
	])


func stall(id: int) -> StallSign:
	for sign in stalls:
		if sign.id == id:
			return sign
	return null


func _chance(stall: StallSign, from: Vector2, brightness: float, ahead: Vector2) -> float:
	var away := from - stall.middle
	var distance := away.length()
	var sight := brightness * _fade(distance, (CrowdTuning.SIGHT_DARK + CrowdTuning.SIGHT_LIT * brightness) * stall.seen_from)
	if sight > 0.0 and distance > 0.0:
		# From beside or behind the counter there is little to see.
		var in_front := maxf(0.0, away.dot(ahead) / distance)
		sight *= lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, in_front)
	var smell := CrowdTuning.SMELL * _fade(distance, CrowdTuning.SMELL_REACH) if stall.smells else 0.0
	return CrowdTuning.LOOK_CATCHES * _together(sight, smell)


func _sign(item: PlacedItem, layout: MarketLayout) -> StallSign:
	var stall := StallSign.new()
	stall.id = item.id
	stall.middle = item.middle()
	stall.ahead = Vector2(Facing.ahead(item.facing))
	stall.seen_from = item.type.seen_from
	stall.smells = item.type.kind == ItemType.Kind.FOOD_STALL
	var cells := item.cells() + layout.front_cells(item.id)
	for cell in cells:
		stall.brightness += light_at(cell) / cells.size()
	# Right at its end, in line with the counter.
	var covered := item.cells()
	var beside := Vector2(covered[-1] * 2 - covered[-2])
	for cell in cells:
		var lantern := CrowdTuning.LANTERN_LIGHT * _fade(beside.distance_to(Vector2(cell)), CrowdTuning.LANTERN_REACH)
		stall.brightness_if_lit += _together(light_at(cell), lantern) / cells.size()
	return stall


func _add_light(middle: Vector2, strength: float, reach: float) -> void:
	_add(_light, middle, strength, reach)
	for y in _rows_near(middle, reach):
		for x in _columns_near(middle, reach):
			var i: int = y * _size.x + x
			var glow := strength / CrowdTuning.LANTERN_LIGHT * _fade(middle.distance_to(Vector2(x, y)), reach)
			_glow[i] = maxf(_glow[i], glow)


func _add(map: PackedFloat64Array, middle: Vector2, strength: float, reach: float) -> void:
	for y in _rows_near(middle, reach):
		for x in _columns_near(middle, reach):
			var i: int = y * _size.x + x
			map[i] = _together(map[i], strength * _fade(middle.distance_to(Vector2(x, y)), reach))


## Only what can be reached: this is done anew for every cell the mouse crosses.
func _rows_near(middle: Vector2, reach: float) -> Array:
	return range(maxi(0, ceili(middle.y - reach)), mini(_size.y, floori(middle.y + reach) + 1))


func _columns_near(middle: Vector2, reach: float) -> Array:
	return range(maxi(0, ceili(middle.x - reach)), mini(_size.x, floori(middle.x + reach) + 1))


## Each one only fills part of what is still missing, so more of the same in
## one spot adds less and less.
static func _together(a: float, b: float) -> float:
	return 1.0 - (1.0 - a) * (1.0 - b)


static func _fade(distance: float, reach: float) -> float:
	return maxf(0.0, 1.0 - distance / reach)
