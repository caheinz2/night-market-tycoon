class_name ItemType
extends RefCounted
## One thing the player can buy, as listed in the Catalogue. Read only.

enum Kind { FOOD_STALL, GAME_STALL, LIGHT, SEAT, GROUND }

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


func _init(p_id: StringName, p_name: String, p_kind: Kind, p_width: int, p_cost: int, p_about: String, p_sells_at := 0, p_called := "") -> void:
	id = p_id
	name = p_name
	kind = p_kind
	width = p_width
	cost = p_cost
	about = p_about
	sells_at = p_sells_at
	called = p_called if p_called != "" else p_name.to_lower()


func is_stall() -> bool:
	return kind == Kind.FOOD_STALL or kind == Kind.GAME_STALL


## Ground lies under other things and blocks nothing.
func is_ground() -> bool:
	return kind == Kind.GROUND


func has_front() -> bool:
	return is_stall() or kind == Kind.SEAT


## The cells covered when placed at a cell, which is always the one with the
## smallest x and y. A half turn therefore never changes what is covered.
func cells(cell: Vector2i, facing: int) -> Array[Vector2i]:
	var along := Vector2i(0, 1) if Facing.ahead(facing).x != 0 else Vector2i(1, 0)
	var covered: Array[Vector2i] = []
	for i in width:
		covered.append(cell + along * i)
	return covered
