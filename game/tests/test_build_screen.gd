extends RefCounted
## Real mouse and key events through the whole main scene.

const Main := preload("res://scripts/main.gd")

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

	_key(KEY_6)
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
	await _open()
	var problem := ""
	for button: Button in _main.build_ui.tools.values():
		var labels := button.find_children("*", "Label", false, false)
		if labels.size() != 3:
			problem = "expected a number, name and cost"
		for label: Label in labels:
			if not button.get_global_rect().encloses(label.get_global_rect()):
				problem = "'%s' at %s sticks out of its button at %s" % [label.text, label.get_global_rect(), button.get_global_rect()]
	_main.free()
	return problem


func test_toolbar_pictures_fit_at_any_window_size() -> String:
	await _open()
	var before := _root.size
	var problem := ""
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		_root.size = size
		await _frames()
		for picture in _main.build_ui._pictures:
			var button := (picture.get_parent() as Control).get_global_rect().grow(1.0)
			if not button.encloses(picture.get_global_rect()) or picture.size.y > BuildUi.PICTURE_ROOM.y + 0.01:
				problem = "at %s a picture at %s doesn't fit %s" % [size, picture.get_global_rect(), button]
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
