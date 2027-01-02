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
var _noticed_by: Dictionary[int, bool] = {}
var _queued_by: Dictionary[int, bool] = {}
var _buyers: Dictionary[int, bool] = {}
## Those who would have come, had there been nobody in the queue.
var _put_off_by_queue: Dictionary[int, bool] = {}
## Those of them who found the line full because there was too little room for it.
var _found_no_room: Dictionary[int, bool] = {}
## Those who would have come, had there been fewer people around the stall.
var _put_off_by_crowd: Dictionary[int, bool] = {}
## Those who knew the stall, but hadn't been at the market for long enough to want it.
var _too_early: Dictionary[int, bool] = {}
# Shared by all stalls of a night, which are told apart by their id.
var _looks: WeighedLooks
var _id: int


func _init(p_type: ItemType, p_spot: StallSpot = null, looks := WeighedLooks.new(), id := 0) -> void:
	type = p_type
	spot = p_spot
	_looks = looks
	_id = id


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


func add_put_off_by_crowd(visitor_id: int) -> void:
	_put_off_by_crowd[visitor_id] = true


func add_too_early(visitor_id: int) -> void:
	_too_early[visitor_id] = true


func add_found_no_room(visitor_id: int) -> void:
	_found_no_room[visitor_id] = true


## How many more people would have noticed it with one of StallSpot.Change, less
## those who then wouldn't have.
func would_have_noticed(change: StallSpot.Change) -> float:
	var more := 0.0
	var looks := _looks.of_stall(_id)
	for id in looks:
		more += (0.0 if _noticed_by.has(id) else 1.0) - looks[id][change]
	return more


## How many different people came near enough to see it even without a lantern,
## or noticed it from farther away.
func people_near() -> int:
	return _people_who(WeighedLooks.NEAR)


## How many different people a lantern beside it could have drawn, or didn't need to.
func people_in_reach() -> int:
	return _people_who(WeighedLooks.IN_REACH)


func _people_who(came: int) -> int:
	var people := _noticed_by.size()
	var looks := _looks.of_stall(_id)
	for id in looks:
		people += int(looks[id][came] > 0.0 and not _noticed_by.has(id))
	return people


func people_queued() -> int:
	return _queued_by.size()


func people_bought() -> int:
	return _buyers.size()


## How many of those who noticed it never queued because of the queue.
func people_put_off_by_queue() -> int:
	return _without_queueing(_put_off_by_queue)


## How many of those found no room to queue.
func people_without_room() -> int:
	return _without_queueing(_found_no_room)


## How many of those who noticed it never queued because of the people around it.
func people_put_off_by_crowd() -> int:
	return _without_queueing(_put_off_by_crowd)


## How many of those never queued, as they didn't want it yet while they were near.
func people_too_early() -> int:
	return _without_queueing(_too_early)


func _without_queueing(people: Dictionary[int, bool]) -> int:
	return people.keys().filter(func(id: int) -> bool: return not _queued_by.has(id)).size()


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
