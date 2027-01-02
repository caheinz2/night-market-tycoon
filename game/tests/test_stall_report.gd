extends RefCounted
## What is said about a stall's last evening, and that following it helps.

const SampleNights := preload("res://tests/sample_nights.gd")
const PlayedNights := preload("res://tests/played_nights.gd")
const Advice := StallReport.Advice
const Cause := StallReport.Cause
const UP := Facing.UP_RIGHT
const DOWN := Facing.DOWN_LEFT
const NIGHTS := 3
## Mostly with tests in test_replayed_nights.gd.
const SHARES := {
	"test_a_lantern_helps_a_stall_few_people_come_to": "far corner",
	"test_turning_helps_a_stall_that_faces_away": "facing",
	"test_a_lantern_helps_a_dark_stall": "piled lanterns",
	"test_toys_alone_are_told_what_is_missing": "toys",
	"test_a_lit_path_helps_a_stall_far_from_everyone": "out of the way",
	"test_another_stall_helps_where_the_queue_is_too_long": "street",
	"test_a_good_evening_names_the_stall_with_the_most_to_gain": "street",
}


func _night(layout: MarketLayout, random_seed := 1, extra := 0) -> MarketNight:
	return PlayedNights.play(layout, random_seed, extra)


func _find(layout: MarketLayout, type: StringName) -> int:
	for item in layout.items():
		if item.type.id == type:
			return item.id
	return 0


## Replays a few nights before and after the player does what the report says. It
## has to say so each night, and enough people more have to buy at stalls of that type.
func _follow(layout: MarketLayout, type: StringName, causes: Array, advice: Advice, change: Callable, times: float, extra := 0, first_seed := 1) -> String:
	var id := _find(layout, type)
	var after := layout.copy()
	change.call(after, id)
	if after.version == layout.copy().version:
		return "nothing was changed"
	var bought: Array[int] = [0, 0]
	for random_seed in range(first_seed, first_seed + NIGHTS):
		var night := _night(layout, random_seed, extra)
		var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
		if not report.cause in causes or report.advice != advice or report.followed:
			return "night %d: %s, '%s'" % [random_seed, report.people, report.line()]
		# After a move, its numbers are about another spot and nothing is said at all.
		if after.find(id).cell == layout.find(id).cell and advice != Advice.TURN and not StallReport.about(night.tallies[id], night.arrived, after, id).line().ends_with("You have changed that since."):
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


## Beyond where people stroll, a lantern alone brings nobody.
func test_a_lit_path_helps_a_stall_far_from_everyone() -> String:
	var samples := SampleNights.out_of_the_way()
	for start: int in [0, 2]:
		var problem := _follow(samples[start].layout, &"goldfish", [Cause.OUT_OF_THE_WAY], Advice.LEAD_THERE,
				func(layout: MarketLayout, _id: int) -> void:
					for item in samples[4].layout.items():
						layout.place(item.type.id, item.cell, item.facing), 10.0)
		if problem != "":
			return "%s: %s" % [samples[start].name, problem]
	return ""


func test_a_lantern_helps_a_dark_stall() -> String:
	return _follow(SampleNights.piled_lanterns()[0].layout, &"ramen", [Cause.TOO_DARK], Advice.LANTERN,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"lantern", Vector2i(9, 3)), 1.35)


func test_a_lantern_helps_a_dark_stall_that_people_pass_behind() -> String:
	return _follow(SampleNights.dark_corner().layout, &"yakitori", [Cause.PASSED_BY, Cause.TOO_DARK], Advice.LANTERN,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"lantern", Vector2i(8, 1)), 1.25, 0, 4)  # On the 3rd evening, as on one in ten, turning it would win a few more.


func test_turning_helps_a_stall_that_faces_away() -> String:
	return _follow(SampleNights.facing()[1].layout, &"ramen", [Cause.FACES_AWAY, Cause.NO_APPETITE], Advice.TURN,
			func(layout: MarketLayout, id: int) -> void: layout.move(id, Vector2i(6, 3), DOWN), 1.12)


func test_another_stall_helps_where_the_queue_is_too_long() -> String:
	return _follow(SampleNights.whole_markets()[0].layout, &"goldfish", [Cause.QUEUE], Advice.ANOTHER,
			func(layout: MarketLayout, _id: int) -> void: layout.place(&"goldfish", Vector2i(8, 4), DOWN), 1.25)


## Both are also the pairs of spots that the last two stalls are made for.
func test_ice_by_the_gate_belongs_farther_away() -> String:
	return _follow(SampleNights.quiet_stalls()[0].layout, &"ice", [Cause.TOO_EARLY], Advice.FARTHER,
			func(layout: MarketLayout, id: int) -> void: layout.move(id, Vector2i(16, 3), DOWN), 1.5)


