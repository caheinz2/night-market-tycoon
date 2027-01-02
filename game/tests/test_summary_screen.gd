extends RefCounted
## The money, the hints and the summary, through the whole main scene.

const Main := preload("res://scripts/main.gd")
const SampleNights := preload("res://tests/sample_nights.gd")

var _main: Main
var _root: Window


func _open() -> void:
	_root = (Engine.get_main_loop() as SceneTree).root
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_root.add_child(_main)
	await _frames()


func _frames(count := 3) -> void:
	for i in count:
		await _root.get_tree().process_frame


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_root.push_input(event)


## Straight to the end of a night, without drawing it.
func _play() -> void:
	_main.evenings.open()
	while _main.night_run.is_running():
		_main.night_run.set_speed(4)
		_main.night_run.advance(0.25)


func test_the_summary_leads_to_the_next_evening() -> String:
	await _open()
	var problem := await _go_through()
	_main.free()
	return problem


func _go_through() -> String:
	var ui := _main.summary_ui
	if ui.visible or not _main.build_ui.advice.visible:
		return "it doesn't begin with a hint"
	var first_hint := _main.build_ui._advice_text.text
	var stall := _main.layout.place(&"yakitori", Vector2i(2, 4), Facing.DOWN_LEFT)
	_main.build_input.refresh()
	await _frames()
	if _main.build_ui._advice_text.text == first_hint:
		return "the hint doesn't change once there is a stall"
	_main.builder.point_at(Vector2i(2, 4), [stall])
	_main.builder.press()
	_play()
	await _frames()
	if not ui.visible or _main.build_ui.advice.visible:
		return "no summary after the night"
	_key(KEY_DELETE)
	if _main.layout.find(stall) == null:
		return "a key reached the lot behind the summary"
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_root.push_input(click, true)
	if _main.builder.selected != stall:
		return "a right click reached the lot behind the summary"
	ui._age = 0.0
	_key(NightUi.OPEN_KEY)
	if _main.evenings.number != 1:
		return "it can be clicked away before it is seen"
	ui._age = 1.0
	await _frames(1)
	ui.go_on_button.pressed.emit()
	await _frames()
	if ui.visible or _main.evenings.number != 2 or _main.night_ui._evening.text != "Evening 2":
		return "the button doesn't lead to evening 2"
	if _main.night_ui._money.text != Purse.yen(_main.purse.money):
		return "the money shown is %s" % _main.night_ui._money.text
	_key(NightUi.OPEN_KEY)
	return "" if _main.night_run.is_running() else "the second evening doesn't open"


## The longest it can get: the most lines, long names and a wrapped remark.
func test_the_summary_fits_the_smallest_window() -> String:
	await _open()
	var before := _root.size
	_root.size = Vector2i(640, 360)
	for i in NightSummary.MOST_LINES:
		_main.layout.place(&"goldfish", Vector2i((i % 4) * 3, 1 if i < 4 else 9), Facing.DOWN_LEFT)
	_play()
	_main.evenings.summary.observation = "People noticed the 1st goldfish stall from the gate most (59 of 60), and the 8th goldfish stall from the gate least (31)."
	await _frames()
	var window := _root.get_visible_rect()
	var area := _main.summary_ui.panel.get_global_rect()
	var lines := _main.evenings.summary.stalls.size()
	_root.size = before
	_main.free()
	if lines != NightSummary.MOST_LINES:
		return "only %d lines" % lines
	return "" if window.encloses(area) else "%s sticks out of %s" % [area, window]


func test_the_toolbar_shows_what_is_too_expensive() -> String:
	await _open()
	_main.purse.pay(2300)
	var ramen := _main.build_ui.costs[&"ramen"].get_theme_color("font_color")
	var yakitori := _main.build_ui.costs[&"yakitori"].get_theme_color("font_color")
	_main.free()
	return "" if ramen == BuildUi.TOO_MUCH and yakitori == BuildUi.ACCENT else "ramen %s, yakitori %s" % [ramen, yakitori]


func test_a_sale_shows_a_sign_at_its_stall() -> String:
	await _open()
	_main.set_process(false)
	var stall := _main.layout.place(&"yakitori", Vector2i(2, 4), Facing.DOWN_LEFT)
	_main.build_input.refresh()
	_main.evenings.open()
	var money := _main.purse.money
	while _main.night_run.is_running() and _main.purse.money == money:
		_main._process(0.1)
	var sales := _main.crowd._sales
	var problem := ""
	if not sales.has(stall) or sales[stall].share != _main.purse.money - money:
		problem = "no sign for the first sale"
	_main.layout.remove(stall)
	_main.build_input.refresh()
	_main._process(0.0)
	if not sales.is_empty():
		problem = "a sign without a stall"
	_main.free()
	return problem


## At 1080p the roofs along the far edge of the lot reach up behind the panels.
func test_signs_of_far_stalls_are_not_behind_the_panels() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var before := root.size
	root.size = Vector2i(1920, 1080)
	await _open()
	var stall := _main.layout.place(&"yakitori", Vector2i(3, 0), Facing.DOWN_LEFT)
	_main.build_input.refresh()
	await _frames()
	var roof := _main.lot.view_of(stall).picture_rect()
	var to_window := _main.crowd.get_global_transform_with_canvas()
	_main.evenings.open()
	await _frames()
	var panel := _main.night_ui.controls.get_global_rect()
	var problem := ""
	if (to_window * roof.position).y > panel.end.y:
		problem = "the test needs a roof that reaches above the panels"
	for progress: float in [0.0, 0.5, 1.0]:
		var top := (to_window * _main.crowd.sign_spot(roof, progress)).y - _main.crowd.sign_letters()
		# The spot is on a whole art pixel, so allow for half of one.
		if top < panel.end.y - 0.5:
			problem = "%d%% of the way up, a sign starts at %.1f, behind the panel down to %.1f" % [progress * 100, top, panel.end.y]
	_main.free()
	root.size = before
	return problem
