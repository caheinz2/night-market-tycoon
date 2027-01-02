class_name ItemType
extends RefCounted
## One thing the player can buy, as listed in the Catalogue. Read only.

## GOODS_STALL sells things to take home.
enum Kind { FOOD_STALL, GAME_STALL, GOODS_STALL, LIGHT, SEAT, GROUND, DECORATION }

var id: StringName
var name: String
## The name within a sentence, after "the".
var called: String
var kind: Kind
## Cells along the front. Everything is one cell deep.
var width: int
var cost: int
## What it does for the market, to read before choosing it. Must match the rules.
var about: String
## What a customer pays, or 0 if it sells nothing.
var sells_at: int

# How a stall works. The rest is for the kinds in general, in CrowdTuning.
## Seconds to serve one customer.
var serve_time := 0.0
## How much of what a customer came for it gives them, from 0 to 1.
var satisfies := CrowdTuning.NEED_MET
## The part of its customers who want to sit down with what they bought.
var wants_seat := 0.0
## How many times as far off as other stalls it can be seen.
var seen_from := 1.0
## Cells that each person in its queue takes up.
var queue_spacing := CrowdTuning.QUEUE_SPACING
## Whether its queue only goes straight ahead, so that it needs free cells in front.
var queues_straight := false
## Whether its smell draws people.
var smells := false
## If more than 0, people want it the warmer they have become, instead of from hunger, and
## most of all after this many seconds at the market.
var wanted_after := 0.0
## How many times as much people dislike walking to it as to other stalls.
var walk_dislike := 1.0
## How much people want it, compared with other stalls for the same need.
var appeal := 1.0
## If more than 0, people of average patience don't stop at it with more others than this around.
var calm_up_to := 0.0

# What a decoration does. Each has one of these, and the others are 0.
## How many times as far off a stall right beside it can be seen.
var shows_off := 0.0
## How far off it is heard, in cells, by those with the best ears for it.
var heard_from := 0.0
## How much it lifts the mood of whoever strolls past, once an evening, and how near
## they have to come.
var cheers := 0.0
var cheers_within := 0.0
## How many seconds longer people stay once they have cooled off at it, and from how
## near those who have walked a while come over for that.
var refreshes := 0.0
var refreshes_within := 0.0


func _init(p_id: StringName, p_name: String, p_kind: Kind, p_width: int, p_cost: int, p_about: String, p_sells_at := 0, p_called := "") -> void:
	id = p_id
	name = p_name
	kind = p_kind
	width = p_width
	cost = p_cost
	about = p_about
	sells_at = p_sells_at
	called = p_called if p_called != "" else p_name.to_lower()
	if is_stall():
		serve_time = CrowdTuning.SERVE_FOOD if kind == Kind.FOOD_STALL else CrowdTuning.SERVE_GAME
	if kind == Kind.FOOD_STALL:
		wants_seat = CrowdTuning.WANTS_SEAT
		smells = true


# These change one thing about a type while it is being made, and return it.

func served_in(seconds: float) -> ItemType:
	serve_time = seconds
	return self


## For food that people eat as they walk on, and that is less than a meal.
func as_snack(p_satisfies: float) -> ItemType:
	satisfies = p_satisfies
	wants_seat = 0.0
	return self


func seen_from_afar(times: float) -> ItemType:
	seen_from = times
	return self


## For what cools people off. It has no smell.
func for_the_warm(seconds: float) -> ItemType:
	wanted_after = seconds
	smells = false
	return self


## For what people only buy when they are near it anyway.
func bought_in_passing(times: float) -> ItemType:
	walk_dislike = times
	return self


func wanted_by_few(p_appeal: float) -> ItemType:
	appeal = p_appeal
	return self


func needs_calm(people: float) -> ItemType:
	calm_up_to = people
	return self


func queues_in_the_open(spacing: float) -> ItemType:
	queue_spacing = spacing
	queues_straight = true
	return self


func showing_off(times: float) -> ItemType:
	shows_off = times
	return self


func heard_within(cells_away: float) -> ItemType:
	heard_from = cells_away
	return self


func cheering(mood: float, cells_away: float) -> ItemType:
	cheers = mood
	cheers_within = cells_away
	return self


func refreshing(seconds: float, cells_away: float) -> ItemType:
	refreshes = seconds
	refreshes_within = cells_away
	return self


func is_stall() -> bool:
	return kind == Kind.FOOD_STALL or kind == Kind.GAME_STALL or kind == Kind.GOODS_STALL


## Ground lies under other things and blocks nothing.
func is_ground() -> bool:
	return kind == Kind.GROUND


func has_front() -> bool:
	return is_stall() or kind == Kind.SEAT


## Whether it is something that hangs high up, on little more than a pole.
func is_slender() -> bool:
	return kind == Kind.LIGHT or shows_off > 0.0 or heard_from > 0.0


## The cells covered when placed at a cell, which is always the one with the
## smallest x and y. A half turn therefore never changes what is covered.
func cells(cell: Vector2i, facing: int) -> Array[Vector2i]:
	var along := Vector2i(0, 1) if Facing.ahead(facing).x != 0 else Vector2i(1, 0)
	var covered: Array[Vector2i] = []
	for i in width:
		covered.append(cell + along * i)
	return covered
