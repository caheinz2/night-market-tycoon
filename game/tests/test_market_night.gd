extends RefCounted

const Doing := Visitor.Doing
const Kind := CrowdEvent.Kind


# --- The night as a whole ---

func test_same_seed_layout_and_changes_give_the_same_night() -> String:
	var first := _diary(7)
	if first != _diary(7):
		return "two runs differ"
	return "" if first != _diary(8) else "another seed gives the same night"


func test_visitors_come_singly_then_mostly_in_the_middle() -> String:
	for random_seed in 20:
		var night := _night(MarketLayout.new(), random_seed)
		# When people come is settled at opening, so only a few nights are played.
		var by_third: Array[int] = [0, 0, 0]
		var early := 0
		for arrival in night._coming:
			by_third[mini(2, int(arrival.time / (CrowdTuning.OPEN_FOR / 3)))] += 1
			early += int(arrival.time <= 5.0)
		if early < 1 or early > 4:
			return "seed %d: %d come in the first 5 seconds" % [random_seed, early]
		if night._coming.size() < 50 or night._coming.size() > 70:
			return "seed %d: %d visitors" % [random_seed, night._coming.size()]
		if by_third[1] <= by_third[0] or by_third[1] <= by_third[2]:
			return "seed %d: by third of the night: %s" % [random_seed, by_third]
		if random_seed >= 3:
			continue
		while not night.is_over():
			var due := night._coming.filter(func(arrival: MarketNight.Arrival) -> bool: return arrival.time <= night.time()).size()
			if night.arrived != due:
				return "seed %d: %d had come at %.1f s, not %d" % [random_seed, night.arrived, night.time(), due]
			night.step()
		if night.time() > CrowdTuning.OPEN_FOR + 30.0:
			return "seed %d: still there at %.0f s" % [random_seed, night.time()]
	return ""


func test_extra_people_join_the_usual_ones() -> String:
	var layout := MarketLayout.new()
	var usual := _who_comes(layout, 0)
	var more := _who_comes(layout, 60)
	if more.size() != usual.size() + 60:
		return "%d came instead of %d" % [more.size(), usual.size() + 60]
	for id in usual:
		if more.get(id) != usual[id]:
			return "visitor %d is someone else, or comes at another time" % id
	return ""


## When each person arrives and who they are, by id.
func _who_comes(layout: MarketLayout, extra: int) -> Dictionary[int, Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var night := MarketNight.new(layout, rng, extra)
	var people: Dictionary[int, Array] = {}
	while night.time() < CrowdTuning.LAST_ARRIVAL + 1.0:
		night.step()
		for visitor in night.visitors:
			if not people.has(visitor.id):
				people[visitor.id] = [night.time(), visitor.rng.seed, visitor.hunger, visitor.speed]
	return people


func test_visitors_enter_and_leave_by_the_gate() -> String:
	var night := _night(_market())
	var here: Dictionary[int, bool] = {}
	var left := 0
	while not night.is_over():
		night.step()
		for visitor in night.visitors:
			if not here.has(visitor.id):
				here[visitor.id] = true
				if _distance_to_gate(visitor.pos) > 0.8:
					return "someone appeared at %s" % visitor.pos
		for event in night.take_events():
			if event.kind == Kind.LEFT:
				left += 1
				if _distance_to_gate(event.pos) > 0.8:
					return "someone left at %s" % event.pos
	return _same([here.size(), left], [night.arrived, night.arrived])


# --- Noticing ---

func test_more_lanterns_on_one_spot_add_less_and_less() -> String:
	var layout := MarketLayout.new()
	var spot := Vector2i(5, 5)
	var last := 0.0
	var last_gain := INF
	# All four are equally far from the spot.
	for cell: Vector2i in [Vector2i(4, 5), Vector2i(6, 5), Vector2i(5, 4), Vector2i(5, 6)]:
		layout.place(&"lantern", cell)
		var light := MarketSenses.new(layout).light_at(spot)
		if light <= last or light - last >= last_gain or light > 1.0:
			return "light went from %f to %f" % [last, light]
		last_gain = light - last
		last = light
	return ""


func test_light_and_smell_fade_and_smell_reaches_further() -> String:
	var layout := MarketLayout.new()
	layout.place(&"yakitori", Vector2i(0, 0), Facing.DOWN_LEFT)
	var senses := MarketSenses.new(layout)
	for x in range(2, 6):
		if senses.smell_at(Vector2i(x, 1)) <= senses.smell_at(Vector2i(x + 1, 1)):
			return "smell doesn't fade at %d" % x
	if senses.light_at(Vector2i(1, 1)) <= 0.0:
		return "a stall gives no light"
	if senses.light_at(Vector2i(4, 1)) > 0.0 or senses.smell_at(Vector2i(4, 1)) <= 0.0:
		return "smell doesn't reach further than the stall's own light"
	var game := MarketLayout.new()
	game.place(&"goldfish", Vector2i(0, 0), Facing.DOWN_LEFT)
	return _same(MarketSenses.new(game).smell_at(Vector2i(1, 1)), 0.0)


func test_stalls_are_noticed_when_near_lit_and_seen_from_the_front() -> String:
	var dark := MarketLayout.new()
	dark.place(&"goldfish", Vector2i(5, 2), Facing.DOWN_LEFT)
	var lit := MarketLayout.from_dict(dark.to_dict())
	lit.place(&"lantern", Vector2i(4, 2))
	var chances := []
	for layout: MarketLayout in [dark, lit]:
		var senses := MarketSenses.new(layout)
		for from: Vector2 in [Vector2(5.5, 4), Vector2(5.5, 5), Vector2(5.5, 0), Vector2(5.5, 9)]:
			chances.append(senses.chance_to_notice(senses.stalls[0], from))
	if chances[0] <= chances[1] or chances[0] <= chances[2] or chances[4] <= chances[0]:
		return "near, farther, behind, far; dark then lit: %s" % [chances]
	if chances[3] != 0.0 or chances[7] <= 0.0:
		return "from afar only the lit one should show: %s" % [chances]
	return ""


func test_lights_light_together_but_draw_by_the_nearest() -> String:
	var one := MarketLayout.new()
	one.place(&"lantern", Vector2i(5, 5))
	var two := MarketLayout.new()
	two.place(&"lantern", Vector2i(5, 5))
	two.place(&"lantern", Vector2i(6, 5))
	var alone := MarketSenses.new(one)
	var paired := MarketSenses.new(two)
	var at := Vector2i(5, 5)
	if paired.light_at(at) <= alone.light_at(at):
		return "a second lantern adds no light"
	return _same([alone.glow_at(at), paired.glow_at(at)], [1.0, 1.0])


func test_strollers_stay_on_a_path_that_others_leave() -> String:
	var layout := MarketLayout.new()
	for cell: Vector2i in [Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2)]:
		layout.place(&"path", cell)
	var night := _night(layout)
	var to := Vector2i(6, 2)
	var left_path := []
	for strolls: bool in [true, false]:
		var visitor := Visitor.new(1, 1, 0.0)
		visitor.pos = Vector2(2, 2)
		visitor.lane = Vector2.ZERO
		visitor.stroll_to = to
		var off := false
		for i in 100:
			if strolls:
				night._stroll(visitor)
			else:
				night._walk(visitor, Vector2(to))
			off = off or layout.ground_at(visitor.cell()) == null
			if visitor.cell() == to:
				break
		if visitor.cell() != to:
			return "never got there"
		left_path.append(off)
	return _same(left_path, [false, true])


