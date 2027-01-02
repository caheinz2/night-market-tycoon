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
	var sells_goods: bool
	var seen_from: float
	## From farther off than this nothing of it can be noticed, whatever it changed.
	var reach: float
	## How far off it can be seen, as it is and with one more lantern.
	var sight: float
	var _sight_if_lit: float


## How likely one look around from somewhere is to notice a stall, as it is and
## if it were different: see StallSpot.Change.
class Look:
	var chance: float
	var if_lit: float
	var turned_1: float
	var turned_2: float
	var turned_3: float


	func _init(p_chance := 0.0, p_if_lit := 0.0, p_turned_1 := 0.0, p_turned_2 := 0.0, p_turned_3 := 0.0) -> void:
		chance = p_chance
		if_lit = p_if_lit
		turned_1 = p_turned_1
		turned_2 = p_turned_2
		turned_3 = p_turned_3


var stalls: Array[StallSign] = []

var _size: Vector2i
var _light: PackedFloat64Array
var _glow: PackedFloat64Array
var _smell: PackedFloat64Array
# How much is left of something at each cell around it, by where in its cell its
# middle is and how far it reaches.
static var _fades: Dictionary[Vector3, PackedFloat64Array] = {}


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
			_add_smell(item.middle(), smell_reach(item.type))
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


## The chance that one look around from here is enough to notice a stall. The same
## as look_at() finds, but quicker.
func chance_to_notice(stall: StallSign, from: Vector2) -> float:
	var away := from - stall.middle
	var distance := away.length()
	var sight := stall.brightness * maxf(0.0, 1.0 - distance / stall.sight)
	if sight > 0.0 and distance > 0.0:
		# From beside or behind the counter there is little to see.
		sight *= lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, maxf(0.0, away.dot(stall.ahead) / distance))
	if not stall.smells:
		return CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight))
	return CrowdTuning.LOOK_CATCHES * _together(sight, CrowdTuning.SMELL * maxf(0.0, 1.0 - distance / CrowdTuning.SMELL_REACH))


## Fills in a look at a stall. Asked for hundreds of times a step, so it is
## all in one place, and the caller can bring the same Look each time.
func look_at(stall: StallSign, from: Vector2, look: Look) -> void:
	var away := from - stall.middle
	var distance := away.length()
	var smell := 0.0
	if stall.smells:
		smell = CrowdTuning.SMELL * maxf(0.0, 1.0 - distance / CrowdTuning.SMELL_REACH)
	var unsmelled := 1.0 - smell
	var sight := stall.brightness * maxf(0.0, 1.0 - distance / stall.sight)
	var sight_if_lit := stall.brightness_if_lit * maxf(0.0, 1.0 - distance / stall._sight_if_lit)
	var ahead := 1.0
	var turned_1 := 1.0
	var turned_2 := 1.0
	var turned_3 := 1.0
	if distance > 0.0:
		var in_front := away.dot(stall.ahead) / distance
		var beside := away.dot(Vector2(-stall.ahead.y, stall.ahead.x)) / distance
		ahead = lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, maxf(0.0, in_front))
		turned_1 = lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, maxf(0.0, beside))
		turned_2 = lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, maxf(0.0, -in_front))
		turned_3 = lerpf(CrowdTuning.SIGHT_FROM_BEHIND, 1.0, maxf(0.0, -beside))
	look.chance = CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight * ahead) * unsmelled)
	look.if_lit = CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight_if_lit * ahead) * unsmelled)
	look.turned_1 = CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight * turned_1) * unsmelled)
	look.turned_2 = CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight * turned_2) * unsmelled)
	look.turned_3 = CrowdTuning.LOOK_CATCHES * (1.0 - (1.0 - sight * turned_3) * unsmelled)


func stall(id: int) -> StallSign:
	for sign in stalls:
		if sign.id == id:
			return sign
	return null


## How many times as far off the decorations right beside a stall let it be seen, or
## 0. The best one counts, as a second banner says nothing new.
static func shown_off(stall: PlacedItem, layout: MarketLayout) -> float:
	var best := 0.0
	var cells := stall.cells()
	for y in range(cells[0].y - 1, cells[-1].y + 2):
		for x in range(cells[0].x - 1, cells[-1].x + 2):
			var beside := layout.standing_at(Vector2i(x, y))
			if beside != null:
				best = maxf(best, beside.type.shows_off)
	return best


