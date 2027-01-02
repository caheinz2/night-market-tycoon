class_name StallSpot
extends RefCounted
## Where a stall stands and what matters around it, to tell later whether that has
## changed, and what could be done about it.

## What might get a stall noticed more: a lantern beside it, or turning it by one,
## two or three quarters.
enum Change { LANTERN, TURN_1, TURN_2, TURN_3 }

## A lantern this near is one for the stall.
const AROUND := 3.0

var cell: Vector2i
var facing: int
var brightness: float
## How many lanterns are around it.
var lanterns := 0
## How many stalls of its kind there are, with itself.
var alike := 0
## How many can queue at a stall whose queue needs room in front, or -1 for any other.
var places := -1
## Whether a path leads up to its front, or at least lies there.
var paved := false


func _init(layout: MarketLayout, item: PlacedItem, p_brightness: float) -> void:
	cell = item.cell
	facing = item.facing
	brightness = p_brightness
	places = places_if_straight(layout, item)
	for front in layout.front_cells(item.id):
		paved = paved or layout.ground_at(front) != null
	for other in layout.items():
		if other.type == item.type:
			alike += 1
		elif other.type.kind == ItemType.Kind.LIGHT:
			lanterns += int(other.middle().distance_to(item.middle()) <= AROUND)


## As `places`.
static func places_if_straight(layout: MarketLayout, item: PlacedItem, map: WalkMap = null) -> int:
	if not item.type.queues_straight:
		return -1
	var attended := AttendedItem.new(item)
	attended.lay_line(layout, map if map != null else WalkMap.new(layout))
	return 0 if attended.line.is_empty() else attended.places()


static func is_cramped(p_places: int) -> bool:
	return p_places >= 0 and p_places < CrowdTuning.ROOM_TO_QUEUE


static func of(layout: MarketLayout, id: int) -> StallSpot:
	var item := layout.find(id)
	return null if item == null else StallSpot.new(layout, item, MarketSenses.new(layout).stall(id).brightness)


func is_same_place(other: StallSpot) -> bool:
	return other != null and other.cell == cell and other.facing == facing
