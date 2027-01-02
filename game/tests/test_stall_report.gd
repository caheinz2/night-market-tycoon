extends RefCounted
## What is said about a stall's last evening, and that following it helps.

const SampleNights := preload("res://tests/sample_nights.gd")
const Advice := StallReport.Advice
const Cause := StallReport.Cause
const UP := Facing.UP_RIGHT
const DOWN := Facing.DOWN_LEFT
const NIGHTS := 3


func _night(layout: MarketLayout, random_seed := 1, extra := 0) -> MarketNight:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var night := MarketNight.new(layout, rng, extra)
	night.play_out()
	return night


func _find(layout: MarketLayout, type: StringName) -> int:
	for item in layout.items():
		if item.type.id == type:
			return item.id
	return 0


## Replays a few nights before and after the player does what the report says. It
## has to say so each night, and enough people more have to buy at stalls of that type.
func _follow(layout: MarketLayout, type: StringName, causes: Array, advice: Advice, change: Callable, times: float, extra := 0) -> String:
	var id := _find(layout, type)
	var after := layout.copy()
	change.call(after, id)
	if after.version == layout.copy().version:
		return "nothing was changed"
	var bought: Array[int] = [0, 0]
	for random_seed in range(1, NIGHTS + 1):
		var night := _night(layout, random_seed, extra)
		var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
		if not report.cause in causes or report.advice != advice or report.followed:
			return "night %d: %s, '%s'" % [random_seed, report.people, report.line()]
		if advice != Advice.TURN and not StallReport.about(night.tallies[id], night.arrived, after, id).line().ends_with("You have changed that since."):
			return "it gives the same advice once it was followed"
		bought[0] += report.people[StallReport.Step.BOUGHT]
		for tally: StallTally in _night(after, random_seed, extra).tallies.values():
			if tally.type.id == type:
				bought[1] += tally.people_bought()
	return "" if bought[1] >= bought[0] * times else "bought before and after: %s" % [bought]


# --- Advice that helps. The effects are about twice as large as asked for here. ---

func test_a_lantern_helps_a_stall_few_people_come_to() -> String:
	return _follow(SampleNights.far_corner()[1].layout, &"goldfish", [Cause.OUT_OF_THE_WAY, Cause.TOO_DARK], Advice.LANTERN,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"lantern", Vector2i(8, 10)), 2.0)


func test_a_lantern_helps_a_dark_stall() -> String:
	return _follow(SampleNights.piled_lanterns()[0].layout, &"ramen", [Cause.TOO_DARK], Advice.LANTERN,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"lantern", Vector2i(9, 3)), 1.35)


func test_a_lantern_helps_a_dark_stall_that_people_pass_behind() -> String:
	return _follow(SampleNights.dark_corner().layout, &"yakitori", [Cause.PASSED_BY, Cause.TOO_DARK], Advice.LANTERN,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"lantern", Vector2i(8, 1)), 1.25)


func test_turning_helps_a_stall_that_faces_away() -> String:
	return _follow(SampleNights.facing()[1].layout, &"ramen", [Cause.FACES_AWAY, Cause.NO_APPETITE], Advice.TURN,
			func(layout: MarketLayout, id: int) -> void: layout.move(id, Vector2i(6, 3), DOWN), 1.12)


func test_another_stall_helps_where_the_queue_is_too_long() -> String:
	return _follow(SampleNights.whole_markets()[0].layout, &"goldfish", [Cause.QUEUE], Advice.ANOTHER,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"goldfish", Vector2i(8, 4), DOWN), 1.25)


# --- The steps ---