func _sign(item: PlacedItem, layout: MarketLayout) -> StallSign:
	var stall := StallSign.new()
	stall.id = item.id
	stall.middle = item.middle()
	stall.ahead = Vector2(Facing.ahead(item.facing))
	stall.seen_from = item.type.seen_from
	var shown := shown_off(item, layout)
	stall.sells_goods = item.type.kind == ItemType.Kind.GOODS_STALL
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
	stall.sight = _sight_of(stall.brightness, stall.seen_from, shown)
	stall._sight_if_lit = _sight_of(stall.brightness_if_lit, stall.seen_from, shown)
	stall.reach = maxf(stall.sight, stall._sight_if_lit)
	if stall.smells:
		stall.reach = maxf(stall.reach, CrowdTuning.SMELL_REACH)
	return stall


## How far off a stall can be seen. A banner needs light to be seen itself, so it counts
## more the better the stall is lit, and not on top of what makes the stall itself easy to see.
static func _sight_of(brightness: float, seen_from: float, shown: float) -> float:
	var times := maxf(seen_from, lerpf(1.0, shown, brightness)) if shown > 0.0 else seen_from
	return (CrowdTuning.SIGHT_DARK + CrowdTuning.SIGHT_LIT * brightness) * times


func _add_light(middle: Vector2, strength: float, reach: float) -> void:
	var fades := _fades_around(middle, reach)
	var pull := strength / CrowdTuning.LANTERN_LIGHT
	var around := _cells_near(middle, reach)
	var inside := around.intersection(Rect2i(Vector2i.ZERO, _size))
	for y in range(inside.position.y, inside.end.y):
		var i := y * _size.x + inside.position.x
		var k := (y - around.position.y) * around.size.x + inside.position.x - around.position.x
		for x in inside.size.x:
			var fade := fades[k + x]
			if fade > 0.0:
				_light[i + x] = 1.0 - (1.0 - _light[i + x]) * (1.0 - strength * fade)
				_glow[i + x] = maxf(_glow[i + x], pull * fade)


func _add_smell(middle: Vector2, reach: float) -> void:
	var fades := _fades_around(middle, reach)
	var around := _cells_near(middle, reach)
	var inside := around.intersection(Rect2i(Vector2i.ZERO, _size))
	for y in range(inside.position.y, inside.end.y):
		var i := y * _size.x + inside.position.x
		var k := (y - around.position.y) * around.size.x + inside.position.x - around.position.x
		for x in inside.size.x:
			var fade := fades[k + x]
			if fade > 0.0:
				_smell[i + x] = 1.0 - (1.0 - _smell[i + x]) * (1.0 - CrowdTuning.SMELL * fade)


## Row by row. Things only ever stand on whole cells, so there are few different ones.
static func _fades_around(middle: Vector2, reach: float) -> PackedFloat64Array:
	var key := Vector3(fposmod(middle.x, 1.0), fposmod(middle.y, 1.0), reach)
	if not _fades.has(key):
		var fades := PackedFloat64Array()
		var around := _cells_near(middle, reach)
		for y in range(around.position.y, around.end.y):
			for x in range(around.position.x, around.end.x):
				fades.append(_fade(middle.distance_to(Vector2(x, y)), reach))
		_fades[key] = fades
	return _fades[key]


## Only what can be reached: this is done anew for every cell the mouse crosses.
## They may be off the lot.
static func _cells_near(middle: Vector2, reach: float) -> Rect2i:
	var first := Vector2i((middle - Vector2(reach, reach)).ceil())
	return Rect2i(first, Vector2i((middle + Vector2(reach, reach)).floor()) - first + Vector2i.ONE)


## Each one only fills part of what is still missing, so more of the same in
## one spot adds less and less.
static func _together(a: float, b: float) -> float:
	return 1.0 - (1.0 - a) * (1.0 - b)


static func _fade(distance: float, reach: float) -> float:
	return maxf(0.0, 1.0 - distance / reach)
