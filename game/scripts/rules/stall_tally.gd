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

var _noticed_by: Dictionary[int, bool] = {}


func _init(p_type: ItemType) -> void:
	type = p_type


func add_sale() -> void:
	bought += 1
	takings += type.sells_at
	share += Purse.share_of(type.sells_at)


func add_noticed(visitor_id: int) -> void:
	if not _noticed_by.has(visitor_id):
		_noticed_by[visitor_id] = true
		noticed += 1


## How many different people noticed at least one of these stalls.
static func noticed_any(tallies: Array[StallTally]) -> int:
	var people: Dictionary[int, bool] = {}
	for tally in tallies:
		people.merge(tally._noticed_by)
	return people.size()
