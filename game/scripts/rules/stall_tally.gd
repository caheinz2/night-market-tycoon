class_name StallTally
extends RefCounted
## How one stall did in a night. Kept even if the stall is removed.
## Everyone who queued ends up in exactly one of bought, gave_up,
## turned_away and went_home.

var type: ItemType
## Different people, however often each of them noticed it.
var noticed := 0
## Counts visits, and so do the rest: someone who comes back counts again, so
## this can be more than noticed.
var queued := 0
var bought := 0
var gave_up := 0
## The stall was moved or cut off while they queued.
var turned_away := 0
## It was after closing and got too late for them while they queued.
var went_home := 0
var takings := 0
## The market's part of the takings.
var share := 0
## False if it was placed, moved or removed after opening.
var stood_all_night := true
## Whether people from the gate could get to its front at any time while it was open.
var could_be_reached := false

## Where it stood when it got this tally, and what was around it.
var spot: StallSpot

# People by visitor id, unlike the visits above.
var _near: Dictionary[int, bool] = {}
var _noticed_by: Dictionary[int, bool] = {}
var _queued_by: Dictionary[int, bool] = {}
var _buyers: Dictionary[int, bool] = {}
## Those who would have come, had there been nobody in the queue.
var _put_off_by_queue: Dictionary[int, bool] = {}
# For everyone who looked around and has not noticed it: how likely they would still
# have missed it if it had been different in one of the ways in StallSpot.Change.
var _still_missed: Dictionary[int, PackedFloat64Array] = {}


func _init(p_type: ItemType, p_spot: StallSpot = null) -> void:
	type = p_type
	spot = p_spot


func add_sale(visitor_id: int) -> void:
	_buyers[visitor_id] = true
	bought += 1
	takings += type.sells_at
	share += Purse.share_of(type.sells_at)


func add_noticed(visitor_id: int) -> void:
	if not _noticed_by.has(visitor_id):
		_noticed_by[visitor_id] = true
		noticed += 1
	_still_missed.erase(visitor_id)


func add_queued(visitor_id: int) -> void:
	_queued_by[visitor_id] = true
	queued += 1


func add_put_off_by_queue(visitor_id: int) -> void:
	_put_off_by_queue[visitor_id] = true


func add_near(visitor_id: int) -> void:
	_near[visitor_id] = true


## Someone looked around and missed it, with this chance to notice it, and these
## if it had been different.
func add_missed(visitor_id: int, chance: float, chances_if: PackedFloat64Array) -> void:
	if _noticed_by.has(visitor_id):
		return
	if not _still_missed.has(visitor_id):
		var certain := PackedFloat64Array()
		certain.resize(chances_if.size())
		certain.fill(1.0)
		_still_missed[visitor_id] = certain
	for i in chances_if.size():
		# They did miss it, so only what is added to the chance can change that.
		_still_missed[visitor_id][i] *= minf(1.0, (1.0 - chances_if[i]) / (1.0 - chance))


## How many more people would have noticed it with one of StallSpot.Change.
func would_have_noticed(change: StallSpot.Change) -> float:
	var more := 0.0
	for missed: PackedFloat64Array in _still_missed.values():
		more += 1.0 - missed[change]
	return more


## How many different people came near enough to see it even without a lantern,
## or noticed it from farther away.
func people_near() -> int:
	var people := _near.duplicate()
	people.merge(_noticed_by)
	return people.size()


func people_queued() -> int:
	return _queued_by.size()


func people_bought() -> int:
	return _buyers.size()


## How many of those who noticed it never queued because of the queue.
func people_put_off_by_queue() -> int:
	return _put_off_by_queue.keys().filter(func(id: int) -> bool: return not _queued_by.has(id)).size()


## How many different people noticed at least one of these stalls.
static func noticed_any(tallies: Array[StallTally]) -> int:
	var people: Dictionary[int, bool] = {}
	for tally in tallies:
		people.merge(tally._noticed_by)
	return people.size()
