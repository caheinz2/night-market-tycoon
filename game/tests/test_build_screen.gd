extends RefCounted
## Real mouse and key events through the whole main scene.

const Main := preload("res://scripts/main.gd")
const SampleCatalogue := preload("res://tests/sample_catalogue.gd")

var _main: Main
var _root: Window


func _open() -> void:
	_root = (Engine.get_main_loop() as SceneTree).root
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_root.add_child(_main)
	await _frames()


func _frames() -> void:
	for i in 3:
		await _root.get_tree().process_frame


func _at(cell: Vector2, above := 0.0) -> Vector2:
	return _main.lot.get_global_transform_with_canvas() * (IsoGrid.point_to_screen(cell) - Vector2(0, above))


func _move_mouse(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	_root.push_input(motion, true)


func _button(at: Vector2, pressed: bool, which := MOUSE_BUTTON_LEFT, double := false) -> void:
	_move_mouse(at)
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = pressed
	event.double_click = double
	event.position = at
	_root.push_input(event, true)


func _click(at: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	_button(at, true, which)
	_button(at, false, which)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_root.push_input(event)


## Opens the group it is in, and presses its number.
func _pick(id: StringName) -> void:
	var shelf := _main.build_input.shelf
	for i in shelf.groups.size():
		var place := shelf.groups[i].types.find(Catalogue.find(id))
		if place >= 0:
			shelf.show_group(i)
			_key((KEY_1 + place) as Key)


func test_building_with_mouse_and_keys() -> String:
	await _open()
	var problem := await _build()
	_main.free()
	return problem


func _build() -> String:
	var layout := _main.layout
	var builder := _main.builder
	_click(_main.build_ui.tools[&"yakitori"].get_global_rect().get_center())
	if builder.tool == null or builder.tool.id != &"yakitori":
		return "the toolbar button didn't pick it up"
	# With something in hand, a click that leaked through would place it.
	_main.camera.look_at_cell(Vector2.ZERO)
	await _frames()
	var between_buttons := _main.build_ui.toolbar.get_global_rect().get_center()
	var beneath := _main.lot.get_global_transform_with_canvas().affine_inverse() * between_buttons
	if layout.why_not(&"yakitori", IsoGrid.screen_to_cell(beneath), Facing.DOWN_LEFT) != "":
		return "the test needs free ground under the toolbar"
	_click(between_buttons)
	if not layout.items().is_empty():
		return "a click on the toolbar reached the lot"
	_main.camera.look_at_cell(Vector2(5.5, 5.5))
	await _frames()
	_click(_at(Vector2(4, 4)))
	var stall := layout.standing_at(Vector2i(4, 4))
	if stall == null or _main.lot.view_of(stall.id) == null:
		return "a click didn't place it"
	await _frames()
	_click(_main.build_ui.panel.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	if builder.tool != null:
		return "right click over the panel didn't put it down"

	_pick(&"path")
	_button(_at(Vector2(1, 8)), true)
	_move_mouse(_at(Vector2(4, 8)))
	var toolbar := _main.build_ui.toolbar.get_global_rect().get_center()
	_button(toolbar, false)
	var painted := layout.items().size()
	_move_mouse(_at(Vector2(9, 8)))
	if painted < 5 or layout.items().size() != painted:
		return "a drag that ended on the toolbar went from %d to %d" % [painted, layout.items().size()]
	_key(KEY_ESCAPE)

	# The awning is drawn over the cell behind the stall.
	var awning := _at(Vector2(4, 4), 40)
	if layout.standing_at(IsoGrid.screen_to_cell(_main.lot.get_global_transform_with_canvas().affine_inverse() * awning)) != null:
		return "the test doesn't point past the stall's own cells"
	_click(awning)
	if builder.selected != stall.id:
		return "clicking the awning didn't select the stall"
	if _main.lot.view_of(stall.id).highlight != ItemView.Highlight.SELECTED:
		return "the selected stall isn't marked"
	_button(awning, true, MOUSE_BUTTON_LEFT, true)
	if builder.selected != stall.id:
		return "a double click lost the selection"
	await _frames()
	_click(_main.build_ui.move_button.get_global_rect().get_center())
	if not builder.moving:
		return "the Move button did nothing"
	_click(_at(Vector2(8, 3)))
	if stall.cell != Vector2i(8, 3):
		return "it moved to %s" % stall.cell
	await _frames()
	_click(_main.build_ui.remove_button.get_global_rect().get_center())
	return "" if layout.find(stall.id) == null and _main.lot.view_of(stall.id) == null else "Remove did nothing"


func test_nearer_things_are_picked_first() -> String:
	await _open()
	var behind := _main.layout.place(&"bench", Vector2i(4, 4))
	var front := _main.layout.place(&"ramen", Vector2i(4, 5), Facing.DOWN_LEFT)
	var path := _main.layout.place(&"path", Vector2i(4, 4))
	_main.lot.show_layout(_main.layout)
	var ids := _main.lot.ids_at(IsoGrid.cell_to_screen(Vector2i(4, 4)), _main.layout)
	_main.free()
	return "" if ids == [front, behind, path] else "%s, not %s" % [ids, [front, behind, path]]


func test_nothing_overlaps_at_any_window_size() -> String:
	await _open()
	var before := _root.size
	var problem := ""
	var bench := _main.layout.place(&"bench", Vector2i(11, 11))
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(640, 360), Vector2i(1000, 500), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		_root.size = size
		for state in 3:
			_main.builder.cancel()
			_main.builder.cancel()
			if state < 2:
				_main.builder.pick_up([&"goldfish", &"path"][state])
				_main.build_input.pointer = _root.get_visible_rect().size
				_main.builder.point_at(Vector2i(20, 20))
			else:
				_main.builder.point_at(Vector2i(11, 11), [bench])
				_main.builder.press()
			await _root.get_tree().process_frame
			_main.build_ui._place_note()
			problem = _overlap(state < 2) if problem == "" else problem
	_root.size = before
	_main.free()
	return problem


func _overlap(with_note: bool) -> String:
	var ui := _main.build_ui
	var window := _root.get_visible_rect()
	var parts: Array[Control] = [ui.toolbar, ui.panel]
	if with_note:
		# The frame loop has moved the pointer away, so show it by hand.
		ui.note.visible = true
		ui._note_text.text = "In the way: Goldfish scooping"
		ui._place_note()
		parts.append(ui.note)
	for a in parts:
		if not window.encloses(a.get_global_rect()):
			return "%s sticks out of %s" % [a.get_global_rect(), window]
		for b in parts:
			if a != b and a.get_global_rect().intersects(b.get_global_rect()):
				return "%s overlaps %s in %s" % [a.get_global_rect(), b.get_global_rect(), window]
	return ""


func test_toolbar_text_fits_its_button() -> String:
	return await _with_few_and_many(_check_button_text)


func _with_few_and_many(check: Callable) -> String:
	var problem: String = await check.call()
	SampleCatalogue.use()
	var with_many: String = await check.call()
	SampleCatalogue.put_back()
	return problem if problem != "" else with_many


func _check_button_text() -> String:
	await _open()
	_main.build_ui.input.shelf.show_next()
	await _frames()
	_main.build_ui.input.shelf.show_next()
	await _frames()
	var problem := ""
	for button: Button in _main.build_ui.tools.values():
		var labels := button.find_children("*", "Label", false, false)
		if labels.size() != 3:
			problem = "expected a number, name and cost"
		for label: Label in labels:
			if not button.get_global_rect().encloses(label.get_global_rect()):
				problem = "'%s' at %s sticks out of its button at %s" % [label.text, label.get_global_rect(), button.get_global_rect()]
			if label.get_minimum_size().x > button.size.x:
				problem = "'%s' is too wide for its button" % label.text
	_main.free()
	return problem


func test_toolbar_pictures_fit_at_any_window_size() -> String:
	return await _with_few_and_many(_check_pictures)


func _check_pictures() -> String:
	await _open()
	var before := _root.size
	var problem := ""
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		_root.size = size
		await _frames()
		for picture in _main.build_ui._pictures:
			var button := (picture.get_parent() as Control).get_global_rect().grow(1.0)
			if not button.encloses(picture.get_global_rect()) or picture.size.y > BuildUi.PICTURE_HEIGHT + 0.01:
				problem = "at %s a picture at %s doesn't fit %s" % [size, picture.get_global_rect(), button]
			var times := picture.size.x * _root.get_final_transform().get_scale().x / picture.texture.get_width()
			# Stalls are shrunk a little at 1080p: see BuildUi._fit_pictures.
			var is_shrunk := size.y == 1080 and is_equal_approx(times, 0.75)
			if size.y >= 720 and not (is_shrunk or is_equal_approx(times, 1.0) or is_equal_approx(times, 2.0)):
				problem = "at %s a picture is shown at %.2f×" % [size, times]
	_root.size = before
	_main.free()
	return problem


func test_the_preview_and_its_reason_are_shown() -> String:
	await _open()
	var problem := await _watch_preview()
	_main.free()
	return problem


func _watch_preview() -> String:
	var note := _main.build_ui.note
	_main.layout.place(&"bench", Vector2i(8, 4))
	_key(KEY_1)
	_move_mouse(_at(Vector2(4, 4)))
	await _frames()
	if _previews() != [[Vector2i(4, 4), ItemView.Preview.FITS]] or note.visible:
		return "over free ground it shows %s" % [_previews()]
	_move_mouse(_at(Vector2(8, 4)))
	await _frames()
	if _previews() != [[Vector2i(8, 4), ItemView.Preview.BLOCKED]]:
		return "over a bench it shows %s" % [_previews()]
	var text := (note.get_child(0) as Label).text
	if not note.visible or text != "In the way: Bench":
		return "over a bench the note says '%s'" % text
	# The mouse lies still while the view moves by three cells.
	_main.camera.look_at_cell(Vector2(5.5, 5.5))
	await _frames()
	var before: Vector2i = _previews()[0][0]
	_main.camera.look_at_cell(Vector2(5.5, 8.5))
	await _frames()
	if _previews()[0][0] != before + Vector2i(0, 3):
		return "the preview didn't stay under a still mouse"
	_move_mouse(_main.build_ui.toolbar.get_global_rect().get_center())
	await _frames()
	return "" if _previews().is_empty() and not note.visible else "a preview while over the toolbar"


## The cell and state of every preview on the lot.
func _previews() -> Array:
	var found := []
	for child in _main.lot.things.get_children():
		if child is ItemView and child.preview != ItemView.Preview.NONE:
			found.append([child.cell, child.preview])
	return found


func test_sixteen_things_with_mouse_or_keys_alone() -> String:
	SampleCatalogue.use()
	await _open()
	var problem := await _use_groups()
	_main.free()
	SampleCatalogue.put_back()
	return problem


func _use_groups() -> String:
	var ui := _main.build_ui
	var builder := _main.builder
	_key(KEY_8)
	if builder.tool == null or builder.tool.id != &"plants":
		return "8 didn't pick the last stall"
	_key(KEY_TAB)
	if ui.tools[&"plants"].visible or not ui.tools[&"lantern"].visible or builder.tool.id != &"plants":
		return "Tab should show the other group and leave the thing in hand"
	_key(KEY_1)
	if builder.tool.id != &"lantern":
		return "1 picked %s in the second group" % builder.tool.id
	# The mouse lies still over a button while the group under it changes.
	_move_mouse(ui.tools[&"path"].get_global_rect().get_center())
	await _frames()
	_key(KEY_TAB)
	await _frames()
	if not _previews().is_empty() or ui._pointed == null or not ui.tools[ui._pointed.id].visible:
		return "after Tab the mouse should be over a button of the new group"
	_key(KEY_TAB)
	_key(KEY_ESCAPE)
	await _frames()
	_click((ui.tabs.get_child(0) as Control).get_global_rect().get_center())
	await _frames()
	_click(ui.tools[&"toys"].get_global_rect().get_center())
	if builder.tool == null or builder.tool.id != &"toys":
		return "the mouse couldn't pick a thing from the first group"
	return "" if _main.layout.items().is_empty() else "a click on the toolbar reached the lot"


func test_pointing_at_a_tool_says_what_it_is_for() -> String:
	await _open()
	var problem := await _point_at_tools()
	_main.free()
	return problem


func _point_at_tools() -> String:
	var ui := _main.build_ui
	for type in Catalogue.all():
		_main.build_input.shelf.show_group(0 if type.is_stall() else 1)
		await _frames()
		_move_mouse(ui.tools[type.id].get_global_rect().get_center())
		await _frames()
		if not ui.panel.visible or ui._about.text != type.about:
			return "pointing at %s says '%s'" % [type.id, ui._about.text]
		if type.is_stall() != ui._title.text.contains(Purse.yen(type.sells_at)):
			return "pointing at %s is titled '%s'" % [type.id, ui._title.text]
		if ui._about.get_line_count() > 2 or ui._title.get_line_count() > 1:
			return "the words about %s take too many lines" % type.id
	_pick(&"ramen")
	if ui._about.text != Catalogue.all()[1].about or not ui._hint.visible:
		return "a key should show what it picked, wherever the mouse lies"
	_main.build_input.shelf.show_group(1)
	await _frames()
	_move_mouse(ui.tools[&"bench"].get_global_rect().get_center())
	await _frames()
	if ui._about.text != Catalogue.find(&"bench").about or ui._hint.visible:
		return "pointing at another thing should show that one"
	_click(ui.tools[&"bench"].get_global_rect().get_center())
	if not ui._hint.text.contains("R turns it"):
		return "a click should show how to place what it picked"
	_pick(&"ramen")
	_move_mouse(_at(Vector2(4, 4)))
	await _frames()
	if ui._about.text != Catalogue.all()[1].about:
		return "with a ramen cart in hand it says '%s'" % ui._about.text
	_key(KEY_ESCAPE)
	return "" if not ui.panel.visible else "it still says something"


func test_a_blocked_bench_says_so() -> String:
	await _open()
	var problem := await _block_bench()
	_main.free()
	return problem


func _block_bench() -> String:
	var ui := _main.build_ui
	_main.layout.place(&"lantern", Vector2i(5, 6))
	_pick(&"bench")
	_move_mouse(_at(Vector2(5, 5)))
	await _frames()
	if not ui.note.visible or not ui._note_text.text.ends_with("something is in front. R turns it"):
		return "the note says '%s'" % ui._note_text.text
	if _previews() != [[Vector2i(5, 5), ItemView.Preview.FITS]]:
		return "it should still look as if it fits"
	_click(_at(Vector2(5, 5)))
	_key(KEY_ESCAPE)
	_click(_at(Vector2(5, 5)))
	await _frames()
	if not ui._warning.visible or ui.note.visible:
		return "once selected, the panel should say so and not the note"
	_key(KEY_R)
	return "" if not ui._warning.visible else "it still says so after turning"


## While arranging and while open, with nothing in hand, and with the most to
## say about what is in hand or selected.
func test_the_whole_lot_can_be_seen_at_the_start() -> String:
	return await _with_few_and_many(_check_the_lot_is_clear)


func _check_the_lot_is_clear() -> String:
	var before := (Engine.get_main_loop() as SceneTree).root.size
	(Engine.get_main_loop() as SceneTree).root.size = Vector2i(1920, 1080)
	await _open()
	var problem := ""
	# Resizing a window nobody has moved the view in starts it over.
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1017), Vector2i(2560, 1440)]:
		_root.size = size
		for state: String in ["empty", "with a stall", "goldfish", "path", "selected", "reported", "reported and blocked", "open"]:
			_set_up(state)
			await _frames()
			var hidden := _hidden_part_of_lot()
			if state == "selected" and not (_main.build_ui._warning.visible and _main.builder.behind()):
				hidden = "the test needs a blocked thing with another under it"
			if state.begins_with("reported") and not _main.build_ui.report.visible:
				hidden = "the test needs a stall with numbers"
			if hidden != "" and problem == "":
				problem = "at %s, %s: %s" % [size, state, hidden]
		_main.night_run.night = null
		for item in _main.layout.items():
			_main.layout.remove(item.id)
		_main.builder.point_away()
		_main.build_input.refresh()
	_main.free()
	_root.size = before
	return problem


func _set_up(state: String) -> void:
	var builder := _main.builder
	match state:
		"with a stall":
			_main.layout.place(&"yakitori", Vector2i(2, 2))
		"goldfish", "path":
			builder.pick_up(state)
		"selected":
			# Blocked, with a path under it.
			builder.cancel()
			_main.layout.place(&"goldfish", Vector2i(5, 5), Facing.UP_RIGHT)
			_main.layout.place(&"bench", Vector2i(5, 4))
			_main.layout.place(&"bench", Vector2i(6, 4))
			_main.layout.place(&"path", Vector2i(5, 5))
			_main.build_input.refresh()
			_click(_at(Vector2(5, 5)))
		"open":
			builder.cancel()
			_main.evenings.open()
		"reported":
			# With two lines to say, and a path under it.
			_main.night_run.night = null
			_main.evenings.summary = null
			_main.builder.let_go()
			var layout := _main.layout
			for item in layout.items():
				layout.remove(item.id)
			_main.builder.let_go()
			var id := layout.place(&"goldfish", Vector2i(5, 5), Facing.UP_RIGHT)
			layout.place(&"path", Vector2i(5, 5))
			var night := MarketNight.new(layout, RandomNumberGenerator.new())
			night.arrived = 60
			for i in 60:
				night.tallies[id]._looks.between(i, night.tallies[id]._id)[WeighedLooks.NEAR] = 1.0
				if i < 40:
					night.tallies[id].add_noticed(i)
				else:
					WeighedLooks._add_missed(night.tallies[id]._looks.between(i, id), MarketSenses.Look.new(0.0, 1.0, 0.0, 0.0, 0.0))
			_main.evenings.last_night = night
			_main.build_input.refresh()
			_click(_at(Vector2(5, 5)))
		"reported and blocked":
			_main.layout.place(&"bench", Vector2i(5, 4))
			_main.layout.place(&"bench", Vector2i(6, 4))
			_main.builder.changed.emit()


func _hidden_part_of_lot() -> String:
	var ui := _main.build_ui
	var window := _root.get_visible_rect()
	var far := Vector2(_main.layout.size) - Vector2(0.5, 0.5)
	var near := Vector2(-0.5, -0.5)
	var lot := PackedVector2Array([_at(near), _at(Vector2(far.x, near.y)), _at(far), _at(Vector2(near.x, far.y))])
	for corner in lot:
		if not window.has_point(corner):
			return "a corner at %s is outside %s" % [corner, window]
	for part: Control in [ui.toolbar, ui.tabs, ui.panel, ui.advice, ui.report, _main.night_ui.status, _main.night_ui.controls]:
		if not part.is_visible_in_tree():
			continue
		var box := part.get_global_rect()
		var outline := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		if not Geometry2D.intersect_polygons(lot, outline).is_empty():
			return "%s covers part of it" % box
	return ""


func test_the_players_own_zoom_survives_other_window_sizes() -> String:
	var before := (Engine.get_main_loop() as SceneTree).root.size
	var problem := ""
	# The window to zoom in, by how much, and a window with no room for that.
	for case: Array in [[Vector2i(1920, 1080), -1, Vector2i(1280, 720)], [Vector2i(1280, 720), 1, Vector2i(1920, 1080)],
			[Vector2i(2560, 1440), 6, Vector2i(1280, 720)], [Vector2i(1920, 1080), 4, Vector2i(640, 360)]]:
		(Engine.get_main_loop() as SceneTree).root.size = case[0]
		await _open()
		_main.camera.zoom_by(case[1], _root.get_visible_rect().size / 2.0)
		var chosen := _main.camera.pixel_size
		for size: Vector2i in [case[2], case[0]]:
			_root.size = size
			await _frames()
		if _main.camera.pixel_size != chosen and problem == "":
			problem = "%d× at %s became %d× after a visit to %s" % [chosen, case[0], _main.camera.pixel_size, case[2]]
		_main.free()
	_root.size = before
	return problem


func test_the_view_starts_over_when_the_window_grows_until_it_is_moved() -> String:
	await _open()
	var before := _root.size
	_root.size = Vector2i(1920, 1080)
	await _frames()
	var problem := _hidden_part_of_lot()
	_main.camera.look_at_cell(Vector2(2, 2))
	_root.size = Vector2i(1280, 720)
	await _frames()
	if problem == "" and IsoGrid.screen_to_cell(_main.camera.position) != Vector2i(2, 2):
		problem = "it forgot where the player was looking"
	_root.size = before
	_main.free()
	return problem
