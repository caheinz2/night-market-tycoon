extends RefCounted
## Buying land: what is for sale, what it changes, and what the map shows of it.

const Main := preload("res://scripts/main.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const DOWN := Facing.DOWN_LEFT

var _main: Main
var _root: Window


func test_strips_lead_from_the_smallest_lot_to_the_largest() -> String:
	var reached: Array[Vector2i] = [Land.SMALLEST]
	var choices := 0
	for size in reached:
		var offers := Land.offers(size)
		choices = maxi(choices, offers.size())
		if offers.is_empty() != (size == Land.LARGEST):
			return "%d strips for sale at %s" % [offers.size(), size]
		for offer in offers:
			var before := Rect2i(Vector2i.ZERO, size)
			var then := Rect2i(Vector2i.ZERO, offer.size_then)
			if offer.cells.intersects(before) or before.merge(offer.cells) != then \
					or before.get_area() + offer.cells.get_area() != then.get_area():
				return "%s with %s isn't a lot of %s" % [size, offer.cells, offer.size_then]
			if not offer.size_then in reached:
				reached.append(offer.size_then)
	reached.sort()
	if reached != Land.sizes() or not reached.all(Land.is_a_size):
		return "only these sizes can be reached: %s" % [reached]
	for size: Vector2i in [Vector2i(13, 12), Vector2i(12, 24), Vector2i(8, 12), Vector2i(0, 0)]:
		if Land.is_a_size(size):
			return "a lot can't be %s" % size
	return "" if choices == 2 else "there is never a choice"


func test_land_gets_dearer_and_takes_a_few_good_evenings() -> String:
	# A full crowd on the smallest lot brings the market about 1900.
	for offer in Land.offers(Land.SMALLEST):
		if offer.cost < 2 * 1900 or offer.cost > 4 * 1900 or offer.cost <= Purse.TO_BEGIN_WITH:
			return "the first land costs %d" % offer.cost
	for size in Land.sizes():
		for offer in Land.offers(size):
			for next in Land.offers(offer.size_then):
				if next.cost <= offer.cost and (next.cells.position.x > 0) == (offer.cells.position.x > 0):
					return "land at %s costs %d after %d" % [offer.size_then, next.cost, offer.cost]
	return ""


func test_buying_pays_and_leaves_everything_in_place() -> String:
	var layout := MarketLayout.new()
	var purse := Purse.new()
	var builder := Builder.new(layout, purse)
	layout.place(&"ramen", Vector2i(3, 3), DOWN)
	layout.place(&"path", Vector2i(11, 11))
	var before := layout.to_dict()
	var offer := Land.offers(layout.size)[0]
	if builder.buy_land(offer) or layout.to_dict() != before or purse.money != Purse.TO_BEGIN_WITH:
		return "bought for more than there was"
	if layout.why_not(&"bench", Vector2i(12, 3)) == "":
		return "a bench fits on land that isn't bought"
	purse.add(offer.cost)
	# What listens to the purse must find the land there already.
	var sizes: Array[Vector2i] = []
	builder.changed.connect(func() -> void: sizes.append(layout.size))
	if not builder.buy_land(offer) or purse.money != Purse.TO_BEGIN_WITH or layout.size != Vector2i(16, 12):
		return "after buying, the lot is %s and %d is left" % [layout.size, purse.money]
	if sizes.size() != 1 or sizes[0] != Vector2i(16, 12):
		return "listeners saw %s" % [sizes]
	if layout.to_dict().items != before["items"] or layout.place(&"bench", Vector2i(15, 11)) == 0:
		return "the things on the lot changed, or nothing fits on the new land"
	purse.add(99999)
	if builder.buy_land(offer) or layout.size != Vector2i(16, 12):
		return "the same land was bought twice"
	layout.grow(Vector2i(12, 12))
	return "" if layout.size == Vector2i(16, 12) else "the lot shrank"


func test_the_crowd_can_grow_with_the_land() -> String:
	if Land.most_visitors(Land.SMALLEST) != CrowdTuning.MOST_VISITORS:
		return "a market without land changes"
	for size in Land.sizes():
		for offer in Land.offers(size):
			if Land.most_visitors(offer.size_then) <= Land.most_visitors(size):
				return "%s brings no more people than %s" % [offer.size_then, size]
	# Through the summary, which is where the next crowd is decided.
	var layout := MarketLayout.new()
	for expected: int in [120, 135]:
		var night := MarketNight.new(layout, RandomNumberGenerator.new())
		night.play_out()
		night._moods_of_gone = night.arrived  # Everyone was delighted.
		var summary := NightSummary.new(night, layout, 120)
		if summary.crowd_tomorrow != expected:
			return "on %s, %d come after a perfect evening" % [layout.size, summary.crowd_tomorrow]
		layout.grow(Vector2i(16, 16))
	return ""


func test_people_use_the_new_land_and_get_home() -> String:
	var layout: MarketLayout = SampleNights.large_and_crammed()[1].layout
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var night := MarketNight.new(layout, rng, Land.most_visitors(layout.size) - WordOfMouth.USUAL)
	var beyond := 0
	var all := 0
	while not night.is_over():
		night.step()
		for visitor in night.visitors:
			all += 1
			beyond += int(visitor.cell().x >= 12 or visitor.cell().y >= 12)
		if night.time() > CrowdTuning.OPEN_FOR + 35.0:
			return "%d are still there 35 s after closing" % night.visitors.size()
	return "" if beyond > all / 4 else "only %d%% of the time is spent on new land" % (100.0 * beyond / all)


## At every size: homes and trees have room, and never on the lot, a lane or the street.
func test_there_is_room_for_homes_around_every_lot() -> String:
	for size in Land.sizes():
		var lot := Rect2i(Vector2i.ZERO, size)
		var free := 0
		for x in range(-20, 45):
			for y in range(-20, 45):
				var cell := Vector2i(x, y)
				var ground := Neighbourhood.ground_at(cell, size)
				if (ground == GroundArt.Kind.DIRT) != lot.has_point(cell):
					return "%s is %d beside a lot of %s" % [cell, ground, size]
				if Neighbourhood.is_free(Rect2i(cell, Vector2i.ONE), size):
					free += 1
					if ground != GroundArt.Kind.YARD:
						return "%s is free beside a lot of %s, but is %d" % [cell, size, ground]
		for offer in Land.offers(size):
			if Neighbourhood.is_free(offer.cells, size):
				return "something may stand on %s, which is for sale" % offer.cells
		if free < 800:
			return "only %d cells are free around %s" % [free, size]
	return ""


## A lane that ends in a home or breaks off would look wrong.
func test_the_lanes_hang_together() -> String:
	for size in Land.sizes():
		var todo: Array[Vector2i] = [Vector2i(0, size.y + 1)]
		var seen: Dictionary[Vector2i, bool] = {todo[0]: true}
		while not todo.is_empty():
			var cell: Vector2i = todo.pop_back()
			for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var next := cell + side
				if next.x < 40 and not seen.has(next) and Neighbourhood.ground_at(next, size) == GroundArt.Kind.LANE:
					seen[next] = true
					todo.append(next)
		for x in 40:
			for y in range(-20, 40):
				if Neighbourhood.ground_at(Vector2i(x, y), size) == GroundArt.Kind.LANE and not seen.has(Vector2i(x, y)):
					return "the lane at %s leads nowhere with a lot of %s" % [Vector2i(x, y), size]
	return ""


func test_homes_stay_where_they_are_or_go() -> String:
	var around := Surroundings.new(true, Land.SMALLEST)
	var before: Dictionary[Vector2, Texture2D] = {}
	for piece in around._pieces:
		before[piece.at] = piece.texture
	around.show_lot(Vector2i(16, 12))
	var stayed := 0
	var problem := ""
	for piece in around._pieces:
		stayed += int(before.get(piece.at) == piece.texture)
	# New ones only come out of the dark, far away.
	for piece in around._pieces:
		if not before.has(piece.at) and piece.nearness > 0.35:
			problem = "a home came to %s" % piece.at
	if stayed < before.size() / 2 or stayed == before.size():
		problem = "%d of %d homes stayed" % [stayed, before.size()]
	around.free()
	return problem


## Boards keep their size while the cells shrink.
func test_boards_leave_the_lot_free_to_click() -> String:
	_root = (Engine.get_main_loop() as SceneTree).root
	var before := _root.size
	_root.size = Vector2i(1920, 1080)
	var problem := ""
	for size: Vector2i in [Land.SMALLEST, Vector2i(16, 20)]:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		_main.layout.grow(size)
		_root.add_child(_main)
		await _frames()
		_main.camera.zoom_by(-1, _root.get_visible_rect().size / 2.0)
		await _frames()
		var shown := 0
		for board in _main.land_ui.boards:
			shown += int(board.visible)
			for x in size.x:
				for y in size.y:
					var at := _main.lot.get_global_transform_with_canvas() * IsoGrid.cell_to_screen(Vector2i(x, y))
					if board.visible and board.get_global_rect().has_point(at):
						problem = "a board covers the middle of %s on %s" % [Vector2i(x, y), size]
		if shown == 0:
			problem = "no board shows on %s" % size
		# With a thing in hand they make way, as its panel would cover them.
		_main.builder.pick_up(&"lantern")
		await _frames()
		if not _main.build_ui.panel.visible or _main.land_ui.boards.any(func(board: Button) -> bool: return board.visible):
			problem = "boards show with a thing in hand"
		_main.builder.cancel()
		await _frames()
		if not _main.land_ui.boards.any(func(board: Button) -> bool: return board.visible):
			problem = "the boards don't come back"
		_main.free()
	_root.size = before
	return problem


func test_land_is_bought_on_the_map_between_evenings() -> String:
	_root = (Engine.get_main_loop() as SceneTree).root
	var before := _root.size
	_root.size = Vector2i(1280, 720)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_root.add_child(_main)
	var problem := await _buy()
	_main.free()
	_root.size = before
	return problem


## Whatever the size of the lot, without moving the view.
func test_land_for_sale_is_seen_at_once() -> String:
	_root = (Engine.get_main_loop() as SceneTree).root
	var before := _root.size
	var hidden := []
	# At 720p the view starts farther out, so only the larger lots could be a problem.
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		_root.size = window
		for size in (Land.sizes() if window.y > 720 else [Vector2i(16, 20), Vector2i(20, 16)] as Array[Vector2i]):
			_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			_main.layout.grow(size)
			_root.add_child(_main)
			await _frames()
			for board in _main.land_ui.boards:
				var box := board.get_global_rect()
				var ui := _main.build_ui
				if board.visible and ui.advice.visible and box.intersects(ui.advice.get_global_rect()):
					hidden.append([window, size, "advice"])
				if board.visible and (not _root.get_visible_rect().encloses(box) or box.intersects(_main.build_ui.toolbar.get_global_rect())):
					hidden.append([window, size, box])
			_main.free()
	_root.size = before
	return "" if hidden.is_empty() else "hidden: %s" % [hidden]


func _frames() -> void:
	for i in 3:
		await _root.get_tree().process_frame


func _click(control: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = control.get_global_rect().get_center()
		_root.push_input(event, true)


func _buy() -> String:
	await _frames()
	var boards := _main.land_ui.boards
	var window := _root.get_visible_rect()
	for board in boards:
		if not board.visible or not window.encloses(board.get_global_rect()):
			return "a board at %s can't be seen in %s" % [board.get_global_rect(), window]
	if _main.land_view.offers.size() != 2:
		return "%d strips are staked out" % _main.land_view.offers.size()
	_click(boards[0])
	await _frames()
	if not _main.message_ui.visible or _main.message_ui.yes_button.visible or _main.layout.size != Land.SMALLEST:
		return "it can be bought without the money"
	_main.message_ui.close_button.pressed.emit()
	_main.purse.add(20000)
	var money := _main.purse.money
	_click(boards[0])
	await _frames()
	if not _main.message_ui.yes_button.visible or _main.purse.money != money:
		return "it isn't asked first"
	_click(_main.message_ui.yes_button)
	await _frames()
	if _main.layout.size != Vector2i(16, 12) or _main.purse.money >= money:
		return "the lot is %s after buying" % _main.layout.size
	if _main.camera.lot_size != Vector2i(16, 12) or _main._behind.lot_size != Vector2i(16, 12) or _main._in_front.lot_size != Vector2i(16, 12):
		return "the map still shows the old lot"
	_main.evenings.open()
	await _frames()
	if boards[0].visible or boards[1].visible:
		return "land is for sale while the market is open"
	while _main.evenings.summary == null:
		_main.night_run.advance(0.25)
	_main.evenings.go_on()
	await _frames()
	return "" if boards[0].visible and boards[1].visible else "no land is for sale the next evening"


## The view can be moved to each corner of the largest lot. Zoomed out at 1080p it
## all fits above the toolbar; at 720p the nearest two cells or so are behind it.
func test_the_view_takes_in_the_largest_lot() -> String:
	_root = (Engine.get_main_loop() as SceneTree).root
	var before := _root.size
	var problem := ""
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		_root.size = size
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		_main.layout.grow(Land.LARGEST)
		_root.add_child(_main)
		await _frames()
		var far := Vector2(Land.LARGEST) - Vector2.ONE
		for corner: Vector2 in [Vector2.ZERO, Vector2(far.x, 0), far, Vector2(0, far.y)]:
			_main.camera.look_at_cell(corner)
			if _main.camera._center.distance_to(IsoGrid.point_to_screen(corner)) > 0.01:
				problem = "the view doesn't reach %s" % corner
		_main.camera.zoom_by(-1, Vector2.ZERO)
		_main.camera._show_lot()
		await _frames()
		var toolbar := _main.build_ui.toolbar.get_global_rect()
		var window := _root.get_visible_rect().grow(0.5)
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(19.5, -0.5), Vector2(19.5, 19.5), Vector2(-0.5, 19.5)]:
			var at := _main.lot.get_global_transform_with_canvas() * IsoGrid.point_to_screen(corner)
			if not window.has_point(at) or (toolbar.has_point(at) and size.y > 720):
				problem = "the corner %s is at %s in a window of %s" % [corner, at, size]
		_main.free()
	_root.size = before
	return problem
