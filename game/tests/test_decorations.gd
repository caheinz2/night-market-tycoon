extends RefCounted
## What each decoration does to people, and that ten of one do no more than one.

const Replay := preload("res://tests/replay.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const Doing := Visitor.Doing
const TUB := Vector2i(6, 6)


func test_a_banner_shows_a_lit_stall_from_farther_off_and_ten_do_no_more() -> String:
	var dark := _sights([])
	var lit := _sights([[&"lantern", 5, 4]])
	if dark[1] - dark[0] > (lit[1] - lit[0]) * 0.6 or lit[1] < lit[0] * 1.5:
		return "sight without and with a banner: dark %s, lit %s" % [dark, lit]
	return "" if lit[2] == lit[1] else "more banners: %s" % [lit]


## How far off a goldfish stall is seen with no banner, one, and as many as fit around it.
func _sights(others: Array) -> Array[float]:
	var sights: Array[float] = []
	for banners: Array in [[], [[4, 5]], [[4, 5], [4, 4], [6, 4], [7, 4], [7, 5]]]:
		var items := [[&"goldfish", 5, 5, Facing.DOWN_LEFT]] + others
		for cell: Array in banners:
			items.append([&"banner", cell[0], cell[1]])
		sights.append(MarketSenses.new(_layout(items)).stalls[0].sight)
	return sights


func test_a_gallery_gains_less_from_a_banner_than_other_stalls() -> String:
	var gains: Array[float] = []
	for id: StringName in [&"goldfish", &"shooting"]:
		var items := [[id, 5, 5, Facing.DOWN_LEFT], [&"lantern", 5, 4]]
		var before := MarketSenses.new(_layout(items)).stalls[0].sight
		gains.append(MarketSenses.new(_layout(items + [[&"banner", 4, 5]])).stalls[0].sight / before)
	return "" if gains[1] < 1.3 and gains[1] < gains[0] else "%s" % [gains]


func test_people_turn_round_for_chimes_even_behind_things_but_once() -> String:
	var items := [[&"chimes", 6, 9]]
	for x in range(3, 10):
		items.append([&"bench", x, 7, Facing.UP_RIGHT])
	var night := _night(_layout(items))
	var visitor := _stroller(night, Vector2(6, 4))
	visitor.keen_ears = 1.0
	visitor.stroll_to = Vector2i(11, 0)
	_steps(night, 6)
	if visitor.drawn_to == 0 or not visitor.stroll_to in _around(Vector2i(6, 9)):
		return "they go on to %s" % visitor.stroll_to
	_steps(night, 100)
	if visitor.heard != ([Vector2(6, 9)] as Array[Vector2]) or night.followed_chimes < 1:
		return "they never got there: %s at %s" % [visitor.heard, visitor.pos]
	return "" if visitor.drawn_to == 0 else "they come back for the same chimes"


func test_one_that_is_closed_in_is_told_and_keeps_nobody_from_another() -> String:
	for id: StringName in [&"chimes", &"tub"]:
		var layout := _layout([[id, 11, 0], [id, 6, 2], [&"lantern", 10, 0], [&"lantern", 10, 1], [&"lantern", 11, 1]])
		var night := _night(layout)
		var visitor := _stroller(night, Vector2(9, 1))
		visitor.keen_ears = 1.0
		visitor.tired_at = 0.0
		_steps(night, 6)
		if visitor.drawn_to != layout.standing_at(Vector2i(6, 2)).id:
			return "%s: they are drawn to %d" % [id, visitor.drawn_to]
		if ThingEffect.of_placed(layout, layout.standing_at(Vector2i(11, 0)).id).blocked != ThingEffect.Blocked.NO_WAY:
			return "%s: nothing says that nobody can get there" % id
		if ThingEffect.of_placed(layout, visitor.drawn_to).blocked != ThingEffect.Blocked.NO:
			return "%s: the open one is said to be closed in" % id
	return ""


func test_ears_differ() -> String:
	var decorations := Decorations.new(_layout([[&"chimes", 6, 6]]), WalkMap.new(_layout([])))
	var far := decorations.nearest_heard(Vector2(0, 6), 1.0, []) != null
	return "" if far and decorations.nearest_heard(Vector2(0, 6), 0.4, []) == null else "how well people hear makes no difference"


func test_flowers_cheer_a_stroller_up_once_and_not_right_after_coming() -> String:
	var night := _night(_layout([[&"glories", 6, 6]]))
	var visitor := _stroller(night, Vector2(6, 5))
	visitor.came_at = night.time()
	var mood := visitor.mood
	visitor.busy_until = INF
	_steps(night, 6)
	if visitor.was_cheered:
		return "someone who just came has eyes for them"
	visitor.came_at = -CrowdTuning.EYES_FOR_FLOWERS_AFTER
	_steps(night, 30)
	var gain := Catalogue.find(&"glories").cheers
	return "" if visitor.was_cheered and is_equal_approx(visitor.mood, mood + gain) else "mood went from %.2f to %.2f" % [mood, visitor.mood]


func test_tired_people_cool_off_once_and_stay_longer() -> String:
	var night := _night(_layout([[&"tub", TUB.x, TUB.y]]))
	var visitor := _stroller(night, Vector2(6, 3))
	visitor.tired_at = INF
	var leaves := visitor.leave_at
	_steps(night, 6)
	if visitor.drawn_to != 0:
		return "someone who isn't tired goes there"
	visitor.pos = Vector2(6, 3)
	visitor.tired_at = 0.0
	visitor.stroll_to = Visitor.NOWHERE
	visitor.next_cell = Visitor.NOWHERE
	_steps(night, 40)
	if not visitor.was_refreshed or not is_equal_approx(visitor.leave_at, leaves + Catalogue.find(&"tub").refreshes):
		return "refreshed: %s, leaves at %.1f instead of %.1f" % [visitor.was_refreshed, visitor.leave_at, leaves]
	visitor.tired_at = 0.0
	_steps(night, 6)
	return "" if visitor.drawn_to == 0 else "they go a second time"


func test_people_forget_a_decoration_that_goes_away() -> String:
	for moved: bool in [false, true]:
		var layout := _layout([[&"chimes", 6, 9]])
		var night := _night(layout)
		var visitor := _stroller(night, Vector2(6, 2))
		visitor.keen_ears = 1.0
		_steps(night, 6)
		if visitor.drawn_to == 0:
			return "they don't go there to begin with"
		var id := visitor.drawn_to
		if moved:
			layout.move(id, Vector2i(11, 0), 0)
		else:
			layout.remove(id)
		night.step()
		if visitor.stroll_to in _around(Vector2i(6, 9)) and visitor.drawn_to != 0:
			return "they still go to where it was"
	return ""


## Ten of one kind in one place, over a whole night, and nobody gets more than once what one gives.
func test_ten_of_a_kind_do_no_more_for_anyone_than_one() -> String:
	var items := [[&"yakitori", 2, 3, Facing.DOWN_LEFT]]
	for x in 10:
		items.append([&"path", x, 5])
	for id: StringName in [&"chimes", &"glories", &"tub"]:
		for i in 10:
			@warning_ignore("integer_division")
			items.append([id, 2 + i % 5, {&"chimes": 7, &"glories": 9, &"tub": 11}[id] - i / 5])
	var night := _night(_layout(items))
	night.play_out()
	var by_kind: Dictionary[CrowdEvent.Kind, Dictionary] = {}
	for event in night.take_events():
		if event.kind in [CrowdEvent.Kind.CHEERED, CrowdEvent.Kind.REFRESHED]:
			var who: Dictionary = by_kind.get_or_add(event.kind, {})
			if who.has(event.visitor_id):
				return "visitor %d twice" % event.visitor_id
			who[event.visitor_id] = true
	if night.cheered == 0 or night.refreshed == 0 or night.followed_chimes == 0:
		return "the test needs all three: %d, %d, %d" % [night.cheered, night.refreshed, night.followed_chimes]
	return "" if night.followed_chimes <= night.arrived else "%d came to chimes %d times" % [night.arrived, night.followed_chimes]


# --- In replayed nights, at about half the usual effect ---

func test_a_banner_beats_a_lantern_for_a_lit_stall_far_off() -> String:
	return _wins(&"banner", &"goldfish", 1.3)


func test_chimes_beat_a_lantern_where_a_stall_faces_away() -> String:
	return _wins(&"chimes", &"goldfish", 1.25)


func test_flowers_and_a_tub_beat_a_bench_on_a_lane_that_needs_no_seats() -> String:
	var problem := _wins(&"glories", &"mood", 1.03)
	return problem if problem != "" else _wins(&"tub", &"stay", 1.1)


func _wins(id: StringName, measure: StringName, at_least: float) -> String:
	var found: Array[float] = []
	for sample: SampleNights.Sample in SampleNights.decorations()[id].slice(0, 3):
		found.append(Replay.new(sample.layout, 2).average(measure))
	return "" if found[1] > found[0] * at_least and found[1] > found[2] else "%s with nothing, %s, something else: %s" % [measure, id, found]


# --- Helpers ---

func _layout(items: Array) -> MarketLayout:
	return SampleNights.Sample.new("", &"", items).layout


func _night(layout: MarketLayout) -> MarketNight:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return MarketNight.new(layout, rng)


## Someone who will be around for a while, apart from those who come by themselves.
func _stroller(night: MarketNight, pos: Vector2) -> Visitor:
	var visitor := Visitor.new(1000, 5, 0.0)
	visitor.pos = pos
	visitor.leave_at = 500.0
	visitor.bored_at = 500.0
	visitor.tired_at = INF
	night.visitors.append(visitor)
	return visitor


func _steps(night: MarketNight, count: int) -> void:
	for i in count:
		night.step()


func _around(cell: Vector2i) -> Array[Vector2i]:
	var around: Array[Vector2i] = []
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			around.append(cell + Vector2i(x, y))
	return around
