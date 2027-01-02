extends RefCounted

const FACINGS := [Facing.DOWN_RIGHT, Facing.DOWN_LEFT, Facing.UP_LEFT, Facing.UP_RIGHT]


func test_catalogue_matches_the_design() -> String:
	var rows := []
	for type in Catalogue.all():
		rows.append([String(type.id), type.kind, type.width, type.cost, type.sells_at])
	return _same(rows, [
		["yakitori", ItemType.Kind.FOOD_STALL, 2, 600, 30],
		["ramen", ItemType.Kind.FOOD_STALL, 2, 1000, 50],
		["goldfish", ItemType.Kind.GAME_STALL, 2, 500, 20],
		["taiyaki", ItemType.Kind.FOOD_STALL, 2, 400, 20],
		["shooting", ItemType.Kind.GAME_STALL, 2, 1200, 50],
		["toys", ItemType.Kind.GOODS_STALL, 2, 700, 25],
		["ice", ItemType.Kind.FOOD_STALL, 2, 450, 25],
		["plants", ItemType.Kind.GOODS_STALL, 2, 900, 70],
		["lantern", ItemType.Kind.LIGHT, 1, 100, 0],
		["bench", ItemType.Kind.SEAT, 1, 80, 0],
		["path", ItemType.Kind.GROUND, 1, 10, 0],
		["banner", ItemType.Kind.DECORATION, 1, 100, 0],
		["chimes", ItemType.Kind.DECORATION, 1, 100, 0],
		["glories", ItemType.Kind.DECORATION, 1, 80, 0],
		["tub", ItemType.Kind.DECORATION, 1, 80, 0],
	])


func test_unknown_items_are_refused() -> String:
	var layout := MarketLayout.new()
	if layout.why_not(&"pachinko", Vector2i(3, 3)) == "":
		return "no reason given"
	return _same(layout.place(&"pachinko", Vector2i(3, 3)), 0)


func test_facings_go_clockwise_on_screen() -> String:
	for facing: int in FACINGS:
		var now := IsoGrid.cell_to_screen(Facing.ahead(facing))
		var next := IsoGrid.cell_to_screen(Facing.ahead(facing + 1))
		# Screen y points down, so a positive cross product is clockwise.
		if now.cross(next) <= 0:
			return "facing %d doesn't turn clockwise" % facing
	return _same(IsoGrid.cell_to_screen(Facing.ahead(Facing.DOWN_RIGHT)), IsoGrid.TILE_SIZE / 2.0)


func test_stall_covers_and_fronts_the_right_cells() -> String:
	var at := Vector2i(4, 4)
	var expected := {
		Facing.DOWN_RIGHT: [[at, Vector2i(4, 5)], [Vector2i(5, 4), Vector2i(5, 5)]],
		Facing.DOWN_LEFT: [[at, Vector2i(5, 4)], [Vector2i(4, 5), Vector2i(5, 5)]],
		Facing.UP_LEFT: [[at, Vector2i(4, 5)], [Vector2i(3, 4), Vector2i(3, 5)]],
		Facing.UP_RIGHT: [[at, Vector2i(5, 4)], [Vector2i(4, 3), Vector2i(5, 3)]],
	}
	for facing: int in FACINGS:
		var layout := MarketLayout.new()
		var id := layout.place(&"ramen", at, facing)
		var got := [layout.find(id).cells(), layout.front_cells(id)]
		if got != expected[facing]:
			return "facing %d: got %s" % [facing, got]
	return ""


func test_bench_has_a_front_and_lanterns_and_paths_do_not() -> String:
	var layout := MarketLayout.new()
	var bench := layout.place(&"bench", Vector2i(4, 4), Facing.UP_LEFT)
	var lantern := layout.place(&"lantern", Vector2i(6, 6), Facing.UP_LEFT)
	var path := layout.place(&"path", Vector2i(8, 8), Facing.UP_LEFT)
	if layout.find(lantern).facing != 0 or layout.find(path).facing != 0:
		return "a facing was kept for something without a front"
	return _same(
		[layout.front_cells(bench), layout.front_cells(lantern), layout.front_cells(path), layout.front_cells(99)],
		[[Vector2i(3, 4)], [], [], []])


## Tries every item, facing and cell in and around the lot against a plain
## statement of the rule.
func test_edges_and_gate_for_every_item_and_facing() -> String:
	for lot: Vector2i in [Vector2i(12, 12), Vector2i(9, 14)]:
		for type in Catalogue.all():
			for facing: int in FACINGS:
				for x in range(-2, lot.x + 2):
					for y in range(-2, lot.y + 2):
						var last := Vector2i(x, y)
						if type.width == 2:
							last += Vector2i(0, 1) if facing in [Facing.DOWN_RIGHT, Facing.UP_LEFT] else Vector2i(1, 0)
						var expected := ""
						if x < 0 or y < 0 or last.x >= lot.x or last.y >= lot.y:
							expected = "Outside the lot"
						elif type.id != &"path" and x == 0 and (y in [5, 6] or last.y in [5, 6]):
							expected = "Keep the gate clear"
						var layout := MarketLayout.new(lot)
						var where := "%s at (%d, %d) facing %d" % [type.id, x, y, facing]
						var reason := layout.why_not(type.id, Vector2i(x, y), facing)
						if reason != expected:
							return "%s: got '%s', not '%s'" % [where, reason, expected]
						if (layout.place(type.id, Vector2i(x, y), facing) != 0) != (expected == ""):
							return "%s: place() disagrees with why_not()" % where
	return ""


