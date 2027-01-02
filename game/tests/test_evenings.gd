extends RefCounted
## Money, one evening after another, and what is said about each.

const SampleNights := preload("res://tests/sample_nights.gd")

const UP := Facing.UP_RIGHT
const DOWN := Facing.DOWN_LEFT

var _layout: MarketLayout
var _purse: Purse
var _builder: Builder
var _evenings: Evenings


func _start(money := Purse.TO_BEGIN_WITH) -> void:
	_layout = MarketLayout.new()
	_purse = Purse.new(money)
	_builder = Builder.new(_layout, _purse)
	_evenings = Evenings.new(_purse, NightRun.new(_layout), 11)


func _build(items: Array) -> void:
	for item: Array in items:
		_layout.place(item[0], Vector2i(item[1], item[2]), item[3] if item.size() > 3 else 0)


func _click(cell: Vector2i, under: Array[int] = []) -> void:
	_builder.point_at(cell, under)
	_builder.press()
	_builder.release()


## Plays the evening to its end. `during` is called once, a third of the way in.
func _play(during := Callable()) -> NightSummary:
	_evenings.open()
	var run := _evenings.night_run
	run.set_speed(4)
	while run.is_running():
		run.advance(0.2)
		if during.is_valid() and run.is_running() and run.night.time() > 60.0:
			during.call()
			during = Callable()
	return _evenings.summary


# --- Paying ---

func test_placing_costs_and_removing_gives_it_all_back() -> String:
	_start()
	_builder.pick_up(&"yakitori")
	_click(Vector2i(3, 3))
	_click(Vector2i(3, 3))
	if _purse.money != 2400:
		return "one stall and one refused click left %d" % _purse.money
	_builder.cancel()
	var id := _layout.items()[0].id
	_click(Vector2i(3, 3), [id])
	_builder.turn()
	_builder.start_move()
	_click(Vector2i(7, 7))
	if _purse.money != 2400 or _layout.find(id).cell != Vector2i(7, 7):
		return "turning and moving left %d" % _purse.money
	_builder.remove_selected()
	_builder.remove_selected()
	return "" if _purse.money == 3000 else "removing it left %d" % _purse.money


func test_what_cannot_be_afforded_is_refused_and_says_so() -> String:
	_start(590)
	_builder.pick_up(&"yakitori")
	_builder.point_at(Vector2i(3, 3))
	if _builder.reason() != "Costs ¥600, you have ¥590":
		return "it says '%s'" % _builder.reason()
	_click(Vector2i(3, 3))
	if not _layout.items().is_empty() or _purse.money != 590:
		return "it was placed anyway"
	var told := [0]
	_builder.changed.connect(func() -> void: told[0] += 1)
	_purse.add(10)
	if _builder.reason() != "" or told[0] == 0:
		return "earning enough didn't change what is shown"
	_click(Vector2i(3, 3))
	return "" if _purse.money == 0 else "the last money couldn't be spent"


func test_painting_a_path_stops_when_the_money_does() -> String:
	_start(35)
	_builder.pick_up(&"path")
	_builder.point_at(Vector2i(1, 8))
	_builder.press()
	_builder.point_at(Vector2i(4, 8))
	_builder.point_at(Vector2i(1, 8))
	_builder.point_at(Vector2i(9, 8))
	_builder.release()
	return "" if _layout.items().size() == 3 and _purse.money == 5 else "%d paths, %d left" % [_layout.items().size(), _purse.money]


func test_amounts_are_easy_to_read() -> String:
	var texts: Dictionary[int, String] = {0: "¥0", 999: "¥999", 1000: "¥1,000", 1234567: "¥1,234,567"}
	for amount in texts:
		if Purse.yen(amount) != texts[amount]:
			return "%d is shown as %s" % [amount, Purse.yen(amount)]
	return ""


# --- Several evenings ---