func test_steps_count_people_and_each_is_part_of_the_one_before() -> String:
	var layout := SampleNights.whole_markets()[0].layout
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# A larger crowd, so that some come back to a stall.
	var night := MarketNight.new(layout, rng, 60)
	var noticed: Dictionary[int, Dictionary] = {}
	var bought: Dictionary[int, Dictionary] = {}
	while not night.is_over():
		night.step()
		for event in night.take_events():
			for counted: Array in [[CrowdEvent.Kind.NOTICED, noticed], [CrowdEvent.Kind.BOUGHT, bought]]:
				if event.kind == counted[0]:
					counted[1].get_or_add(event.item_id, {})[event.visitor_id] = true
	var came_back := false
	for id in night.tallies:
		var tally := night.tallies[id]
		var people := StallReport.about(tally, night.arrived, layout, id).people
		if people[0] != night.arrived or people[2] != noticed[id].size() or people[4] != bought[id].size():
			return "%s, but %d noticed and %d bought" % [people, noticed[id].size(), bought[id].size()]
		for i in range(1, people.size()):
			if people[i] > people[i - 1]:
				return "more people at a later step: %s" % [people]
		came_back = came_back or tally.bought > people[4]
	return "" if came_back else "nobody came back, so this didn't tell people from visits"


func test_a_stall_everyone_finds_did_well() -> String:
	var layout := SampleNights.facing()[0].layout
	var id := _find(layout, &"ramen")
	var night := _night(layout)
	var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
	return "" if report.did_well() and report.line().begins_with("It did well.") else "%s: %s" % [report.people, report.line()]


func test_what_happened_in_the_queue() -> String:
	# Gave up, went home, and what is said then.
	for case: Array in [[20, 0, Cause.QUEUE], [0, 20, Cause.CLOSING]]:
		var layout := MarketLayout.new()
		var id := layout.place(&"ramen", Vector2i(3, 3), DOWN)
		var tally := StallTally.new(layout.find(id).type, StallSpot.of(layout, id))
		tally.could_be_reached = true
		for i in 30:
			tally.add_noticed(i)
			tally.add_queued(i)
		tally.gave_up = case[0]
		tally.went_home = case[1]
		var report := StallReport.about(tally, 30, layout, id)
		if report.worst != StallReport.Step.BOUGHT or report.cause != case[2]:
			return "%s: '%s'" % [case, report.line()]
	return ""


func test_no_lantern_is_suggested_where_none_fits() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"goldfish", Vector2i(5, 11), UP)
	var around: Array[int] = []
	for cell: Vector2i in [Vector2i(4, 10), Vector2i(4, 11), Vector2i(7, 10), Vector2i(7, 11)]:
		around.append(layout.place(&"bench", cell, UP))
	var tally := StallTally.new(layout.find(id).type, StallSpot.of(layout, id))
	tally.could_be_reached = true
	var full := StallReport.about(tally, 60, layout, id)
	layout.remove(around[0])
	var free := StallReport.about(tally, 60, layout, id)
	return "" if full.advice == Advice.NONE and free.advice == Advice.LANTERN else "'%s' and '%s'" % [full.line(), free.line()]


# --- Which evening it is about ---

func test_only_a_stall_that_stood_there_all_evening_is_judged() -> String:
	var layout := MarketLayout.new()
	var evenings := Evenings.new(Purse.new(), NightRun.new(layout), 1)
	var stays := layout.place(&"yakitori", Vector2i(2, 3), DOWN)
	var moves := layout.place(&"ramen", Vector2i(6, 3), DOWN)
	var blocked := layout.place(&"goldfish", Vector2i(5, 0), UP)
	if evenings.has_reports() or evenings.report_on(stays) != null:
		return "there is a report before the first evening"
	evenings.open()
	var late := 0
	while evenings.night_run.is_running():
		evenings.night_run.advance(NightRun.LONGEST_FRAME)
		if late == 0 and evenings.night_run.is_running() and evenings.night_run.night.time() > 60.0:
			late = layout.place(&"goldfish", Vector2i(5, 9), UP)
			layout.move(moves, Vector2i(8, 3), DOWN)
	if evenings.has_reports():
		return "there are reports behind the summary"
	evenings.go_on()
	if evenings.report_on(stays) == null or evenings.report_on(moves) != null or evenings.report_on(late) != null:
		return "the wrong stalls are judged"
	if evenings.report_on(blocked).line() != "Nobody could reach its front.":
		return "a blocked one: '%s'" % evenings.report_on(blocked).line()
	layout.move(stays, Vector2i(2, 2), DOWN)
	if evenings.report_on(stays) != null or evenings.report_on(layout.place(&"ramen", Vector2i(9, 9), UP)) != null:
		return "one moved or placed since is judged"
	layout.move(stays, Vector2i(2, 3), DOWN)
	if evenings.report_on(stays) == null:
		return "put back where it was, its numbers hold again"
	evenings.open()
	if evenings.has_reports():
		return "there are reports while the market is open"
	evenings.night_run.night = null
	evenings.carry_on(3, 60, 5)
	return "" if not evenings.has_reports() else "a loaded market has the numbers of another"


