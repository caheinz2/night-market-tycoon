class_name ThingEffect
extends RefCounted
## What one thing does where it stands, or would do if it were put there. Found
## by trying it on a copy of the layout and asking what the crowd goes by.

## A stall counts as easier to notice when it gets at least this much more
## light. Less would be true as well, but nobody could see the difference.
const CLEARLY_LIGHTER := 0.05
## The same for how much farther off a banner lets it be seen, in cells.
const CLEARLY_FARTHER := 2.0
## A bench is near enough when at least this part of those who want a seat
## would walk to it.
const MOST_WOULD_WALK := 0.5

## Why nobody can buy or sit down at a thing, or get to a decoration.
enum Blocked { NO, FACES_OUT, IN_FRONT, NO_WAY }

## The middle of the thing, in cells.
var middle: Vector2
## How far from there it gives light and can be smelled, in cells, or 0.
var light_reach: float
var smell_reach: float
## How near people have to come for what a decoration does to those who stroll about, or
## 0. For chimes this is how far those with the best ears hear them.
var draw_reach: float
## The ids of other stalls that it makes easier to notice.
var noticed_more: Array[int] = []
## For a bench, the ids of the stalls with food to sit down for that it is
## near enough to; for such a stall, those of the benches near enough to it.
var seats_for: Array[int] = []
var blocked := Blocked.NO
## How many can queue, if that is too few for a stall whose queue needs room in front, or 0.
var only_queue := 0
## For something blocked, whether another way to face would fit and help.
var turning_helps := false


## The effect of a placed thing. Null if it isn't there.
static func of_placed(layout: MarketLayout, id: int) -> ThingEffect:
	return ThingEffect.new(layout, id) if layout.find(id) != null else null


## The effect something would have here. When moving a placed thing, pass its
## id. Null if it doesn't fit.
static func if_put(layout: MarketLayout, type: ItemType, cell: Vector2i, facing: int, moving_id := 0) -> ThingEffect:
	if layout.why_not(type.id, cell, facing, moving_id) != "":
		return null
	var trial := layout.copy()
	if moving_id == 0:
		return ThingEffect.new(trial, trial.place(type.id, cell, facing))
	trial.move(moving_id, cell, facing)
	return ThingEffect.new(trial, moving_id)


func _init(layout: MarketLayout, id: int) -> void:
	var item := layout.find(id)
	middle = item.middle()
	light_reach = MarketSenses.light_reach(item.type)
	smell_reach = MarketSenses.smell_reach(item.type)
	draw_reach = maxf(item.type.heard_from, maxf(item.type.cheers_within, item.type.refreshes_within))
	if light_reach > 0.0 or item.type.shows_off > 0.0:
		_find_noticed_stalls(layout, id)
	if draw_reach > 0.0 and Decorations.new(layout, WalkMap.new(layout)).find(id) == null:
		blocked = Blocked.NO_WAY
	if not item.type.has_front():
		return
	var map := WalkMap.new(layout)
	blocked = _why_blocked(layout, map, item)
	if blocked != Blocked.NO:
		turning_helps = _would_turning_help(layout, item)
	else:
		var places := StallSpot.places_if_straight(layout, item, map)
		only_queue = places if StallSpot.is_cramped(places) else 0
	if item.type.kind == ItemType.Kind.SEAT or item.type.wants_seat > 0.0:
		_find_seats(layout, map, item)


func _find_noticed_stalls(layout: MarketLayout, id: int) -> void:
	var without := layout.copy()
	without.remove(id)
	var before: Dictionary[int, MarketSenses.StallSign] = {}
	for stall in MarketSenses.new(without).stalls:
		before[stall.id] = stall
	for stall in MarketSenses.new(layout).stalls:
		if stall.id == id:
			continue
		var was := before[stall.id]
		if stall.brightness - was.brightness >= CLEARLY_LIGHTER or stall.sight - was.sight >= CLEARLY_FARTHER:
			noticed_more.append(stall.id)


static func _why_blocked(layout: MarketLayout, map: WalkMap, item: PlacedItem) -> Blocked:
	if layout.front_cells(item.id).is_empty():
		return Blocked.FACES_OUT
	var front := _front(layout, map, item)
	if front == Visitor.NOWHERE:
		return Blocked.IN_FRONT
	return Blocked.NO if map.leads_out(front) else Blocked.NO_WAY


static func _would_turning_help(layout: MarketLayout, item: PlacedItem) -> bool:
	for quarters: int in [1, 2, 3]:
		var trial := layout.copy()
		if trial.move(item.id, item.cell, item.facing + quarters) != "":
			continue
		if _why_blocked(trial, WalkMap.new(trial), trial.find(item.id)) == Blocked.NO:
			return true
	return false


func _find_seats(layout: MarketLayout, map: WalkMap, item: PlacedItem) -> void:
	var here := _front(layout, map, item)
	for other in layout.items():
		var suits := other.type.wants_seat > 0.0 if item.type.kind == ItemType.Kind.SEAT else other.type.kind == ItemType.Kind.SEAT
		if not suits:
			continue
		var there := _front(layout, map, other)
		if here == Visitor.NOWHERE or there == Visitor.NOWHERE or not map.can_walk(here, there):
			continue
		if MarketNight.chance_to_walk_to_seat(map.distance(there, here)) >= MOST_WOULD_WALK:
			seats_for.append(other.id)


## Where people stand to buy or sit down, or NOWHERE if it is blocked off.
static func _front(layout: MarketLayout, map: WalkMap, item: PlacedItem) -> Vector2i:
	var attended := AttendedItem.new(item)
	attended.lay_line(layout, map)
	return Visitor.NOWHERE if attended.line.is_empty() else attended.line[0]