func test_people_drift_to_the_light() -> String:
	var near_corner := [0, 0]
	for lit in 2:
		var layout := MarketLayout.new()
		if lit == 1:
			layout.place(&"lantern", Vector2i(5, 1))
			layout.place(&"lantern", Vector2i(8, 1))
		for random_seed in 4:
			var night := _night(layout, random_seed)
			while not night.is_over():
				night.step()
				for visitor in night.visitors:
					near_corner[lit] += int(visitor.pos.distance_to(Vector2(7, 1)) < 3.0)
	return "" if near_corner[1] > near_corner[0] * 1.5 else "time spent there, dark and lit: %s" % [near_corner]


# --- Choosing, queueing and buying ---

func test_visitors_differ() -> String:
	var a := Visitor.new(1, 1, 0.0)
	var b := Visitor.new(2, 2, 0.0)
	if a.hunger == b.hunger or a.taste == b.taste or a.patience == b.patience:
		return "two people are the same"
	return ""


func test_long_queues_put_people_off() -> String:
	var layout := _one_stall(&"yakitori")
	var night := _night(layout)
	var stall := night._stalls[1]
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(4, 6)
	var worth := night._worth(visitor, stall)
	for i in 8:
		stall.people.append(Visitor.new(i + 2, i, 0.0))
	var with_queue := night._worth(visitor, stall)
	visitor.patience = 0.5
	if with_queue >= worth or night._worth(visitor, stall) >= with_queue:
		return "worth %f, with a queue %f, impatient %f" % [worth, with_queue, night._worth(visitor, stall)]
	return ""


func test_queue_stands_in_line_from_the_front_and_bends_around_things() -> String:
	var layout := _one_stall(&"yakitori")
	layout.place(&"bench", Vector2i(4, 7))
	var stall := _night(layout)._stalls[1]
	# The stall is on (4, 4) and (5, 4), facing down the y axis.
	if stall.line.slice(0, 2) != [Vector2i(4, 5), Vector2i(4, 6)]:
		return "starts %s" % [stall.line]
	for i in stall.line.size():
		if not layout.is_walkable(stall.line[i]):
			return "runs through something: %s" % [stall.line]
		if i > 0 and (stall.line[i] - stall.line[i - 1]).length_squared() != 1:
			return "has a gap: %s" % [stall.line]
	if stall.line.size() != CrowdTuning.QUEUE_CELLS or stall.spot(0) != Vector2(4, 5) or stall.spot(1) != Vector2(4, 5.5):
		return "line %s, spots %s %s" % [stall.line, stall.spot(0), stall.spot(1)]
	return _same(stall.spot(500), Vector2(stall.line[-1]))


func test_first_in_the_queue_is_served_first_at_the_front() -> String:
	var layout := _one_stall(&"yakitori")
	var night := _night(layout)
	var stall := night._stalls[1]
	var first: Visitor = null
	while not night.is_over():
		night.step()
		var buyers := 0
		for visitor in night.visitors:
			if visitor.doing == Doing.BUYING:
				buyers += 1
				if visitor != stall.people[0] or visitor.pos != Vector2(stall.line[0]):
					return "served out of turn or away from the front"
		if buyers > 1:
			return "two served at once"
		if first != null and first in stall.people and stall.people[0] != first:
			return "someone pushed in"
		first = null if stall.people.is_empty() else stall.people[0]
	return "" if night.tallies[1].bought > 0 else "nobody was served"


func test_impatient_people_give_up_and_mind() -> String:
	var night := _night(_one_stall(&"goldfish"))
	var stall := night._stalls[1]
	stall.people.append(Visitor.new(1, 1, 0.0))
	var visitor := Visitor.new(2, 2, 0.0)
	visitor.pos = stall.spot(1)
	visitor.doing = Doing.QUEUEING
	visitor.item_id = 1
	stall.people.append(visitor)
	visitor.waited = CrowdTuning.QUEUE_PATIENCE * visitor.patience - CrowdTuning.STEP * 1.5
	night._queue(visitor)
	if visitor.doing != Doing.QUEUEING:
		return "gave up too soon"
	var before := visitor.mood
	night._queue(visitor)
	if visitor.doing != Doing.STROLLING or visitor in stall.people or night.tallies[1].gave_up != 1:
		return "didn't give up"
	var events := night.take_events()
	if events.size() != 1 or events[0].kind != Kind.GAVE_UP:
		return "nobody was told"
	return "" if visitor.mood <= before + CrowdTuning.MOOD_GAVE_UP else "mood only went from %f to %f" % [before, visitor.mood]


# --- What the later stalls ask of a spot ---

func test_nobody_looks_for_a_seat_with_a_snack() -> String:
	var layout := _one_stall(&"taiyaki", true)
	layout.place(&"bench", Vector2i(4, 7), Facing.UP_RIGHT)
	var night := _night(layout)
	night.play_out()
	if night.tallies[1].bought == 0:
		return "nobody bought any"
	return "" if night.seats_used == 0 and not night.gone.any(func(visitor: Visitor) -> bool: return visitor.missed_seat) else "someone did"


func test_a_gallery_is_seen_from_farther_off() -> String:
	var chances: Array[float] = []
	for type: StringName in [&"goldfish", &"shooting"]:
		var senses := MarketSenses.new(_one_stall(type))
		chances.append(senses.chance_to_notice(senses.stalls[0], Vector2(4.5, 4 + CrowdTuning.SIGHT_DARK + CrowdTuning.SIGHT_LIT * senses.stalls[0].brightness)))
	return "" if chances[0] < 0.0001 and chances[1] > 0.01 else "where goldfish can just not be seen: %s" % [chances]


func test_a_straight_queue_takes_the_roomier_side_and_nobody_joins_a_full_one() -> String:
	var layout := _one_stall(&"shooting")
	layout.place(&"bench", Vector2i(4, 6))
	layout.place(&"bench", Vector2i(5, 8))
	var night := _night(layout)
	var stall := night._stalls[1]
	if stall.line != [Vector2i(5, 5), Vector2i(5, 6), Vector2i(5, 7)] or stall.places != 3:
		return "%d places in %s" % [stall.places, stall.line]
	var visitor := Visitor.new(9, 9, 0.0)
	visitor.pos = Vector2(5, 7)
	visitor.fun = 1.0
	visitor.patience = 100.0
	visitor.taste[&"shooting"] = 1.0
	for i in 3:
		if night._worth(visitor, stall) <= CrowdTuning.WORTH_IT:
			return "%d in the queue already put them off" % i
		stall.people.append(Visitor.new(i + 1, i + 1, 0.0))
	return "" if night._worth(visitor, stall) == 0.0 else "they would join a full queue"