func test_several_evenings_add_up() -> String:
	_start()
	var sample := SampleNights.first_market()
	for item in sample.layout.items():
		if not _purse.pay(item.type.cost):
			return "the first market costs more than there is"
		_layout.place(item.type.id, item.cell, item.facing)
	var expected := Purse.TO_BEGIN_WITH - sample.cost()
	var seeds := {}
	for i in 4:
		if _evenings.number != i + 1:
			return "evening %d is numbered %d" % [i + 1, _evenings.number]
		seeds[_evenings.seed_tonight()] = true
		var middle := [0]
		var summary := _play(func() -> void: middle[0] = _purse.money)
		var by_hand := 0
		var sold := 0
		for stall in summary.stalls:
			sold += stall.takings
			by_hand += stall.share
		if by_hand * 100 != sold * 30 or summary.share != by_hand or summary.takings != sold:
			return "the stalls took %d and the market got %d, not %d" % [sold, by_hand, summary.share]
		if middle[0] <= expected or middle[0] >= expected + by_hand:
			return "money didn't come in along the way"
		expected += by_hand
		if _purse.money != expected:
			return "after evening %d there is %d, not %d" % [i + 1, _purse.money, expected]
		if summary.happy + summary.content + summary.disappointed != summary.visitors:
			return "the moods don't cover everyone"
		if absi(summary.visitors - _evenings.crowd) > CrowdTuning.VISITORS_SPREAD:
			return "%d came on evening %d, not about %d" % [summary.visitors, i + 1, _evenings.crowd]
		if i == 0 and (_evenings.crowd != WordOfMouth.USUAL or summary.crowd_tomorrow <= WordOfMouth.USUAL or not summary.word.begins_with("Word gets around")):
			return "after a good first evening %d are to come: '%s'" % [summary.crowd_tomorrow, summary.word]
		_evenings.open()
		if _evenings.night_run.is_running():
			return "it opened again over the summary"
		_evenings.go_on()
		_evenings.go_on()
		if _evenings.crowd != summary.crowd_tomorrow:
			return "%d are expected, but the summary said %d" % [_evenings.crowd, summary.crowd_tomorrow]
	if seeds.size() != 4:
		return "evenings share a seed"
	return "" if _layout.items().size() == sample.layout.items().size() else "the layout changed overnight"


func test_an_empty_lot_is_never_a_dead_end() -> String:
	_start()
	var summary := _play()
	if summary.share != 0 or not summary.observation.begins_with("There was nothing to buy"):
		return "it says '%s'" % summary.observation
	_evenings.go_on()
	if _evenings.crowd != WordOfMouth.USUAL:
		return "an empty lot brings %d people" % _evenings.crowd
	return "" if _evenings.is_arranging() and _purse.money == 3000 else "can't go on with %d" % _purse.money


func test_a_removed_stall_keeps_what_it_earned() -> String:
	_start()
	_build([[&"yakitori", 2, 4, DOWN]])
	var summary := _play(func() -> void: _layout.remove(_layout.items()[0].id))
	if summary.stalls.size() != 1 or summary.stalls[0].name != "Yakitori stall (removed)" or summary.share == 0:
		return "it lists %d stalls and %d for the market" % [summary.stalls.size(), summary.share]
	return "" if _purse.money == 3000 + summary.share else "the money went away with the stall"


# --- The observation ---

func test_it_mentions_a_stall_few_people_noticed() -> String:
	_start()
	_build([[&"yakitori", 2, 4, DOWN], [&"goldfish", 9, 10, UP], [&"bench", 3, 7, UP], [&"bench", 4, 7, UP], [&"bench", 2, 7, UP], [&"bench", 1, 7, UP]])
	var remark := _play().observation
	if not remark.begins_with("Few people noticed the goldfish stall: ") or not remark.ends_with("No lantern lights it."):
		return "in the dark: '%s'" % remark
	_evenings.go_on()
	# A cause must have been there all night.
	remark = _play(func() -> void: _build([[&"path", 0, 0]])).observation
	return "" if remark.begins_with("Few people noticed the goldfish") and not "lantern" in remark else "rearranged: '%s'" % remark


func test_a_lantern_that_reaches_the_front_counts() -> String:
	_start()
	# The other stall gets one too, or on some evenings even fewer notice that one.
	_build([[&"yakitori", 2, 4, DOWN], [&"lantern", 4, 4], [&"goldfish", 9, 11, UP], [&"lantern", 11, 7]])
	for x in range(1, 8):
		_build([[&"bench", x, 7, UP]])
	var remark := _play().observation
	return "" if remark.begins_with("Few people noticed the goldfish") and not "lantern" in remark else "'%s'" % remark


func test_no_ranking_when_a_stall_came_late() -> String:
	_start()
	_build([[&"yakitori", 2, 4, DOWN], [&"ramen", 5, 4, DOWN], [&"lantern", 4, 4]])
	for x in range(1, 8):
		_build([[&"bench", x, 7, UP]])
	var remark := _play(func() -> void: _build([[&"goldfish", 9, 10, UP]])).observation
	return "" if remark.ends_with("visitors bought something.") else "'%s'" % remark


