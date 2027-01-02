class_name CrowdEvent
extends RefCounted
## Something that just happened to a visitor, for the screen to show.

enum Kind { NOTICED, BOUGHT, HAPPY, GAVE_UP, NO_SEAT, LEFT, LOOKED_UP, HEARD, CHEERED, REFRESHED }

var kind: Kind
var time: float
var visitor_id: int
## Where the visitor was, in cells.
var pos: Vector2
## The stall it is about, or the lantern or decoration for the last four, or 0.
var item_id: int


func _init(p_kind: Kind, p_time: float, visitor: Visitor, p_item_id := 0) -> void:
	kind = p_kind
	time = p_time
	visitor_id = visitor.id
	pos = visitor.pos
	item_id = p_item_id