func test_toys_only_sell_to_those_who_have_had_a_good_time() -> String:
	var alone := _night(_one_stall(&"toys", true))
	alone.play_out()
	if alone.tallies[1].noticed == 0 or alone.tallies[1].bought != 0:
		return "with nothing else there: noticed by %d, %d sold" % [alone.tallies[1].noticed, alone.tallies[1].bought]
	var layout := _one_stall(&"toys", true)
	layout.place(&"goldfish", Vector2i(7, 4), Facing.DOWN_LEFT)
	var night := _night(layout)
	night.play_out()
	return "" if night.tallies[1].bought > 5 else "only %d sold beside a goldfish stall" % night.tallies[1].bought


func test_people_on_their_way_home_still_stop_for_toys_only() -> String:
	for type: StringName in [&"toys", &"goldfish"]:
		for happy: bool in [true, false]:
			var night := _night(_one_stall(type, true))
			var visitor := Visitor.new(1, 1, 0.0)
			visitor.pos = Vector2(4, 7)
			visitor.fun = 1.0
			visitor.fancy = 1.0
			visitor.has_bought = happy
			visitor.known[1] = true
			visitor.doing = Doing.LEAVING
			for i in MarketNight.STEPS_TO_LOOK:
				night._steps += 1
				night._act(visitor)
			if (visitor.doing == Doing.GOING_TO_STALL) != (type == &"toys" and happy):
				return "%s, %s bought something: they are %s" % [type, "having" if happy else "not having", Doing.keys()[visitor.doing]]
	return ""


func test_ice_is_wanted_late_and_not_thought_of_again_by_those_who_came_too_early() -> String:
	var night := _night(_one_stall(&"ice"))
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(4, 6)
	visitor.heat = 1.0
	visitor.hunger = 1.0
	visitor.taste[&"ice"] = 1.0
	visitor.known[1] = true
	night._time = 10.0
	night._choose_stall(visitor)
	if visitor.doing != Doing.STROLLING or night.tallies[1].people_too_early() != 1:
		return "after 10 s they are %s, and %d came too early" % [Doing.keys()[visitor.doing], night.tallies[1].people_too_early()]
	night._time = 60.0
	night._choose_stall(visitor)
	if visitor.doing != Doing.STROLLING:
		return "they turned back for it"
	visitor.put_off.clear()
	night._choose_stall(visitor)
	if visitor.doing != Doing.GOING_TO_STALL:
		return "after a minute they don't want any"
	visitor.doing = Doing.BUYING
	night._sell(visitor)
	if visitor.hunger != 1.0 or visitor.warmth(60.0, 50.0) != 0.0 or visitor.food != &"ice":
		return "it should cool them off and leave them hungry"
	# They want some again later, but that is no longer about coming too early.
	visitor.doing = Doing.STROLLING
	night.tallies[1]._queued_by.clear()
	night.tallies[1]._too_early.clear()
	night._time = 75.0
	night._choose_stall(visitor)
	return "" if night.tallies[1].people_too_early() == 0 else "someone who just had some is said to have come too early"


func test_nobody_smells_ice() -> String:
	var senses := MarketSenses.new(_one_stall(&"ice"))
	return "" if senses.smell_at(Vector2i(4, 6)) == 0.0 and not senses.stalls[0].smells else "it smells"


func test_people_walk_on_from_plants_in_a_crowd_but_not_from_their_queue() -> String:
	var night := _night(_one_stall(&"plants"))
	var stall := night._stalls[1]
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(4, 6)
	visitor.patience = 1.0
	visitor.fancy = 1.0
	visitor.has_bought = true
	visitor.taste[&"plants"] = 1.4
	visitor.known[1] = true
	night.visitors.append(visitor)
	var limit := int(stall.type.calm_up_to)
	for i in limit + 1:
		var other := Visitor.new(i + 2, i + 2, 0.0)
		other.pos = Vector2(5, 7) if i < limit else Vector2(5, 11)
		night.visitors.append(other)
	if night._is_too_crowded(visitor, stall):
		return "%d others are too many, or someone far off or they themselves are counted" % limit
	night.visitors[-1].pos = Vector2(5, 7)
	night._steps += 1
	night._choose_stall(visitor)
	if visitor.doing != Doing.STROLLING or night.tallies[1].people_put_off_by_crowd() != 1:
		return "with one more they are %s" % Doing.keys()[visitor.doing]
	visitor.put_off.clear()
	stall.people.append(night.visitors[-1])
	night._choose_stall(visitor)
	return "" if visitor.doing == Doing.GOING_TO_STALL else "one of them in the queue still counts as in the way"


func test_what_is_around_a_stall_follows_changes_to_the_lot() -> String:
	var layout := _one_stall(&"plants")
	var night := _night(layout)
	for change: Callable in [func() -> void: layout.grow(Vector2i(16, 12)), func() -> void: layout.move(1, Vector2i(8, 8), Facing.UP_LEFT)]:
		change.call()
		night.step()
		var fresh := AttendedItem.new(layout.find(1))
		fresh.find_around(layout)
		if night._stalls[1].around != fresh.around:
			return "on %s, with the stall at %s, it is %s" % [layout.size, layout.find(1).cell, night._stalls[1].around]
	return ""


func test_a_new_stall_in_the_catalogue_changes_nobody() -> String:
	var before := Visitor.new(1, 77, 0.0)
	var all := Catalogue.all()
	Catalogue._all = all.filter(func(type: ItemType) -> bool: return type.id != &"taiyaki")
	var after := Visitor.new(1, 77, 0.0)
	Catalogue._all = all
	before.taste.erase(&"taiyaki")
	return "" if before.taste == after.taste and before.fancy == after.fancy and before.rng.state == after.rng.state else "they are someone else"


func test_a_stall_shows_from_the_front_only() -> String:
	var layout := MarketLayout.new()
	layout.place(&"goldfish", Vector2i(5, 5), Facing.DOWN_LEFT)
	var senses := MarketSenses.new(layout)
	var chances := []
	for from: Vector2 in [Vector2(5.5, 7), Vector2(7.5, 5), Vector2(5.5, 3)]:
		chances.append(senses.chance_to_notice(senses.stalls[0], from))
	if is_equal_approx(chances[1], chances[2]) and chances[1] > 0.0 and chances[1] < chances[0] * 0.3:
		return ""
	return "in front, beside, behind: %s" % [chances]


func test_waiting_long_in_a_queue_lowers_the_mood() -> String:
	var night := _night(_one_stall(&"goldfish", true))
	var before: Dictionary[int, float] = {}
	var dropped := false
	while not night.is_over():
		night.step()
		for visitor in night.visitors:
			if visitor.doing == Doing.QUEUEING and before.has(visitor.id) and visitor.waited > 0.0:
				var change := visitor.mood - before[visitor.id]
				if visitor.waited < CrowdTuning.WAIT_FREELY and change != 0.0:
					return "minded after only %.1f s" % visitor.waited
				dropped = dropped or change < 0.0
			before[visitor.id] = visitor.mood
	return "" if dropped else "nobody minded waiting"


func test_people_turn_away_when_the_queue_grew_on_their_way() -> String:
	var night := _night(_one_stall(&"yakitori"))
	var stall := night._stalls[1]
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.known[1] = true
	visitor.doing = Doing.GOING_TO_STALL
	visitor.item_id = 1
	for i in 20:
		stall.people.append(Visitor.new(i + 2, i, 0.0))
	visitor.pos = stall.spot(20)
	night._act(visitor)
	if visitor.doing != Doing.STROLLING or visitor in stall.people or night.tallies[1].queued != 0:
		return "joined a hopeless queue"
	night._choose_stall(visitor)
	return _same(visitor.doing, Doing.STROLLING)