## On the smallest lot, the middle is as far as it pays to go.
func test_ice_on_the_smallest_lot_is_only_sent_away_from_right_by_the_gate() -> String:
	var market := SampleNights._room_for_one()
	var problem := _follow(SampleNights.Sample.new("", &"", market + [[&"ice", 1, 3, DOWN]]).layout, &"ice", [Cause.TOO_EARLY, Cause.PASSED_BY], Advice.FARTHER,
			func(layout: MarketLayout, id: int) -> void: layout.move(id, Vector2i(4, 6), UP), 1.3)
	if problem != "":
		return problem
	var layout := SampleNights.Sample.new("", &"", market + [[&"ice", 4, 6, UP]]).layout
	var id := _find(layout, &"ice")
	var night := _night(layout)
	var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
	return "" if report.advice != Advice.FARTHER else "in the middle: '%s'" % report.line()


func test_plants_in_a_crowd_belong_in_a_quieter_spot() -> String:
	return _follow(SampleNights.quiet_stalls()[2].layout, &"plants", [Cause.TOO_CROWDED], Advice.CALMER,
			func(layout: MarketLayout, id: int) -> void: layout.move(id, Vector2i(12, 13), DOWN), 1.5)


func test_too_early_and_too_crowded_are_told_apart_from_other_reasons() -> String:
	for case: Array in [
		# Type, where, how many were too early, in a crowd and put off by the queue, and what is said.
		[&"ice", Vector2i(2, 3), 20, 0, 5, Cause.TOO_EARLY, Advice.FARTHER],
		[&"ice", Vector2i(9, 3), 20, 0, 5, Cause.TOO_EARLY, Advice.NONE],
		[&"ice", Vector2i(9, 3), 10, 0, 20, Cause.QUEUE, Advice.ANOTHER],
		[&"ice", Vector2i(9, 3), 4, 0, 4, Cause.NO_APPETITE, Advice.NONE],
		[&"plants", Vector2i(9, 3), 0, 20, 5, Cause.TOO_CROWDED, Advice.CALMER],
		[&"plants", Vector2i(9, 3), 0, 4, 4, Cause.NO_APPETITE, Advice.NONE],
	]:
		var layout := MarketLayout.new()
		var id := layout.place(case[0], case[1], DOWN)
		var tally := StallTally.new(layout.find(id).type, StallSpot.of(layout, id))
		tally.could_be_reached = true
		tally.had_others = true
		for i in 35:
			tally.add_noticed(i)
			if i >= 30:
				# Whatever kept them away at first, these came after all.
				tally.add_too_early(i)
				tally.add_put_off_by_crowd(i)
				tally.add_queued(i)
			if i < case[2]:
				tally.add_too_early(i)
			if i < case[3]:
				tally.add_put_off_by_crowd(i)
			if i < case[4]:
				tally.add_put_off_by_queue(i)
		var report := StallReport.about(tally, 35, layout, id)
		if report.cause != case[5] or report.advice != case[6]:
			return "%s: '%s'" % [case, report.line()]
	return ""


## Behind them is a busy lane, and turned towards it they would sell a fifth of that.
func test_plants_with_their_back_to_a_crowd_are_not_told_to_turn() -> String:
	var layout := SampleNights.quiet_stalls()[2].layout
	var id := _find(layout, &"plants")
	layout.move(id, layout.find(id).cell, DOWN)
	var night := _night(layout)
	var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
	return "" if report.advice != Advice.TURN and night.tallies[id].bought >= 8 else "%d sold, '%s'" % [night.tallies[id].bought, report.line()]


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
	for i in 60:
		tally._looks.between(i, tally._id)[WeighedLooks.IN_REACH] = 1.0
	var full := StallReport.about(tally, 60, layout, id)
	layout.remove(around[0])
	var free := StallReport.about(tally, 60, layout, id)
	if full.advice != Advice.NONE or free.advice != Advice.LANTERN:
		return "'%s' and '%s'" % [full.line(), free.line()]
	# One that stood there all evening doesn't make room for another.
	layout.place(&"lantern", Vector2i(4, 10))
	tally.spot = StallSpot.of(layout, id)
	for i in 60:
		WeighedLooks._add_missed(tally._looks.between(i, 0), MarketSenses.Look.new(0.0, 1.0, 0.0, 0.0, 0.0))
		tally._looks.between(i, tally._id)[WeighedLooks.NEAR] = 1.0
	full = StallReport.about(tally, 60, layout, id)
	return "" if full.advice == Advice.NONE else "with a lantern already: '%s'" % full.line()