func test_the_panel_follows_the_evenings() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var problem: String = await _watch_panel(main, root)
	main.free()
	return problem


func _watch_panel(main: Node, root: Window) -> String:
	var ui: BuildUi = main.build_ui
	var id: int = main.layout.place(&"yakitori", Vector2i(2, 3), DOWN)
	main.builder.point_at(Vector2i(2, 3), [id] as Array[int])
	main.builder.press()
	main.builder.release()
	if ui.report.visible or not ui.panel.visible:
		return "before the first evening, and after loading, there should be just the panel"
	main.evenings.open()
	while main.night_run.is_running():
		main.night_run.advance(NightRun.LONGEST_FRAME)
	await root.get_tree().process_frame
	if ui.report.visible:
		return "it shows behind the summary"
	main.evenings.go_on()
	await root.get_tree().process_frame
	await root.get_tree().process_frame
	if not ui.report.visible or ui._finding.text != main.evenings.report_on(id).line():
		return "the stall is still selected, but says '%s'" % ui._finding.text
	main.builder.turn()
	if ui.report.visible or not "hasn't stood here" in ui._finding.text:
		return "after turning it, it says '%s'" % ui._finding.text
	main.evenings.open()
	await root.get_tree().process_frame
	await root.get_tree().process_frame
	return "" if not ui.report.visible else "it shows while the market is open"


func test_every_line_fits_the_panel() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var label: Label = main.build_ui._finding
	main.build_ui.panel.visible = true
	label.visible = true
	var problem := ""
	for type in Catalogue.all():
		if not type.is_stall():
			continue
		var layout := MarketLayout.new()
		var id := layout.place(type.id, Vector2i(3, 3), DOWN)
		var report := StallReport.about(StallTally.new(type, StallSpot.of(layout, id)), 60, layout, id)
		for cause: Cause in Cause.values():
			for advice: Advice in Advice.values():
				for followed: bool in [false, true]:
					report.cause = cause
					report.advice = advice
					report.followed = followed
					label.text = report.line()
					await root.get_tree().process_frame
					if label.get_line_count() > 2 and _is_possible(cause, advice):
						problem = "'%s' takes %d lines" % [label.text, label.get_line_count()]
	main.free()
	return problem


func _is_possible(cause: Cause, advice: Advice) -> bool:
	match advice:
		Advice.LANTERN:
			return cause in [Cause.OUT_OF_THE_WAY, Cause.TOO_DARK, Cause.PASSED_BY, Cause.NO_APPETITE]
		Advice.TURN:
			return cause in [Cause.FACES_AWAY, Cause.NO_APPETITE]
		Advice.ANOTHER:
			return cause == Cause.QUEUE
	return true


# --- The summary ---

func test_a_good_evening_names_the_stall_with_the_most_to_gain() -> String:
	var spots: Array[Array] = [
		[SampleNights.whole_markets()[0].layout, "The goldfish stall has the most to gain: ", "Another goldfish stall would share it."],
		[SampleNights.whole_markets()[2].layout, "The ramen cart has the most to gain: ", "A lantern beside it would help."],
	]
	for spot in spots:
		var remark := NightSummary.new(_night(spot[0]), spot[0]).observation
		if not remark.begins_with(spot[1]) or not remark.ends_with(spot[2]):
			return "'%s'" % remark
	return ""