func test_a_buyer_walks_to_the_new_front_when_theirs_is_blocked() -> String:
	var layout := _one_stall(&"yakitori", true)
	var night := _night(layout)
	var buyer: Visitor = null
	while buyer == null and night.is_open():
		night.step()
		for visitor in night.visitors:
			if visitor.doing == Doing.BUYING:
				buyer = visitor
	if buyer == null:
		return "nobody bought anything"
	layout.place(&"lantern", Vector2i(4, 5))
	while night.is_open() and buyer in night._stalls[1].people:
		night.step()
		if buyer.doing == Doing.BUYING and buyer.pos != Vector2(5, 5):
			return "served at %s" % buyer.pos
	return _same(buyer.has_bought, true)


# --- Benches ---

func test_finding_no_seat_lowers_the_mood() -> String:
	# One bench, taken by two others.
	var layout := _one_stall(&"yakitori")
	layout.place(&"bench", Vector2i(7, 6), Facing.UP_LEFT)
	var night := _night(layout)
	for i in 2:
		night._benches[2].people.append(Visitor.new(i + 2, i, 0.0))
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(4, 5)
	var before := visitor.mood
	night._look_for_seat(visitor)
	var events := night.take_events()
	if events.size() != 1 or events[0].kind != Kind.NO_SEAT:
		return "found a seat on a full bench"
	return "" if visitor.mood < before else "didn't mind"


func test_fewer_people_use_a_bench_the_farther_it_is() -> String:
	# The same 200 people each time, so luck doesn't come into it.
	var last := 200
	for x in range(6, 12):
		var layout := _one_stall(&"yakitori")
		layout.place(&"bench", Vector2i(x, 6), Facing.UP_LEFT)
		var went := 200 - _choices_of_seat(layout).count(Visitor.NOWHERE)
		if went >= last or went < last - 200 * 0.4:
			return "at x %d %d of 200 went, one cell nearer %d" % [x, went, last]
		last = went
	# And in whole nights, with everything that can happen on the way.
	var near := _seats_used(Vector2i(5, 5), Facing.UP_LEFT)
	var far := _seats_used(Vector2i(10, 5), Facing.UP_LEFT)
	var across := _seats_used(Vector2i(11, 11), Facing.UP_LEFT)
	return "" if far < near * 0.5 and across < near * 0.2 else "near %.1f sat down, far %.1f, right across the lot %.1f" % [near, far, across]


func test_a_bench_near_food_is_used_whichever_way_it_faces() -> String:
	var went: Array[int] = []
	var used: Array[float] = []
	for facing in 4:
		var layout := _one_stall(&"yakitori")
		layout.place(&"bench", Vector2i(7, 6), facing)
		went.append(200 - _choices_of_seat(layout).count(Visitor.NOWHERE))
		used.append(_seats_used(Vector2i(6, 5), facing))
	return "" if went.min() > went.max() * 0.4 and used.min() > used.max() * 0.4 else "by facing, %s of 200 went, and %s a night" % [went, used]


func test_not_fancying_the_walk_counts_once_as_no_seat() -> String:
	var layout := _one_stall(&"yakitori")
	layout.place(&"bench", Vector2i(9, 10), Facing.UP_RIGHT)
	var night := _night(layout)
	var went := 0
	for i in 200:
		var visitor := Visitor.new(i + 1, i, 0.0)
		visitor.pos = Vector2(4, 5)
		var before := visitor.mood
		night._look_for_seat(visitor)
		var events := night.take_events()
		if visitor.doing == Doing.GOING_TO_SEAT:
			went += 1
			if not events.is_empty() or visitor.mood != before:
				return "minded although they found a seat"
			night._let_go(visitor)
		elif events.size() != 1 or events[0].kind != Kind.NO_SEAT:
			return "%d events for one person" % events.size()
		elif not is_equal_approx(visitor.mood, before + CrowdTuning.MOOD_NO_SEAT):
			return "mood went from %f to %f" % [before, visitor.mood]
	return "" if went > 0 and went < 100 else "%d of 200 went" % went


func test_only_the_nearest_free_bench_is_weighed_up() -> String:
	var layout := _one_stall(&"yakitori")
	var nearest := layout.place(&"bench", Vector2i(9, 9), Facing.UP_LEFT)
	var alone := _choices_of_seat(layout)
	# On both sides of it in order of building, so that order can't decide.
	layout.remove(nearest)
	for cell: Vector2i in [Vector2i(10, 11), Vector2i(9, 9), Vector2i(11, 10)]:
		layout.place(&"bench", cell, Facing.UP_LEFT)
	var among_others := _choices_of_seat(layout)
	if alone.count(Vector2i(9, 9)) == 0 or alone.count(Vector2i(9, 9)) == alone.size():
		return "too near or too far to tell"
	return "" if among_others == alone else "benches farther off changed who sits where"


func test_noticing_something_never_makes_people_bored_sooner() -> String:
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.bored_at += CrowdTuning.EAT_FOR
	var before := visitor.bored_at
	visitor.stay_interested(1.0)
	return "" if visitor.bored_at >= before else "bored %.1f s sooner" % (before - visitor.bored_at)


func test_people_eat_on_benches_and_never_more_than_two() -> String:
	var layout := _one_stall(&"yakitori", true)
	var bench := layout.place(&"bench", Vector2i(7, 6), Facing.UP_LEFT)
	var night := _night(layout)
	var missed := 0
	while not night.is_over():
		night.step()
		var sitting := 0
		for visitor in night.visitors:
			if visitor.doing == Doing.SITTING:
				sitting += 1
				if visitor.item_id != bench or visitor.pos != Vector2(6, 6) or (visitor.food != &"yakitori" and not visitor.resting):
					return "sitting at %s with '%s'" % [visitor.pos, visitor.food]
		if sitting > CrowdTuning.SEATS_PER_BENCH:
			return "%d on one bench" % sitting
		for event in night.take_events():
			missed += int(event.kind == Kind.NO_SEAT)
	return "" if night.seats_used > 5 and missed > 0 else "%d sat, %d found no seat" % [night.seats_used, missed]


func test_people_on_their_feet_for_long_rest_on_an_empty_bench_nearby() -> String:
	for case: Array in [[0.0, 3, 0, true], [1.0, 3, 0, false], [0.0, 9, 0, false], [0.0, 3, 1, false]]:
		var layout := MarketLayout.new()
		layout.place(&"bench", Vector2i(case[1], 2), Facing.DOWN_LEFT)
		var night := _night(layout)
		for i in case[2]:
			night._benches.values()[0].people.append(Visitor.new(9, 9, 0.0))
		var visitor := Visitor.new(1, 1, 0.0)
		visitor.pos = Vector2(2, 3)
		visitor.stroll_to = Vector2i(2, 3)
		visitor.tired_at = case[0]
		visitor.lane = Vector2.ZERO
		night._stroll(visitor)
		if visitor.resting != case[3]:
			return "tired at %s, bench at x %d with %d on it: resting is %s" % [case[0], case[1], case[2], visitor.resting]
	return ""