func test_turning_counts_those_it_would_lose() -> String:
	var gains: Array[float] = []
	for behind: int in [10, 30]:
		var tally := StallTally.new(Catalogue.find(&"ramen"))
		for i in 30:
			tally.add_noticed(i)
			WeighedLooks._add_caught(tally._looks.between(i, 0), MarketSenses.Look.new(0.5, 0.5, 0.0, 0.0, 0.25))
		for i in range(30, 30 + behind):
			WeighedLooks._add_missed(tally._looks.between(i, 0), MarketSenses.Look.new(0.0, 0.0, 0.0, 1.0, 0.0))
		gains.append(tally.would_have_noticed(StallSpot.Change.TURN_2))
		if absf(tally.would_have_noticed(StallSpot.Change.TURN_3) + 15.0) > 0.001:
			return "half the chance should lose half: %f" % tally.would_have_noticed(StallSpot.Change.TURN_3)
		WeighedLooks._add_later(tally._looks.between(0, 0), MarketSenses.Look.new(0.0, 0.0, 0.0, 1.0, 0.0))
		if absf(tally.would_have_noticed(StallSpot.Change.TURN_2) - gains[-1] - 1.0) > 0.001:
			return "someone who would have seen it later isn't lost"
	return "" if gains == [-20.0, 0.0] else str(gains)


## Follows it with the button, as a player would.
func test_it_says_how_often_to_press_turn() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"ramen", Vector2i(5, 5), UP)
	# In the way of a quarter turn.
	layout.place(&"lantern", Vector2i(5, 6))
	var tally := StallTally.new(layout.find(id).type, StallSpot.of(layout, id))
	tally.could_be_reached = true
	for i in 60:
		tally._looks.between(i, tally._id)[WeighedLooks.NEAR] = 1.0
		WeighedLooks._add_missed(tally._looks.between(i, 0), MarketSenses.Look.new(0.0, 0.0, 0.9, 0.8, 0.0))
	var report := StallReport.about(tally, 60, layout, id)
	if report.line() != "It faced away from many people. Turning it once would help.":
		return "'%s'" % report.line()
	var builder := Builder.new(layout, Purse.new())
	builder.point_at(Vector2i(5, 5), [id])
	builder.press()
	builder.release()
	builder.turn()
	return "" if layout.find(id).facing == DOWN else "that made it face %d" % layout.find(id).facing


func test_a_stall_cut_off_for_a_while_is_not_said_to_lack_appetite() -> String:
	var layout := SampleNights.facing()[0].layout
	var id := _find(layout, &"ramen")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var night := MarketNight.new(layout, rng)
	var benches: Array[int] = []
	while not night.is_over():
		night.step()
		if benches.is_empty() and night.time() > 90.0:
			for x: int in [6, 7]:
				benches.append(layout.place(&"bench", Vector2i(x, 4)))
	for bench in benches:
		layout.remove(bench)
	var line := StallReport.about(night.tallies[id], night.arrived, layout, id).line()
	return "" if line == "Its front was cut off for part of the evening." else "'%s'" % line


func test_no_other_stall_is_suggested_on_a_full_lot() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"ramen", Vector2i(3, 3), DOWN)
	var tally := StallTally.new(layout.find(id).type, StallSpot.of(layout, id))
	tally.could_be_reached = true
	for i in 30:
		tally.add_noticed(i)
		tally.add_put_off_by_queue(i)
	if StallReport.about(tally, 30, layout, id).advice != Advice.ANOTHER:
		return "on an empty lot it should be"
	for y in 12:
		for x in 12:
			if (x + y) % 2 == 0:
				layout.place(&"lantern", Vector2i(x, y))
	var line := StallReport.about(tally, 30, layout, id).line()
	return "" if line == "The queue put many off." else "'%s'" % line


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
					report.turns = 3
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
		Advice.CLEAR:
			return cause == Cause.NO_ROOM
		Advice.LEAD_THERE:
			return cause == Cause.OUT_OF_THE_WAY
		Advice.FARTHER:
			return cause in [Cause.TOO_EARLY, Cause.PASSED_BY, Cause.NO_APPETITE]
		Advice.CALMER:
			return cause in [Cause.TOO_CROWDED, Cause.PASSED_BY, Cause.NO_APPETITE]
	return true


func test_clearing_room_helps_a_cramped_gallery() -> String:
	return _follow(SampleNights.later_stalls()[5].layout, &"shooting", [Cause.NO_ROOM], Advice.CLEAR,
			func(layout: MarketLayout, _id: int) -> void:
				for cell: Vector2i in [Vector2i(3, 4), Vector2i(4, 4)]:
					layout.remove(layout.standing_at(cell).id), 1.1)