func test_front_cells_leave_out_what_is_off_the_lot() -> String:
	var against_the_edge := {
		Facing.DOWN_RIGHT: Vector2i(11, 3),
		Facing.DOWN_LEFT: Vector2i(3, 11),
		Facing.UP_LEFT: Vector2i(0, 3),
		Facing.UP_RIGHT: Vector2i(3, 0),
	}
	for facing: int in FACINGS:
		var layout := MarketLayout.new()
		var id := layout.place(&"yakitori", against_the_edge[facing], facing)
		if id == 0:
			return "facing %d: a stall may face the edge" % facing
		if not layout.front_cells(id).is_empty():
			return "facing %d: got %s" % [facing, layout.front_cells(id)]
	return ""


func test_things_cannot_overlap() -> String:
	var layout := MarketLayout.new()
	layout.place(&"ramen", Vector2i(4, 4), Facing.DOWN_LEFT)
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(5, 4)]:
		if layout.why_not(&"lantern", cell) != "In the way: Ramen cart":
			return "at %s: got '%s'" % [cell, layout.why_not(&"lantern", cell)]
	# Only the second cell of this one overlaps.
	if layout.place(&"goldfish", Vector2i(3, 4), Facing.UP_RIGHT) != 0:
		return "stalls overlap"
	return _same(layout.why_not(&"goldfish", Vector2i(6, 4), Facing.UP_RIGHT), "")


func test_paths_lie_under_things_and_block_nothing() -> String:
	var layout := MarketLayout.new()
	var cell := Vector2i(4, 4)
	var path := layout.place(&"path", cell)
	if not layout.is_walkable(cell):
		return "a path blocks walking"
	var bench := layout.place(&"bench", cell)
	if bench == 0:
		return "nothing can stand on a path"
	if layout.standing_at(cell).id != bench or layout.ground_at(cell).id != path:
		return "the two layers are mixed up"
	if layout.why_not(&"path", cell) != "In the way: Path":
		return "two paths on one cell"
	layout.remove(path)
	if layout.ground_at(cell) != null or layout.standing_at(cell) == null:
		return "removing the path disturbed the bench"
	return _same(layout.why_not(&"path", cell), "")


func test_everything_but_paths_blocks_walking() -> String:
	for type in Catalogue.all():
		var layout := MarketLayout.new()
		var id := layout.place(type.id, Vector2i(4, 4))
		for cell in layout.find(id).cells():
			if layout.is_walkable(cell) != (type.id == &"path"):
				return "%s at %s" % [type.id, cell]
	var empty := MarketLayout.new()
	return _same([empty.is_walkable(Vector2i(0, 5)), empty.is_walkable(Vector2i(-1, 5))], [true, false])


func test_a_stall_may_be_blocked_off() -> String:
	var layout := MarketLayout.new()
	var stall := layout.place(&"yakitori", Vector2i(4, 4), Facing.DOWN_LEFT)
	for cell in layout.front_cells(stall):
		if layout.place(&"lantern", cell) == 0:
			return "can't block %s" % cell
	return _same(layout.front_cells(stall).size(), 2)


func test_moving_keeps_the_id_and_frees_the_old_cells() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"ramen", Vector2i(4, 4), Facing.DOWN_LEFT)
	# One cell along, so the item overlaps where it was.
	var reason := layout.move(id, Vector2i(5, 4), Facing.DOWN_LEFT)
	if reason != "":
		return "in its own way: " + reason
	if layout.standing_at(Vector2i(4, 4)) != null:
		return "the old cell is still taken"
	for cell: Vector2i in [Vector2i(5, 4), Vector2i(6, 4)]:
		if layout.standing_at(cell) == null or layout.standing_at(cell).id != id:
			return "not found at %s" % cell
	return _same(layout.find(id).cell, Vector2i(5, 4))


func test_failed_moves_and_turns_change_nothing() -> String:
	var layout := MarketLayout.new()
	var stall := layout.place(&"ramen", Vector2i(11, 4), Facing.DOWN_RIGHT)
	layout.place(&"lantern", Vector2i(4, 4))
	var before := _picture(layout)
	var tries := {
		"off the lot": layout.move(stall, Vector2i(11, 11), Facing.DOWN_RIGHT),
		"onto the gate": layout.move(stall, Vector2i(0, 4), Facing.DOWN_RIGHT),
		"onto a lantern": layout.move(stall, Vector2i(3, 4), Facing.DOWN_LEFT),
		"turn over the edge": layout.turn(stall),
		"something missing": layout.move(99, Vector2i(6, 6), Facing.DOWN_RIGHT),
		"turn something missing": layout.turn(99),
	}
	for what: String in tries:
		if tries[what] == "":
			return "%s: no reason given" % what
	return _same(_picture(layout), before)