func test_a_rest_lifts_the_mood_a_little_and_takes_no_food() -> String:
	var layout := MarketLayout.new()
	layout.place(&"bench", Vector2i(3, 2), Facing.DOWN_LEFT)
	var night := _night(layout)
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(3, 4)
	visitor.tired_at = 0.0
	night.visitors.append(visitor)
	night._rest_nearby(visitor)
	var before := visitor.mood
	for i in 100:
		night._act(visitor)
		night._steps += 1
		night._time += CrowdTuning.STEP
		if visitor.doing == Doing.STROLLING:
			break
	if night.rests != 1 or night.seats_used != 0 or visitor.has_sat or visitor.resting or visitor.tired_at <= night.time():
		return "%d rests, %d meals, still resting %s" % [night.rests, night.seats_used, visitor.resting]
	return _same(visitor.mood, before + CrowdTuning.MOOD_RESTED)


func test_a_rest_is_on_the_nearest_bench() -> String:
	var layout := MarketLayout.new()
	layout.place(&"bench", Vector2i(6, 2), Facing.DOWN_LEFT)
	var near := layout.place(&"bench", Vector2i(4, 2), Facing.DOWN_LEFT)
	layout.place(&"bench", Vector2i(2, 2), Facing.DOWN_LEFT)
	var night := _night(layout)
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(4, 4)
	night._rest_nearby(visitor)
	return _same(visitor.item_id, near)


# --- Walking ---

func test_routes_go_around_things_and_prefer_paths() -> String:
	var layout := MarketLayout.new()
	for y in range(1, 12):
		layout.place(&"lantern", Vector2i(5, y))
	var cells := _route(layout, Vector2i(3, 5), Vector2i(7, 5))
	if not Vector2i(5, 0) in cells:
		return "the only gap is at the top, but went %s" % [cells]
	var paved := MarketLayout.new()
	for x in range(2, 9):
		paved.place(&"path", Vector2i(x, 4))
	cells = _route(paved, Vector2i(2, 5), Vector2i(8, 5))
	return "" if Vector2i(5, 4) in cells else "didn't take the path: %s" % [cells]


func test_routes_do_not_cut_corners() -> String:
	var layout := MarketLayout.new()
	layout.place(&"lantern", Vector2i(5, 5))
	return _same(_route(layout, Vector2i(4, 5), Vector2i(5, 4)), [Vector2i(4, 5), Vector2i(4, 4), Vector2i(5, 4)])


## Ways that are kept through changes have to stay as short as new ones.
func test_ways_kept_through_changes_are_as_short_as_new_ones() -> String:
	for size: Vector2i in [Land.SMALLEST, Land.LARGEST]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var most_items := size.x * size.y / 4
		var layout := MarketLayout.new(size)
		for i in most_items:
			_change_something(layout, rng, most_items)
		var kept := WalkMap.new(layout)
		var kept_stroll := WalkMap.new(layout, CrowdTuning.STROLL_OFF_PATH, kept)
		for change in 25:
			for i in rng.randi_range(1, 3):
				_change_something(layout, rng, most_items)
			kept.take_in(layout)
			kept_stroll.take_in(layout, kept)
			# As if there were time for everything.
			kept._work_left = 1 << 40
			kept_stroll._work_left = 1 << 40
			var fresh := WalkMap.new(layout)
			var fresh_stroll := WalkMap.new(layout, CrowdTuning.STROLL_OFF_PATH, fresh)
			# Not every time the same ones, so that some have missed several changes.
			for i in 2:
				var to := Vector2i(rng.randi_range(0, 3), rng.randi_range(0, 3))
				for maps: Array[WalkMap] in [[kept, fresh] as Array[WalkMap], [kept_stroll, fresh_stroll] as Array[WalkMap]]:
					var problem := _compare_ways(maps[0], maps[1], to)
					if problem != "":
						return "on %d×%d after %d changes, to %s: %s" % [size.x, size.y, change + 1, to, problem]
	return ""


func _compare_ways(kept: WalkMap, fresh: WalkMap, to: Vector2i) -> String:
	if kept._region != fresh._region or kept._neighbours != fresh._neighbours or kept._costs != fresh._costs:
		return "the maps differ"
	for ways: Array[WalkMap.Route] in [
			[kept.route_to(to), fresh.route_to(to)] as Array[WalkMap.Route],
			[kept.way_out(MarketLayout.GATE[0]), fresh.way_out(MarketLayout.GATE[0])] as Array[WalkMap.Route]]:
		var next := ways[0].next
		var distance := ways[0].distance
		var shortest := ways[1].distance
		for i in next.size():
			if absf(distance[i] - shortest[i]) > 0.001:
				return "it is %f from %s, not %f" % [distance[i], kept._cell(i), shortest[i]]
			if next[i] != -1 and next[i] != i and (distance[next[i]] >= distance[i] or not next[i] in kept._neighbours[i]):
				return "it leads the wrong way from %s" % kept._cell(i)
	return ""


## With more to do than fits in a step, some go on along the old way for now. That must
## never lead into something, and nobody may be left with an old way for good.
func test_old_ways_are_used_only_for_a_moment() -> String:
	var layout := MarketLayout.new(Land.LARGEST)
	var map := WalkMap.new(layout)
	var from := Vector2i(1, 10)
	for x in 20:
		for y: int in [3, 10, 16]:
			map.route_to(Vector2i(x, y))
	for y in range(1, 20):
		layout.place(&"lantern", Vector2i(8, y))
	map.take_in(layout)
	var steps := 0
	var old := 1
	while old > 0:
		old = 0
		steps += 1
		map.start_step()
		for x in range(9, 20):
			for y: int in [3, 10, 16]:
				var to := Vector2i(x, y)
				old += int(map.route_to(to, from)._changes != map._touched.size())
		if steps > 15:
			return "%d ways are still old after %d steps" % [old, steps]
	if steps == 1:
		return "there was time for everything at once"
	# Only now, as this brings a way up to date whether or not there is time.
	layout.place(&"lantern", Vector2i(8, 0))
	layout.remove(layout.standing_at(Vector2i(8, 10)).id)
	map.take_in(layout)
	map._work_left = 0
	for x in range(9, 20):
		var next := map.next_on(map.route_to(Vector2i(x, 3), Vector2i(7, 0)), Vector2i(7, 0))
		if not map.is_step(Vector2i(7, 0), next):
			return "the old way leads straight into a lantern"
	return ""


# --- Closing time ---