func test_a_shared_line_tells_what_was_removed() -> String:
	_start()
	@warning_ignore("integer_division")
	for i in 9:
		_build([[&"goldfish", (i % 4) * 2 + 2, (i / 4) * 2, DOWN]])
	var summary := _play(func() -> void:
		_layout.remove(_layout.items()[0].id)
		_layout.remove(_layout.items()[0].id))
	return "" if summary.stalls[0].name == "Goldfish scooping ×7 (2 removed)" else summary.stalls[0].name


func test_a_stall_that_was_not_there_all_night_is_not_judged() -> String:
	for how in 2:
		_start()
		_build([[&"yakitori", 2, 4, DOWN], [&"bench", 3, 7, UP], [&"bench", 4, 7, UP], [&"bench", 2, 7, UP], [&"bench", 1, 7, UP]])
		if how == 1:
			_build([[&"goldfish", 9, 9, UP]])
		var remark := _play(func() -> void:
			if how == 0:
				_build([[&"goldfish", 9, 10, UP]])
			else:
				_layout.move(_layout.items()[-1].id, Vector2i(9, 10), UP)).observation
		if "goldfish" in remark:
			return "%s: '%s'" % [["placed late", "moved"][how], remark]
	return ""


func test_it_mentions_seats_when_many_found_none() -> String:
	_start()
	_build([[&"yakitori", 2, 4, DOWN], [&"ramen", 5, 4, DOWN], [&"lantern", 4, 4]])
	var summary := _play()
	if summary.observation != "%d people wanted to sit down and eat, but found no seat near the food." % summary.without_seat:
		return "without benches: '%s'" % summary.observation
	if summary.sat_down != 0:
		return "%d sat down without a bench" % summary.sat_down
	var before := summary.happy
	_evenings.go_on()
	_build([[&"bench", 1, 7, UP], [&"bench", 2, 7, UP], [&"bench", 3, 7, UP], [&"bench", 4, 7, UP], [&"bench", 5, 7, UP]])
	summary = _play()
	if "seat" in summary.observation or summary.sat_down == 0:
		return "with benches: '%s'" % summary.observation
	return "" if summary.happy > before else "benches made %d happy, from %d" % [summary.happy, before]


func test_it_mentions_a_stall_nobody_can_reach() -> String:
	_start()
	_build([[&"yakitori", 2, 4, DOWN], [&"ramen", 5, 0, UP]])
	var remark := _play().observation
	if not remark.begins_with("Nobody could reach the front of the ramen cart."):
		return "'%s'" % remark
	# Something else that changes meanwhile makes it no less true.
	_evenings.go_on()
	remark = _play(func() -> void: _build([[&"path", 0, 0]])).observation
	if not remark.begins_with("Nobody could reach the front of the ramen cart."):
		return "with a path laid that night: '%s'" % remark
	# It was open until the middle of this one.
	_evenings.go_on()
	_layout.move(_layout.items()[1].id, Vector2i(5, 3), DOWN)
	remark = _play(func() -> void: _build([[&"bench", 5, 4, UP], [&"bench", 6, 4, UP]])).observation
	return "" if not "reach" in remark else "blocked halfway: '%s'" % remark


func test_stalls_of_one_kind_are_told_apart_or_share_a_line() -> String:
	_start()
	_build([[&"goldfish", 9, 10, UP], [&"goldfish", 2, 4, DOWN]])
	var names := []
	for stall in _play().stalls:
		names.append(stall.name)
	names.sort()
	if names != ["Goldfish scooping (1st from the gate)", "Goldfish scooping (2nd from the gate)"]:
		return "two are called %s" % [names]
	_evenings.go_on()
	for i in 8:
		_build([[&"yakitori", (i % 4) * 2 + 2, 0 if i < 4 else 2, DOWN]])
	var summary := _play()
	names.clear()
	var shares := 0
	for stall in summary.stalls:
		names.append(stall.name)
		shares += stall.share
		if stall.noticed > summary.visitors:
			return "%d of %d people noticed %s" % [stall.noticed, summary.visitors, stall.name]
	names.sort()
	return "" if names == ["Goldfish scooping ×2", "Yakitori stall ×8"] and shares == summary.share else "ten became %s" % [names]
