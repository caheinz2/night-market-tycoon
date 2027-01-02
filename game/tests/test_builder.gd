extends RefCounted

var _layout: MarketLayout
var _builder: Builder


func _start() -> void:
	_layout = MarketLayout.new()
	_builder = Builder.new(_layout)


func _click(cell: Vector2i, under: Array[int] = []) -> void:
	_builder.point_at(cell, under)
	_builder.press()
	_builder.release()


func test_the_tool_stays_for_several() -> String:
	_start()
	_builder.pick_up(&"yakitori")
	_click(Vector2i(2, 2))
	_click(Vector2i(5, 2))
	if _layout.items().size() != 2:
		return "two clicks placed %d" % _layout.items().size()
	_click(Vector2i(5, 2))
	if _layout.items().size() != 2 or _builder.tool == null:
		return "a click that doesn't fit changed something"
	_builder.cancel()
	_click(Vector2i(8, 2))
	return "" if _layout.items().size() == 2 else "still placing after putting it down"


func test_picking_up_the_same_tool_puts_it_down() -> String:
	_start()
	_builder.pick_up(&"bench")
	_builder.pick_up(&"lantern")
	if _builder.tool.id != &"lantern":
		return "didn't switch tools"
	_builder.pick_up(&"lantern")
	return "" if _builder.tool == null else "still in hand"


func test_the_preview_says_why_not() -> String:
	_start()
	_builder.pick_up(&"yakitori")
	if _builder.preview_type() != null:
		return "a preview before the mouse was on the lot"
	_builder.point_at(Vector2i(3, 3))
	if _builder.preview_type().id != &"yakitori" or _builder.reason() != "":
		return "no fitting preview on an empty cell"
	_builder.point_at(Vector2i(11, 3))
	if _builder.reason() != "Outside the lot":
		return "over the edge it says '%s'" % _builder.reason()
	_builder.point_away()
	return "" if _builder.preview_type() == null else "a preview under the toolbar"


func test_a_placed_item_is_not_reported_as_in_the_way() -> String:
	_start()
	_builder.pick_up(&"yakitori")
	_click(Vector2i(3, 3))
	if _builder.reason() != "":
		return "complains right after placing"
	_builder.point_at(Vector2i(4, 3))
	if _builder.reason() == "":
		return "no objection after moving on"
	_click(Vector2i(6, 6))
	_builder.turn()
	return "" if _builder.preview_type() != null else "turning didn't bring the preview back"


func test_turning_the_tool_turns_what_is_placed() -> String:
	_start()
	_builder.pick_up(&"ramen")
	_builder.point_at(Vector2i(4, 4))
	var before := _builder.preview_facing()
	_builder.turn()
	_builder.press()
	var item := _layout.standing_at(Vector2i(4, 4))
	return "" if item.facing == Facing.normalized(before + 1) else "placed facing %d" % item.facing


func test_dragging_paints_paths_without_gaps() -> String:
	_start()
	_builder.pick_up(&"path")
	_builder.point_at(Vector2i(1, 1))
	_builder.press()
	_builder.point_at(Vector2i(6, 1))
	_builder.point_at(Vector2i(8, 4))
	_builder.release()
	for x in range(1, 7):
		if _layout.ground_at(Vector2i(x, 1)) == null:
			return "a gap at x %d" % x
	# 6 cells along the row, then 2 + 3 single steps.
	if _layout.items().size() != 11 or _layout.ground_at(Vector2i(8, 4)) == null:
		return "painted %d cells" % _layout.items().size()
	_builder.point_at(Vector2i(8, 9))
	return "" if _layout.items().size() == 11 else "still painting after letting go"


func test_dragging_places_only_one_stall() -> String:
	_start()
	_builder.pick_up(&"goldfish")
	_builder.point_at(Vector2i(1, 1))
	_builder.press()
	_builder.point_at(Vector2i(1, 8))
	_builder.release()
	return "" if _layout.items().size() == 1 else "placed %d" % _layout.items().size()


func test_clicking_selects_and_clicks_through() -> String:
	_start()
	var path := _layout.place(&"path", Vector2i(4, 4))
	var bench := _layout.place(&"bench", Vector2i(4, 4))
	var under: Array[int] = [bench, path]
	_builder.point_at(Vector2i(4, 4), under)
	if _builder.hovered() != bench:
		return "the nearest thing isn't the one lit up"
	for expected: int in [bench, path, bench]:
		_click(Vector2i(4, 4), under)
		if _builder.selected != expected:
			return "selected %d, not %d" % [_builder.selected, expected]
	if _builder.behind() != path:
		return "doesn't tell that the path is under the bench"
	_click(Vector2i(9, 9))
	return "" if _builder.selected == 0 and _builder.behind() == 0 else "clicking bare ground kept the selection"