## Whoever is eating on a bench at closing finishes first, and in the end events and
## tallies agree. Looked at together, as it takes many whole nights.
func test_people_go_home_one_by_one_and_everything_adds_up() -> String:
	# Someone who finishes eating may happen to leave along with others, so one
	# night in twelve may have a few more at once.
	var bunched := 0
	var ate := 0
	for random_seed in 12:
		var night := _night(_market(), random_seed)
		while night.time() < CrowdTuning.HEAD_HOME[0]:
			night.step()
		var before := night.visitors.size()
		# Stop just short of closing, or whoever turns right then isn't counted.
		while night.time() < CrowdTuning.OPEN_FOR - 1.5 * CrowdTuning.STEP:
			night.step()
		var at_closing := night.visitors.size()
		if at_closing < 5 or at_closing > before * 0.75:
			return "seed %d: %d of %d were left at closing" % [random_seed, at_closing, before]
		var staying := night.visitors.filter(func(visitor: Visitor) -> bool: return visitor.doing != Doing.LEAVING)
		var turned: Array[float] = []
		var eating: Dictionary[Visitor, float] = {}
		while not night.is_over():
			night.step()
			if not night.is_open() and night.time() < CrowdTuning.OPEN_FOR + 0.9 * CrowdTuning.STEP:
				for visitor in night.visitors:
					if visitor.doing == Doing.SITTING and not visitor.resting:
						eating[visitor] = visitor.busy_until
			for visitor: Visitor in eating.keys():
				if visitor.doing != Doing.SITTING:
					if night.time() < eating[visitor]:
						return "seed %d: got up at %.1f s, not %.1f" % [random_seed, night.time(), eating[visitor]]
					ate += 1
					eating.erase(visitor)
			for visitor: Visitor in staying.duplicate():
				if visitor.doing == Doing.LEAVING:
					turned.append(night.time())
					staying.erase(visitor)
		var most := 0
		for from in turned:
			most = maxi(most, turned.filter(func(at: float) -> bool: return at >= from and at < from + 0.99).size())
		if most > at_closing / 3.0:
			return "seed %d: %d of %d turned for home within a second" % [random_seed, most, at_closing]
		bunched += int(most > at_closing / 4.0)
		var disagreement := _events_and_tallies_agree(night)
		if disagreement != "":
			return "seed %d: %s" % [random_seed, disagreement]
	if ate == 0:
		return "nobody was eating at closing"
	return "" if bunched <= 1 else "more than a quarter turned for home within a second in %d nights" % bunched


## Nor does anyone who is still served then look for a seat.
func test_closing_ends_queues_without_hard_feelings() -> String:
	var went_home := 0
	var served := 0
	for random_seed in 8:
		var night := _night(_one_stall(&"ramen", true), random_seed)
		while night.time() < CrowdTuning.OPEN_FOR - 1.0:
			night.step()
		_send_to_queue(night, 12)
		while night.is_open():
			night.step()
		var tally := night.tallies[1]
		var queued := tally.queued
		var bought := tally.bought
		night.take_events()
		while not night.is_over():
			var waiting := night.visitors.filter(func(visitor: Visitor) -> bool: return visitor.doing == Doing.QUEUEING)
			var moods := waiting.map(func(visitor: Visitor) -> float: return visitor.mood)
			night.step()
			for i in waiting.size():
				if waiting[i].doing == Doing.LEAVING and waiting[i].mood < moods[i]:
					return "seed %d: someone minded that it closed" % random_seed
		if night.take_events().any(func(event: CrowdEvent) -> bool: return event.kind == Kind.NO_SEAT):
			return "seed %d: someone looked for a seat after closing" % random_seed
		if tally.queued != queued:
			return "seed %d: someone joined the queue after closing" % random_seed
		if tally.turned_away != 0:
			return "seed %d: %d were turned away" % [random_seed, tally.turned_away]
		if night.time() > CrowdTuning.OPEN_FOR + 26.0:
			return "seed %d: still there at %.1f s" % [random_seed, night.time()]
		went_home += tally.went_home
		served += tally.bought - bought
	return "" if went_home > 0 and served > 0 else "%d went home and %d were served" % [went_home, served]


func test_food_carried_to_a_bench_at_closing_is_only_finished() -> String:
	var layout := _one_stall(&"yakitori", true)
	var bench := layout.place(&"bench", Vector2i(7, 6), Facing.UP_LEFT)
	var night := _night(layout)
	var visitor := _stroller_at_closing(night, Vector2(5, 6))
	if visitor == null:
		return "nobody was strolling"
	visitor.doing = Doing.GOING_TO_SEAT
	visitor.item_id = bench
	visitor.food = &"yakitori"
	visitor.food_until = CrowdTuning.OPEN_FOR + 6.0
	night._benches[bench].people.append(visitor)
	while visitor.doing == Doing.GOING_TO_SEAT:
		night.step()
	if visitor.doing != Doing.SITTING:
		return "they didn't sit down"
	return _same(visitor.busy_until, CrowdTuning.OPEN_FOR + 6.0)


func test_people_far_from_the_gate_start_for_home_in_time() -> String:
	var night := _night(_market())
	var visitor := _stroller_at_closing(night, Vector2(11, 11))
	if visitor == null:
		return "nobody was strolling"
	visitor.speed = CrowdTuning.SPEED[0]
	visitor.home_by = CrowdTuning.HEAD_HOME[1]
	visitor.busy_until = INF # So that they stay where they are.
	while visitor in night.visitors:
		night.step()
	return "" if night.time() < CrowdTuning.GONE_BY + 1.0 else "gone at %.1f s" % night.time()


func test_people_walled_in_at_closing_are_gone_soon() -> String:
	for random_seed in 6:
		var layout := _market()
		var night := _night(layout, random_seed)
		while night.time() < CrowdTuning.OPEN_FOR - 1.0:
			night.step()
		for y in 12:
			for x in [1, 2]:
				layout.place(&"lantern", Vector2i(x, y))
		night.play_out()
		if night.time() > CrowdTuning.OPEN_FOR + 26.0:
			return "seed %d: still there at %.1f s" % [random_seed, night.time()]
	return ""


# --- Changes during the night ---

func test_removing_a_stall_ends_its_queue_but_keeps_its_tally() -> String:
	var layout := _one_stall(&"yakitori", true)
	var night := _night(layout)
	if not _run_until_queue(night, 3):
		return "no queue formed"
	var queueing := night._stalls[1].people.size()
	layout.remove(1)
	night.step()
	for visitor in night.visitors:
		if visitor.item_id == 1 or visitor.known.has(1):
			return "someone still thinks it is there"
	var tally := night.tallies[1]
	if tally.turned_away != queueing or tally.queued != tally.bought + tally.gave_up + tally.turned_away + tally.went_home:
		return "%d were queueing, %d turned away" % [queueing, tally.turned_away]
	night.play_out()
	return _same(night.tallies[1].type.id, &"yakitori")


func test_a_moved_stall_has_to_be_noticed_again() -> String:
	var layout := _one_stall(&"yakitori", true)
	var night := _night(layout)
	if not _run_until_queue(night, 2):
		return "no queue formed"
	var noticed := night.tallies[1].noticed
	night.take_events()
	layout.move(1, Vector2i(9, 0), Facing.DOWN_LEFT)
	night.step()
	var noticed_anew: Array[int] = []
	for event in night.take_events():
		if event.kind == Kind.NOTICED:
			noticed_anew.append(event.visitor_id)
	for visitor in night.visitors:
		if visitor.known.has(1) and not visitor.id in noticed_anew:
			return "someone knows where it went without noticing it"
		if visitor.doing == Doing.QUEUEING or visitor.doing == Doing.BUYING:
			return "still queueing"
	night.play_out()
	var tally := night.tallies[1]
	return "" if tally.noticed >= noticed and tally.noticed <= night.arrived else "%d noticed" % tally.noticed