## What counts is the room there was during the evening, not at its start.
func test_a_gallery_blocked_or_cleared_early_is_judged_by_the_rest_of_the_evening() -> String:
	for cleared: bool in [true, false]:
		var layout := SampleNights.later_stalls()[5 if cleared else 4].layout
		var id := _find(layout, &"shooting")
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var night := MarketNight.new(layout, rng)
		for i in 5:
			night.step()
		for cell: Vector2i in [Vector2i(3, 4), Vector2i(4, 4)]:
			if cleared:
				layout.remove(layout.standing_at(cell).id)
			else:
				layout.place(&"lantern", cell)
		night.play_out()
		var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
		if (report.cause == Cause.NO_ROOM) == cleared or (not cleared and report.advice != Advice.CLEAR):
			return "%s: '%s'" % ["cleared" if cleared else "blocked", report.line()]
	return ""


## No lantern and no turning sells toys to people who have nothing else to do.
func test_toys_alone_are_told_what_is_missing() -> String:
	var layout := MarketLayout.new()
	var id := layout.place(&"toys", Vector2i(4, 4), DOWN)
	for lit: bool in [false, true]:
		if lit:
			layout.place(&"lantern", Vector2i(3, 4))
		var night := _night(layout)
		var report := StallReport.about(night.tallies[id], night.arrived, layout, id)
		if report.cause != Cause.NO_OTHERS or report.advice != Advice.NONE:
			return "its report: '%s'" % report.line()
		var remark := NightSummary.new(night, layout).observation
		if not remark.begins_with("People only buy from the toy stall once they have eaten or played"):
			return "the summary: '%s'" % remark
	# With anything else to buy, its spot is judged like any other, also when few have bought.
	var small := MarketLayout.new()
	small.place(&"goldfish", Vector2i(3, 3), DOWN)
	small.place(&"lantern", Vector2i(2, 3))
	var dark := small.place(&"toys", Vector2i(9, 10), DOWN)
	var small_night := _night(small)
	var dark_report := StallReport.about(small_night.tallies[dark], small_night.arrived, small, dark)
	if dark_report.advice == Advice.NONE or dark_report.cause == Cause.NO_OTHERS:
		return "far from one other stall: '%s'" % dark_report.line()
	if NightSummary.new(small_night, small).observation.contains("once they have eaten"):
		return "the summary with one other stall: '%s'" % NightSummary.new(small_night, small).observation
	for i: int in [6, 7]:
		var busy := SampleNights.later_stalls()[i].layout
		var toys := _find(busy, &"toys")
		var night := _night(busy)
		var report := StallReport.about(night.tallies[toys], night.arrived, busy, toys)
		if report.cause == Cause.NO_OTHERS or (i == 6 and report.advice == Advice.NONE):
			return "beside other stalls: '%s'" % report.line()
	return ""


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


func test_good_spots_are_only_praised_together_if_all_are() -> String:
	for all_well: bool in [true, false]:
		var layout := MarketLayout.new()
		var ramen := layout.place(&"ramen", Vector2i(4, 4), DOWN)
		var goldfish := layout.place(&"goldfish", Vector2i(9, 10), UP)
		layout.place(&"lantern", Vector2i(8, 10))
		var night := MarketNight.new(layout, RandomNumberGenerator.new())
		night.arrived = 60
		for i in 60:
			night.tallies[ramen]._looks.between(i, night.tallies[ramen]._id)[WeighedLooks.NEAR] = 1.0
			night.tallies[goldfish]._looks.between(i, night.tallies[goldfish]._id)[WeighedLooks.IN_REACH] = 1.0
			if i < 27 or all_well:
				night.tallies[goldfish]._looks.between(i, night.tallies[goldfish]._id)[WeighedLooks.NEAR] = 1.0
			if i < 55:
				night.tallies[ramen].add_noticed(i)
			if i < 30:
				night.tallies[ramen].add_queued(i)
				night.tallies[ramen].add_sale(i)
			if i < (55 if all_well else 25):
				night.tallies[goldfish].add_noticed(i)
			if i < (29 if all_well else 11):
				night.tallies[goldfish].add_queued(i)
				night.tallies[goldfish].add_sale(i)
		var remark := NightSummary.new(night, layout).observation
		var expected := "Your stalls are in good spots, and the ramen cart did best: " if all_well else "The ramen cart did best: "
		if remark != expected + "30 of 60 visitors bought there.":
			return "'%s'" % remark
	return ""