func test_moving_and_cancelling_a_move() -> String:
	_start()
	var id := _layout.place(&"ramen", Vector2i(2, 2), Facing.DOWN_LEFT)
	_layout.place(&"bench", Vector2i(8, 8))
	_click(Vector2i(2, 2), [id])
	_builder.start_move()
	_builder.turn()
	_builder.point_at(Vector2i(6, 6))
	_builder.cancel()
	var item := _layout.find(id)
	if item.cell != Vector2i(2, 2) or item.facing != Facing.DOWN_LEFT or _builder.moving:
		return "cancelling left it at %s facing %d" % [item.cell, item.facing]
	if _builder.selected != id:
		return "cancelling lost the selection"
	_builder.start_move()
	_click(Vector2i(8, 8))
	if not _builder.moving or item.cell != Vector2i(2, 2):
		return "it was put down where it doesn't fit"
	# Overlapping its own old place is fine.
	_click(Vector2i(3, 2))
	return "" if item.cell == Vector2i(3, 2) and not _builder.moving else "it didn't move"


func test_picking_up_a_tool_gives_up_a_move() -> String:
	_start()
	var id := _layout.place(&"bench", Vector2i(2, 2))
	_click(Vector2i(2, 2), [id])
	_builder.start_move()
	_builder.pick_up(&"lantern")
	_click(Vector2i(5, 5))
	var ok := _layout.find(id).cell == Vector2i(2, 2) and _layout.standing_at(Vector2i(5, 5)).type.id == &"lantern"
	return "" if ok and not _builder.moving and _builder.selected == 0 else "the two got mixed up"


func test_turning_a_placed_stall_skips_what_does_not_fit() -> String:
	_start()
	var id := _layout.place(&"ramen", Vector2i(2, 2), Facing.DOWN_LEFT)
	_click(Vector2i(2, 2), [id])
	_builder.turn()
	if _layout.find(id).facing != Facing.UP_LEFT:
		return "with room, it turned to %d" % _layout.find(id).facing
	_builder.turn()
	_layout.place(&"bench", Vector2i(2, 3))
	_builder.turn()
	return "" if _layout.find(id).facing == Facing.DOWN_LEFT else "without room, it turned to %d" % _layout.find(id).facing


func test_removing() -> String:
	_start()
	for type: StringName in [&"path", &"lantern"]:
		var id := _layout.place(type, Vector2i(2, 2))
		_click(Vector2i(2, 2), [id])
		_builder.start_move()
		_builder.remove_selected()
		if _layout.find(id) != null or _builder.selected != 0 or _builder.moving or _builder.hovered() != 0:
			return "a %s wasn't fully removed" % type
	_builder.remove_selected()
	return ""


func test_a_move_shows_its_preview_where_the_item_was_just_placed() -> String:
	_start()
	_builder.pick_up(&"yakitori")
	_click(Vector2i(4, 4))
	_builder.cancel()
	_click(Vector2i(4, 4), [_layout.standing_at(Vector2i(4, 4)).id])
	_builder.start_move()
	if _builder.preview_type() == null:
		return "no preview until the mouse reaches another cell"
	var before := _builder.preview_facing()
	_builder.turn()
	_builder.start_move()
	return "" if _builder.preview_facing() == Facing.normalized(before + 1) else "starting the move again undid the turn"


func test_a_gallery_without_room_to_queue_is_warned_about() -> String:
	var builder := Builder.new(MarketLayout.new())
	builder.layout.place(&"path", Vector2i(5, 6))  # Doesn't take up room.
	builder.layout.place(&"lantern", Vector2i(5, 7))
	builder.layout.place(&"lantern", Vector2i(6, 7))
	for case: Array in [[&"shooting", 5, "Only 1 can queue here. Keep 2 cells clear in front"], [&"shooting", 4, ""], [&"goldfish", 5, ""]]:
		builder.pick_up(case[0])
		builder.point_at(Vector2i(5, case[1]))
		if builder.warning() != case[2] or builder.reason() != "":
			return "%s at %d: '%s'" % [case[0], case[1], builder.warning()]
	return ""


func test_a_thing_nobody_could_use_is_warned_about_but_allowed() -> String:
	var builder := Builder.new(MarketLayout.new())
	builder.layout.place(&"lantern", Vector2i(5, 6))
	builder.pick_up(&"bench")  # Faces down and to the left.
	builder.point_at(Vector2i(5, 5))
	if builder.warning() != "Nobody can sit here: something is in front. R turns it" or builder.reason() != "":
		return "'%s' and '%s'" % [builder.warning(), builder.reason()]
	builder.press()
	var bench := builder.layout.standing_at(Vector2i(5, 5))
	if bench == null:
		return "it couldn't be placed"
	builder.cancel()
	builder.point_at(Vector2i(5, 5), [bench.id])
	builder.press()
	if not builder.warning().begins_with("Nobody can sit here"):
		return "once selected it says '%s'" % builder.warning()
	builder.turn()
	if builder.warning() != "":
		return "after turning it still says '%s'" % builder.warning()
	builder.cancel()
	builder.pick_up(&"yakitori")
	builder.point_at(Vector2i(8, 11))
	return "" if builder.warning() == "Nobody can buy here: it faces out of the lot. R turns it" else builder.warning()