func test_blocking_the_front_ends_the_queue() -> String:
	var layout := _one_stall(&"yakitori", true)
	var night := _night(layout)
	if not _run_until_queue(night, 2):
		return "no queue formed"
	layout.place(&"lantern", Vector2i(4, 5))
	night.step()
	if night._stalls[1].people.is_empty():
		return "one free front cell is enough"
	layout.place(&"lantern", Vector2i(5, 5))
	night.step()
	if not night._stalls[1].people.is_empty():
		return "queueing at a stall with no way in"
	var bought := night.tallies[1].bought
	night.play_out()
	return _same(night.tallies[1].bought, bought)


func test_a_new_stall_finds_customers() -> String:
	var layout := MarketLayout.new()
	var night := _night(layout)
	while night.time() < 60.0:
		night.step()
	var id := layout.place(&"ramen", Vector2i(3, 4), Facing.DOWN_LEFT)
	night.play_out()
	return "" if night.tallies[id].bought > 0 else "nobody came"


func test_someone_built_over_is_put_beside_it() -> String:
	var layout := MarketLayout.new()
	var night := _night(layout)
	var built := 0
	while not night.is_over():
		night.step()
		for visitor in night.visitors:
			var cell := visitor.cell()
			# Away from the gate, or the first few would wall it off.
			if built < 5 and cell.x > 2 and layout.place(&"lantern", cell) != 0:
				built += 1
				night.step()
				if visitor.cell() == cell or visitor.pos.distance_to(Vector2(cell)) > 1.6:
					return "built on %s, now at %s" % [cell, visitor.pos]
				break
	return _same(built, 5)


func test_people_walled_in_still_get_out() -> String:
	var layout := MarketLayout.new()
	var night := _night(layout)
	while night.time() < 90.0:
		night.step()
	# Two rows deep, so that slipping through takes more than a step.
	for y in 12:
		for x in [1, 2]:
			layout.place(&"lantern", Vector2i(x, y))
	var inside := 0
	var squeezed := false
	for visitor in night.visitors:
		inside += int(visitor.pos.x > 2.5)
	while not night.is_over() and night.time() < CrowdTuning.OPEN_FOR + 60.0:
		night.step()
		for visitor in night.visitors:
			squeezed = squeezed or visitor.squeezing
	if inside == 0 or not squeezed:
		return "nobody was walled in"
	return "" if night.is_over() else "%d never got out" % night.visitors.size()


## Changes the layout at random all through many nights, right to the end.
func test_random_changes_never_leave_anyone_stuck() -> String:
	return random_changes(5)


func test_nor_on_the_largest_lot() -> String:
	return random_changes(1, 0, Land.LARGEST)


## Also run over many more nights by tools/fiddle-nights.sh.
func random_changes(nights: int, first_seed := 0, size := Land.SMALLEST) -> String:
	var changes := 0
	for random_seed in range(first_seed, first_seed + nights):
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + random_seed
		# From a few big changes to constant fiddling, on open and packed lots.
		var chance := rng.randf_range(0.01, 0.15)
		# As dense on a larger lot, and with as many people as it can have.
		var most_items := rng.randi_range(15, 90) * size.x * size.y / (Land.SMALLEST.x * Land.SMALLEST.y)
		var layout := MarketLayout.new(size)
		for i in most_items:
			_change_something(layout, rng, most_items)
		var night := _night(layout, random_seed, Land.most_visitors(size) - WordOfMouth.USUAL if size != Land.SMALLEST else 0)
		var still: Dictionary[int, int] = {}
		# People on a stroll stop longest beside a lantern, where the glow is 0.75.
		var longest_stop := CrowdTuning.PAUSE[1] * (1.0 + CrowdTuning.LINGER_IN_LIGHT * 0.75) + 1.0
		# Right after that they may find flowers, a tub and chimes at the same spot.
		longest_stop += CrowdTuning.STOP_TO_LOOK + CrowdTuning.COOL_OFF_FOR + CrowdTuning.LISTEN_FOR
		var before: Dictionary[int, Vector2] = {}
		while not night.is_over():
			var changed := rng.randf() < chance
			if changed:
				changes += 1
				_change_something(layout, rng, most_items)
			night.step()
			var where := "seed %d at %.1f s: " % [random_seed, night.time()]
			if night.time() > CrowdTuning.OPEN_FOR + 60.0:
				return where + "%d are still there" % night.visitors.size()
			var wrong_place := _problem_with_places(night)
			if wrong_place != "":
				return where + wrong_place
			for visitor in night.visitors:
				var problem := _problem_with(visitor, layout, night)
				if problem != "":
					return where + problem
				var last: Vector2 = before.get(visitor.id, visitor.pos)
				if not changed and visitor.pos.distance_to(last) > visitor.speed * CrowdTuning.STEP + 0.001:
					return where + "someone jumped from %s to %s" % [last, visitor.pos]
				if not changed and not visitor.squeezing and not layout.is_walkable(Vector2i(((visitor.pos + last) / 2.0).round())):
					return where + "someone cut through something near %s" % visitor.pos
				var waits := visitor.doing in [Doing.QUEUEING, Doing.BUYING, Doing.SITTING]
				still[visitor.id] = 0 if waits or visitor.pos != last else still.get(visitor.id, 0) + 1
				if still[visitor.id] * CrowdTuning.STEP > longest_stop:
					return where + "someone stood still at %s, doing %d" % [visitor.pos, visitor.doing]
				before[visitor.id] = visitor.pos
		for tally: StallTally in night.tallies.values():
			if tally.queued != tally.bought + tally.gave_up + tally.turned_away + tally.went_home or tally.noticed > night.arrived:
				return "seed %d: the tally of a %s doesn't add up" % [random_seed, tally.type.name]
	# A single quiet night being replayed is fine; a whole run of them proves little.
	return "" if nights < 5 or changes > nights * 20 else "only %d changes" % changes


# --- Helpers ---

## After a whole night in which nobody took the events.
func _events_and_tallies_agree(night: MarketNight) -> String:
	var counts: Dictionary[Vector2i, int] = {}
	for event in night.take_events():
		var key := Vector2i(event.kind, event.item_id)
		counts[key] = counts.get(key, 0) + 1
	var takings := 0
	for id in night.tallies:
		var tally := night.tallies[id]
		takings += tally.takings
		if tally.bought == 0:
			return "nobody bought from %s" % tally.type.name
		if tally.queued != tally.bought + tally.gave_up + tally.turned_away + tally.went_home:
			return "%s: those who queued don't add up" % tally.type.name
		if tally.takings != tally.bought * tally.type.sells_at:
			return "%s: takings are wrong" % tally.type.name
		var reported := [counts.get(Vector2i(Kind.NOTICED, id), 0), counts.get(Vector2i(Kind.BOUGHT, id), 0), counts.get(Vector2i(Kind.GAVE_UP, id), 0)]
		if reported != [tally.noticed, tally.bought, tally.gave_up]:
			return "%s: events say %s" % [tally.type.name, reported]
	if night.takings() != takings or night.seats_used == 0 or not counts.has(Vector2i(Kind.HAPPY, 0)):
		return "totals: takings %d, seats %d, events %s" % [night.takings(), night.seats_used, counts]
	if not night.take_events().is_empty():
		return "events were handed out twice"
	return ""


