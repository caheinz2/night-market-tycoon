class_name StallTally
extends RefCounted
## How one stall did in a night. Kept even if the stall is removed.
## Everyone who queued ends up in exactly one of bought, gave_up and turned_away.

var type: ItemType
## Different people, however often each of them noticed it.
var noticed := 0
## Counts visits, and so do the rest: someone who comes back counts again, so
## this can be more than noticed.
var queued := 0
var bought := 0
var gave_up := 0
## The market closed, or the stall was moved or cut off, while they queued.
var turned_away := 0
var takings := 0

var _noticed_by: Dictionary[int, bool] = {}


func _init(p_type: ItemType) -> void:
	type = p_type


func add_noticed(visitor_id: int) -> void:
	if not _noticed_by.has(visitor_id):
		_noticed_by[visitor_id] = true
		noticed += 1
