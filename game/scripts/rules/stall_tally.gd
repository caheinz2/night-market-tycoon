class_name StallTally
extends RefCounted
## How one stall did in a night. Kept even if the stall is removed.
## Everyone who queued ends up in exactly one of bought, gave_up,
## turned_away and went_home.

## A lantern beside a stall brings people from about this far, in cells: they
## choose where to stroll among places nearby. Measured in replayed nights.
const LANTERN_DRAWS_FROM := 8.0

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
## Whether they couldn't at any time while it was open.
var was_cut_off := false
## Whether a stall with food or a game stood at the market at any time while it was open.
var had_others := false

## Where it stood when it got this tally, and what was around it.
var spot: StallSpot

# People by visitor id, unlike the visits above.
var _near: Dictionary[int, bool] = {}
var _in_reach: Dictionary[int, bool] = {}
var _noticed_by: Dictionary[int, bool] = {}
var _queued_by: Dictionary[int, bool] = {}
var _buyers: Dictionary[int, bool] = {}
## Those who would have come, had there been nobody in the queue.
var _put_off_by_queue: Dictionary[int, bool] = {}
## Those of them who found the line full because there was too little room for it.
var _found_no_room: Dictionary[int, bool] = {}
# For everyone who looked around: how likely they would have missed it if it had
# been different in one of the ways in StallSpot.Change.
var _missed_if: Dictionary[int, PackedFloat64Array] = {}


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


func add_queued(visitor_id: int) -> void:
	_queued_by[visitor_id] = true
	queued += 1


func add_put_off_by_queue(visitor_id: int) -> void:
	_put_off_by_queue[visitor_id] = true


func add_found_no_room(visitor_id: int) -> void:
	_found_no_room[visitor_id] = true


func add_near(visitor_id: int) -> void:
	_near[visitor_id] = true


func add_in_reach(visitor_id: int) -> void:
	_in_reach[visitor_id] = true


## Someone looked around and missed it.
func add_missed(visitor_id: int, look: MarketSenses.Look) -> void:
	# They did miss it, so only what is added to the chance can change that.
	var missed := _missed_by(visitor_id)
	var chance_to_miss := 1.0 - look.chance
	missed[0] *= minf(1.0, (1.0 - look.if_lit) / chance_to_miss)
	missed[1] *= minf(1.0, (1.0 - look.turned_1) / chance_to_miss)
	missed[2] *= minf(1.0, (1.0 - look.turned_2) / chance_to_miss)
	missed[3] *= minf(1.0, (1.0 - look.turned_3) / chance_to_miss)


## The same for the look that caught it.
func add_caught(visitor_id: int, look: MarketSenses.Look) -> void:
	var missed := _missed_by(visitor_id)
	missed[0] *= 1.0 - minf(1.0, look.if_lit / look.chance)
	missed[1] *= 1.0 - minf(1.0, look.turned_1 / look.chance)
	missed[2] *= 1.0 - minf(1.0, look.turned_2 / look.chance)
	missed[3] *= 1.0 - minf(1.0, look.turned_3 / look.chance)


## And for later ones. Someone who would have missed it at first might have
## noticed it then.
func add_later_look(visitor_id: int, look: MarketSenses.Look) -> void:
	var missed := _missed_by(visitor_id)
	missed[0] *= 1.0 - look.if_lit
	missed[1] *= 1.0 - look.turned_1
	missed[2] *= 1.0 - look.turned_2
	missed[3] *= 1.0 - look.turned_3


## To be changed in place. In the order of StallSpot.Change.
func _missed_by(visitor_id: int) -> PackedFloat64Array:
	if not _missed_if.has(visitor_id):
		_missed_if[visitor_id] = PackedFloat64Array([1.0, 1.0, 1.0, 1.0])
	return _missed_if[visitor_id]


## How many more people would have noticed it with one of StallSpot.Change, less
## those who then wouldn't have.
func would_have_noticed(change: StallSpot.Change) -> float:
	var more := 0.0
	for id in _missed_if:
		more += (0.0 if _noticed_by.has(id) else 1.0) - _missed_if[id][change]
	return more


## How many different people came near enough to see it even without a lantern,
## or noticed it from farther away.
func people_near() -> int:
	var people := _near.duplicate()
	people.merge(_noticed_by)
	return people.size()


## How many different people a lantern beside it could have drawn, or didn't need to.
func people_in_reach() -> int:
	var people := _in_reach.duplicate()
	people.merge(_noticed_by)
	return people.size()


func people_queued() -> int:
	return _queued_by.size()


func people_bought() -> int:
	return _buyers.size()


## How many of those who noticed it never queued because of the queue.
func people_put_off_by_queue() -> int:
	return _put_off_by_queue.keys().filter(func(id: int) -> bool: return not _queued_by.has(id)).size()


## How many of those found no room to queue.
func people_without_room() -> int:
	return _found_no_room.keys().filter(func(id: int) -> bool: return not _queued_by.has(id)).size()


## Whether nobody could want anything here, whatever its spot, as there was no
## stall where they could eat or play first.
func lacked_others() -> bool:
	return type.kind == ItemType.Kind.GOODS_STALL and not had_others


## How many different people noticed at least one of these stalls.
static func noticed_any(tallies: Array[StallTally]) -> int:
	var people: Dictionary[int, bool] = {}
	for tally in tallies:
		people.merge(tally._noticed_by)
	return people.size()