func _night(layout: MarketLayout, random_seed := 1, extra := 0) -> MarketNight:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	return MarketNight.new(layout, rng, extra)


func _one_stall(type_id: StringName, lit := false) -> MarketLayout:
	var layout := MarketLayout.new()
	layout.place(type_id, Vector2i(4, 4), Facing.DOWN_LEFT)
	if lit:
		layout.place(&"lantern", Vector2i(3, 4))
	return layout


## The bench that each of 200 people at the stall's front picks, or NOWHERE.
func _choices_of_seat(layout: MarketLayout) -> Array[Vector2i]:
	var night := _night(layout)
	var choices: Array[Vector2i] = []
	for i in 200:
		var visitor := Visitor.new(i + 1, i, 0.0)
		visitor.pos = Vector2(4, 5)
		night._look_for_seat(visitor)
		if visitor.doing == Doing.GOING_TO_SEAT:
			choices.append(night._benches[visitor.item_id].cell)
			night._let_go(visitor)
		else:
			choices.append(Visitor.NOWHERE)
	return choices


## How many sit down in an average night, with one bench and one stall whose
## customers stand at (3, 4).
func _seats_used(bench: Vector2i, facing: int, nights := 3) -> float:
	var layout := MarketLayout.new()
	layout.place(&"yakitori", Vector2i(3, 3), Facing.DOWN_LEFT)
	layout.place(&"bench", bench, facing)
	var total := 0
	for random_seed in nights:
		var night := _night(layout, random_seed)
		night.play_out()
		total += night.seats_used
	return total / float(nights)


func _market() -> MarketLayout:
	var layout := MarketLayout.new()
	for x in 9:
		layout.place(&"path", Vector2i(x, 5))
	layout.place(&"yakitori", Vector2i(3, 3), Facing.DOWN_LEFT)
	layout.place(&"ramen", Vector2i(6, 3), Facing.DOWN_LEFT)
	layout.place(&"goldfish", Vector2i(6, 8), Facing.UP_RIGHT)
	layout.place(&"bench", Vector2i(4, 8), Facing.UP_RIGHT)
	layout.place(&"lantern", Vector2i(5, 3))
	layout.place(&"lantern", Vector2i(5, 8))
	return layout


## Everything that happens in a night with changes, down to where people are.
func _diary(random_seed: int) -> Array:
	var layout := _market()
	var night := _night(layout, random_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var diary := []
	while not night.is_over():
		if rng.randf() < 0.02:
			_change_something(layout, rng, 40)
		night.step()
		for visitor in night.visitors:
			diary.append([visitor.id, visitor.pos, visitor.doing, visitor.mood])
		for event in night.take_events():
			diary.append([event.kind, event.time, event.visitor_id, event.pos, event.item_id])
	for id in night.tallies:
		var tally := night.tallies[id]
		diary.append([id, tally.noticed, tally.queued, tally.bought, tally.gave_up, tally.takings])
	return diary


func _change_something(layout: MarketLayout, rng: RandomNumberGenerator, most_items: int) -> void:
	var types := Catalogue.all()
	var items := layout.items()
	var cell := Vector2i(rng.randi_range(0, layout.size.x - 1), rng.randi_range(0, layout.size.y - 1))
	var facing := rng.randi_range(0, 3)
	var what := rng.randi_range(0, 3)
	if items.is_empty() or (what <= 1 and items.size() < most_items):
		layout.place(types[rng.randi_range(0, types.size() - 1)].id, cell, facing)
		return
	var id := items[rng.randi_range(0, items.size() - 1)].id
	if what == 2:
		layout.move(id, cell, facing)
	else:
		layout.remove(id)


func _problem_with(visitor: Visitor, layout: MarketLayout, night: MarketNight) -> String:
	if not layout.is_inside(visitor.cell()):
		return "someone is off the lot at %s" % visitor.pos
	if not visitor.squeezing and not layout.is_walkable(visitor.cell()):
		return "someone is inside something at %s, doing %d" % [visitor.pos, visitor.doing]
	if visitor.squeezing and visitor.doing != Doing.LEAVING:
		return "someone squeezes without going home"
	var busy_with_item := visitor.doing in [Doing.GOING_TO_STALL, Doing.QUEUEING, Doing.BUYING, Doing.GOING_TO_SEAT, Doing.SITTING]
	if busy_with_item != (layout.find(visitor.item_id) != null):
		return "doing %d with item %d" % [visitor.doing, visitor.item_id]
	if visitor.doing == Doing.BUYING:
		var stall := night._stalls[visitor.item_id]
		if stall.people[0] != visitor or visitor.pos != Vector2(stall.line[0]):
			return "someone buys at %s, away from the front or out of turn" % visitor.pos
	return ""


## Whoever has a place at a stall or bench must be there for it, and the other
## way around. Once a step for everyone together, as doing it per visitor is slow.
func _problem_with_places(night: MarketNight) -> String:
	var held := 0
	for places: Dictionary[int, AttendedItem] in [night._stalls, night._benches]:
		for item: AttendedItem in places.values():
			for i in item.people.size():
				var person := item.people[i]
				if not person in night.visitors:
					return "someone who has left holds a place at %d" % item.id
				if person.item_id != item.id or person.doing == Doing.GOING_TO_STALL or item.people.find(person) != i:
					return "doing %d with item %d, but they hold a place at %d" % [person.doing, person.item_id, item.id]
			held += item.people.size()
	var holders := 0
	for visitor in night.visitors:
		if visitor.item_id != 0 and visitor.doing != Doing.GOING_TO_STALL:
			holders += 1
	return "" if held == holders else "%d people should hold a place, but %d do" % [holders, held]


## Runs the night until it has closed, and puts someone still strolling there.
func _stroller_at_closing(night: MarketNight, pos: Vector2) -> Visitor:
	while night.is_open():
		night.step()
	for visitor in night.visitors:
		if visitor.doing == Doing.STROLLING:
			night._let_go(visitor)
			visitor.pos = pos
			return visitor
	return null


## Puts people who are strolling in the queue of the only stall, up to that many.
func _send_to_queue(night: MarketNight, most: int) -> void:
	var stall := night._stalls[1]
	for visitor in night.visitors:
		if visitor.doing == Doing.STROLLING and stall.people.size() < most:
			visitor.doing = Doing.QUEUEING
			visitor.item_id = 1
			visitor.waited = 0.0
			stall.people.append(visitor)
			night.tallies[1].add_queued(visitor.id)


func _run_until_queue(night: MarketNight, length: int) -> bool:
	while night.is_open():
		night.step()
		if night._stalls[1].people.size() >= length:
			return true
	return false


func _route(layout: MarketLayout, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var map := WalkMap.new(layout)
	var cells: Array[Vector2i] = [from]
	while cells[-1] != to and cells.size() < 200:
		cells.append(map.next_on(map.route_to(to), cells[-1]))
	return cells


func _distance_to_gate(pos: Vector2) -> float:
	return minf(pos.distance_to(Vector2(MarketLayout.GATE[0])), pos.distance_to(Vector2(MarketLayout.GATE[1])))


func _same(got: Variant, expected: Variant) -> String:
	return "" if got == expected else "got %s, not %s" % [got, expected]
