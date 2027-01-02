class_name WeighedLooks
extends RefCounted
## Who came near each stall, and how likely everyone who looked around would have
## missed it if it had been different in one of the ways in StallSpot.Change. For the
## reports on stalls.
##
## Weighing a look takes longer than taking it, and nothing in the evening depends
## on it. So looks wait here until there is time, or until someone asks.

## One look around by one person.
class Around:
	var visitor_id: int
	var from: Vector2
	var senses: MarketSenses
	## The stalls they knew before. Mustn't be changed afterwards.
	var knew: Dictionary[int, bool]
	## The stalls they noticed with this look.
	var caught: Array[int]
	## Whether they only looked for something to take home.
	var only_goods: bool


const NOTHING: Array[int] = []
## What is known about one person and one stall: first how likely they would have
## missed it, in the order of StallSpot.Change, and then whether they came this near.
const NEAR := 4
const IN_REACH := 5

# By visitor, and then by stall.
var _weighed: Dictionary[int, Dictionary] = {}
var _waiting: Array[Around] = []
# How many of those have been weighed.
var _done := 0
var _look := MarketSenses.Look.new()


func add(around: Around) -> void:
	_waiting.append(around)


## Weighs a part of what waits. That is more when much is waiting, so that little
## is left at the end of an evening.
func weigh_some() -> void:
	_weigh(maxi(20, ceili((_waiting.size() - _done) / 16.0)))


func weigh_all() -> void:
	_weigh(_waiting.size() - _done)


func _weigh(most: int) -> void:
	var until := mini(_waiting.size(), _done + most)
	while _done < until:
		_weigh_one(_waiting[_done])
		_done += 1
	# Taking them out at the front each time would be slow.
	if _done * 2 > _waiting.size():
		_waiting = _waiting.slice(_done)
		_done = 0


func _weigh_one(around: Around) -> void:
	var from := around.from
	var by_stall := _by_stall(around.visitor_id)
	for stall in around.senses.stalls:
		var distance := from.distance_to(stall.middle)
		if (distance > stall.reach and distance > StallTally.LANTERN_DRAWS_FROM) or (around.only_goods and not stall.sells_goods):
			continue
		if not by_stall.has(stall.id):
			by_stall[stall.id] = _nothing_yet()
		var weighed: PackedFloat64Array = by_stall[stall.id]
		if distance <= StallTally.LANTERN_DRAWS_FROM:
			weighed[IN_REACH] = 1.0
			if distance <= CrowdTuning.SIGHT_DARK:
				weighed[NEAR] = 1.0
			if distance > stall.reach:
				continue
		around.senses.look_at(stall, from, _look)
		if around.knew.has(stall.id):
			_add_later(weighed, _look)
		elif stall.id in around.caught:
			_add_caught(weighed, _look)
		else:
			_add_missed(weighed, _look)


## Someone looked around and missed it.
static func _add_missed(weighed: PackedFloat64Array, look: MarketSenses.Look) -> void:
	# They did miss it, so only what is added to the chance can change that.
	var chance_to_miss := 1.0 - look.chance
	weighed[0] *= minf(1.0, (1.0 - look.if_lit) / chance_to_miss)
	weighed[1] *= minf(1.0, (1.0 - look.turned_1) / chance_to_miss)
	weighed[2] *= minf(1.0, (1.0 - look.turned_2) / chance_to_miss)
	weighed[3] *= minf(1.0, (1.0 - look.turned_3) / chance_to_miss)


## The same for the look that caught it.
static func _add_caught(weighed: PackedFloat64Array, look: MarketSenses.Look) -> void:
	weighed[0] *= 1.0 - minf(1.0, look.if_lit / look.chance)
	weighed[1] *= 1.0 - minf(1.0, look.turned_1 / look.chance)
	weighed[2] *= 1.0 - minf(1.0, look.turned_2 / look.chance)
	weighed[3] *= 1.0 - minf(1.0, look.turned_3 / look.chance)


## And for later ones. Someone who would have missed it at first might have
## noticed it then.
static func _add_later(weighed: PackedFloat64Array, look: MarketSenses.Look) -> void:
	weighed[0] *= 1.0 - look.if_lit
	weighed[1] *= 1.0 - look.turned_1
	weighed[2] *= 1.0 - look.turned_2
	weighed[3] *= 1.0 - look.turned_3


## By visitor, for everyone who looked around where the stall might have mattered.
func of_stall(stall_id: int) -> Dictionary[int, PackedFloat64Array]:
	weigh_all()
	var by_visitor: Dictionary[int, PackedFloat64Array] = {}
	for visitor_id in _weighed:
		if _weighed[visitor_id].has(stall_id):
			by_visitor[visitor_id] = _weighed[visitor_id][stall_id]
	return by_visitor


## One person and one stall. To be changed in place.
func between(visitor_id: int, stall_id: int) -> PackedFloat64Array:
	var by_stall := _by_stall(visitor_id)
	if not by_stall.has(stall_id):
		by_stall[stall_id] = _nothing_yet()
	return by_stall[stall_id]


func _by_stall(visitor_id: int) -> Dictionary:
	if not _weighed.has(visitor_id):
		_weighed[visitor_id] = {}
	return _weighed[visitor_id]


static func _nothing_yet() -> PackedFloat64Array:
	return PackedFloat64Array([1.0, 1.0, 1.0, 1.0, 0.0, 0.0])