func test_turning_goes_all_the_way_round() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"goldfish", Vector2i(4, 4), Facing.DOWN_LEFT)
	var before := _picture(layout)
	var seen := []
	for i in 4:
		if layout.turn(id) != "":
			return "turn %d failed" % i
		seen.append(layout.find(id).facing)
	if seen != [Facing.UP_LEFT, Facing.UP_RIGHT, Facing.DOWN_RIGHT, Facing.DOWN_LEFT]:
		return "went through %s" % [seen]
	return _same(_picture(layout), before)


func test_removed_ids_are_not_reused() -> String:
	var layout := MarketLayout.new()
	var first := layout.place(&"ramen", Vector2i(4, 4))
	if not layout.remove(first) or layout.remove(first):
		return "remove() should work exactly once"
	if layout.find(first) != null or not layout.is_walkable(Vector2i(4, 5)):
		return "something was left behind"
	var second := layout.place(&"ramen", Vector2i(4, 4))
	return "" if second != 0 and second != first else "got id %d again" % second


func test_dictionary_round_trip_through_json() -> String:
	var layout := MarketLayout.new(Vector2i(14, 10))
	var gone := layout.place(&"lantern", Vector2i(1, 1))
	layout.place(&"path", Vector2i(0, 5))
	layout.place(&"path", Vector2i(4, 4))
	for facing: int in FACINGS:
		layout.place(&"yakitori", Vector2i(4 + facing * 2, 4), facing)
	# Taken from the end, so only next_id remembers that it existed.
	var last := layout.place(&"bench", Vector2i(2, 8), Facing.UP_LEFT)
	layout.remove(gone)
	layout.remove(last)
	var copy := MarketLayout.from_dict(JSON.parse_string(JSON.stringify(layout.to_dict())))
	if copy == null:
		return "didn't load"
	if copy.size != layout.size or _picture(copy) != _picture(layout):
		return "came back different: %s" % copy.to_dict()
	return _same(copy.place(&"bench", Vector2i(2, 8)), last + 1)


func test_a_next_id_that_is_too_low_is_put_right() -> String:
	var lantern := {"id": 4, "type": "lantern", "cell": [3, 3], "facing": 0}
	var layout := MarketLayout.from_dict({"size": [12, 12], "next_id": 1, "items": [lantern]})
	return _same(layout.place(&"lantern", Vector2i(5, 5)), 5)


func test_dictionaries_that_break_the_rules_are_refused() -> String:
	var lantern := {"id": 1, "type": "lantern", "cell": [3, 3], "facing": 0}
	var bad := {
		"overlap": [lantern, lantern.merged({"id": 2}, true)],
		"repeated id": [lantern, lantern.merged({"cell": [5, 5]}, true)],
		"no id": [lantern.merged({"id": 0}, true)],
		"unknown item": [lantern.merged({"type": "pachinko"}, true)],
		"off the lot": [lantern.merged({"cell": [12, 3]}, true)],
		"half a cell": [lantern.merged({"cell": [3.5, 3]}, true)],
		"no cell": [{"id": 1, "type": "lantern", "facing": 0}],
		"a word for a facing": [lantern.merged({"facing": "left"}, true)],
		"not an item": [7],
	}
	for what: String in bad:
		if MarketLayout.from_dict({"size": [12, 12], "next_id": 3, "items": bad[what]}) != null:
			return "%s was accepted" % what
	return ""


## Everything about a layout that others can see, for comparing.
func _picture(layout: MarketLayout) -> Dictionary:
	var cells := {}
	for x in layout.size.x:
		for y in layout.size.y:
			var cell := Vector2i(x, y)
			var standing := layout.standing_at(cell)
			var ground := layout.ground_at(cell)
			cells[cell] = [standing.id if standing else 0, ground.id if ground else 0]
	return {"saved": layout.to_dict(), "cells": cells}


func _same(got: Variant, expected: Variant) -> String:
	return "" if got == expected else "got %s, not %s" % [got, expected]


func test_version_goes_up_only_when_something_changes() -> String:
	var layout := MarketLayout.new()
	var seen := [layout.version]
	var id := layout.place(&"bench", Vector2i(4, 4))
	seen.append(layout.version)
	layout.turn(id)
	seen.append(layout.version)
	layout.remove(id)
	seen.append(layout.version)
	for i in 3:
		if seen[i + 1] <= seen[i]:
			return "versions: %s" % [seen]
	layout.place(&"bench", Vector2i(0, 5))
	layout.move(id, Vector2i(3, 3), 0)
	layout.remove(id)
	return _same(layout.version, seen[-1])
