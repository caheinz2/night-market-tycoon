extends RefCounted
## What the lot shows about a thing must be what the crowd goes by.

const SampleMarket := preload("res://tests/sample_market.gd")


## The ring ends exactly where the light or the smell does.
func test_reach_is_where_light_and_smell_end() -> String:
	for id: StringName in [&"lantern", &"yakitori", &"ramen", &"goldfish", &"bench", &"path"]:
		var layout := MarketLayout.new()
		var effect := ThingEffect.of_placed(layout, layout.place(id, Vector2i(5, 5), Facing.DOWN_LEFT))
		var senses := MarketSenses.new(layout)
		for y in layout.size.y:
			for x in layout.size.x:
				var cell := Vector2i(x, y)
				var distance := effect.middle.distance_to(Vector2(cell))
				if (senses.light_at(cell) > 0.0) != (distance < effect.light_reach):
					return "%s: %s has a light of %.2f, with the ring at %.1f" % [id, cell, senses.light_at(cell), effect.light_reach]
				if (senses.smell_at(cell) > 0.0) != (distance < effect.smell_reach):
					return "%s: %s has a smell of %.2f, with the ring at %.1f" % [id, cell, senses.smell_at(cell), effect.smell_reach]
	return ""


## The same for decorations, by what the crowd does: nobody reacts from outside the ring.
func test_the_ring_of_a_decoration_is_where_it_works() -> String:
	for id: StringName in [&"chimes", &"glories", &"tub", &"banner"]:
		var layout := MarketLayout.new()
		var effect := ThingEffect.of_placed(layout, layout.place(id, Vector2i(5, 5)))
		var decorations := Decorations.new(layout, WalkMap.new(layout))
		for y in layout.size.y:
			for x in layout.size.x:
				var cell := Vector2i(x, y)
				var works := decorations.cheering_at(cell) != null or decorations.nearest_refreshing(cell) != null \
						or decorations.nearest_heard(cell, 1.0, []) != null
				if works != (effect.draw_reach > 0.0 and effect.middle.distance_to(Vector2(cell)) <= effect.draw_reach):
					return "%s at %s, with the ring at %.1f" % [id, cell, effect.draw_reach]
	return ""


func test_a_banner_marks_only_lit_stalls_right_beside_it() -> String:
	var layout := MarketLayout.new()
	var beside := layout.place(&"goldfish", Vector2i(5, 5), Facing.DOWN_LEFT)
	layout.place(&"goldfish", Vector2i(9, 5), Facing.DOWN_LEFT)
	layout.place(&"lantern", Vector2i(5, 4))
	var lit := ThingEffect.if_put(layout, Catalogue.find(&"banner"), Vector2i(4, 5), 0)
	var apart := ThingEffect.if_put(layout, Catalogue.find(&"banner"), Vector2i(3, 5), 0)
	return "" if lit.noticed_more == [beside] and apart.noticed_more == [] else "beside %s, apart %s" % [lit.noticed_more, apart.noticed_more]


func test_a_marked_stall_is_noticed_more_and_an_unmarked_one_hardly() -> String:
	var layout := _market()
	var marked := 0
	var unmarked := 0
	for y in layout.size.y:
		for x in layout.size.x:
			var cell := Vector2i(x, y)
			var effect := ThingEffect.if_put(layout, Catalogue.find(&"lantern"), cell, 0)
			if effect == null:
				continue
			var with := layout.copy()
			with.place(&"lantern", cell)
			var before := MarketSenses.new(layout)
			var after := MarketSenses.new(with)
			for i in before.stalls.size():
				var stall := before.stalls[i]
				var from := stall.middle + stall.ahead * 2.0
				var gain := after.chance_to_notice(after.stalls[i], from) - before.chance_to_notice(stall, from)
				if stall.id in effect.noticed_more:
					marked += 1
					if gain < 0.005:
						return "a lantern at %s marks a stall that gains %.4f" % [cell, gain]
				else:
					unmarked += 1
					if gain > 0.015:
						return "a lantern at %s doesn't mark a stall that gains %.4f" % [cell, gain]
	return "" if marked > 10 and unmarked > 10 else "the test needs both: %d and %d" % [marked, unmarked]


## By what people with food do when this is the only bench.
func test_a_bench_marks_the_stalls_whose_customers_would_mostly_walk_to_it() -> String:
	var near := _seat_shown(Vector2i(3, 7))
	var far := _seat_shown(Vector2i(11, 11))
	if near != [true, true] or far != [false, false]:
		return "near: %s, far: %s" % [near, far]
	# A walk around a wall counts in full, however near the bench is.
	var layout := MarketLayout.new()
	var stall := layout.place(&"yakitori", Vector2i(4, 3), Facing.DOWN_LEFT)
	var bench := Vector2i(4, 7)
	if ThingEffect.if_put(layout, Catalogue.find(&"bench"), bench, Facing.UP_RIGHT).seats_for != [stall]:
		return "the bench isn't near enough to begin with"
	for x in 11:
		layout.place(&"lantern", Vector2i(x, 5))
	if ThingEffect.if_put(layout, Catalogue.find(&"bench"), bench, Facing.UP_RIGHT).seats_for != []:
		return "a bench behind a wall is still marked"
	return ""


## Whether the bench marks the stall and the stall the bench. The goldfish
## stall beside it must never be marked: its customers don't eat.
func _seat_shown(cell: Vector2i) -> Array:
	var layout := MarketLayout.new()
	var stall := layout.place(&"yakitori", Vector2i(4, 4), Facing.DOWN_LEFT)
	layout.place(&"goldfish", Vector2i(6, 4), Facing.DOWN_LEFT)
	var bench := layout.place(&"bench", cell, Facing.UP_RIGHT)
	var map := WalkMap.new(layout)
	var walk := map.distance(Vector2i(4, 5), cell + Facing.ahead(Facing.UP_RIGHT))
	var is_near := MarketNight.chance_to_walk_to_seat(walk) >= 0.5
	var from_bench := ThingEffect.of_placed(layout, bench).seats_for
	var from_stall := ThingEffect.of_placed(layout, stall).seats_for
	if from_bench != ([stall] if is_near else []) or from_stall != ([bench] if is_near else []):
		return ["walk of %.1f" % walk, from_bench, from_stall]
	return [is_near, is_near]


func test_a_bench_is_no_help_to_taiyaki() -> String:
	var layout := MarketLayout.new()
	var stall := layout.place(&"taiyaki", Vector2i(4, 4), Facing.DOWN_LEFT)
	var bench := layout.place(&"bench", Vector2i(4, 6), Facing.UP_RIGHT)
	return "" if ThingEffect.of_placed(layout, bench).seats_for.is_empty() and ThingEffect.of_placed(layout, stall).seats_for.is_empty() else "it is marked"


func test_trying_something_changes_nothing() -> String:
	var layout := _market()
	var before := layout.to_dict()
	var version := layout.version
	var lantern := layout.standing_at(Vector2i(5, 4)).id
	ThingEffect.if_put(layout, Catalogue.find(&"ramen"), Vector2i(0, 0), 0)
	ThingEffect.if_put(layout, Catalogue.find(&"lantern"), Vector2i(0, 0), 0, lantern)
	ThingEffect.of_placed(layout, lantern)
	if layout.to_dict() != before or layout.version != version:
		return "the lot itself was changed"
	return "" if layout.copy().to_dict() == before else "a copy differs"


func test_the_builder_shows_it_only_for_what_is_in_hand_or_selected() -> String:
	var layout := _market()
	var purse := Purse.new()
	var builder := Builder.new(layout, purse)
	var lantern := layout.standing_at(Vector2i(5, 4)).id
	builder.point_at(Vector2i(5, 4), [lantern])
	if builder.effect() != null:
		return "pointing at a thing is enough"
	builder.press()
	builder.point_away()
	if builder.effect() == null or builder.effect().middle != Vector2(5, 4):
		return "nothing for the selected lantern"
	builder.start_move()
	builder.point_at(Vector2i(11, 11))
	if builder.effect() == null or builder.effect().middle != Vector2(11, 11) or builder.effect().noticed_more != []:
		return "a lantern being moved isn't shown where it would go"
	builder.cancel()
	builder.cancel()
	if builder.effect() != null:
		return "it stays after the selection ends"
	builder.pick_up(&"lantern")
	if builder.effect() == null or builder.effect() != builder.effect():
		return "nothing for a lantern in hand, or it is worked out again each time"
	purse.pay(purse.money)
	if builder.effect() == null:
		return "nothing when it is only too expensive"
	builder.point_at(Vector2i(2, 3))
	if builder.effect() != null:
		return "something where it doesn't fit"
	builder.point_at(Vector2i(11, 11))
	builder.cancel()
	return "" if builder.effect() == null else "it stays after the lantern is put down"


## The pictures: everything on the lot that gets a sign, and nothing else.
func test_the_lot_shows_the_effect() -> String:
	var layout := _market()
	var lot := LotView.new()
	var builder := Builder.new(layout)
	var input := BuildInput.new(builder, lot)
	builder.pick_up(&"lantern")
	builder.point_at(Vector2i(4, 5))
	var problem := ""
	var effect := builder.effect()
	var lit := lot.effect._lit.map(func(view: ItemView) -> Vector2i: return view.cell)
	var expected := effect.noticed_more.map(func(id: int) -> Vector2i: return layout.find(id).cell)
	if lot.effect.shown != effect or lit != expected or lit.is_empty():
		problem = "signs over %s, not %s" % [lit, expected]
	for point in EffectView.ring_around(effect.middle, effect.light_reach):
		if absf(point.distance_to(Vector2(4, 5)) - CrowdTuning.LANTERN_REACH) > 0.001:
			problem = "the ring passes through %s" % point
	builder.cancel()
	if lot.effect.shown != null or not lot.effect._lit.is_empty():
		problem = "something is left when nothing is in hand"
	input.free()
	lot.free()
	return problem


func _market() -> MarketLayout:
	var layout := MarketLayout.new()
	var lot := LotView.new()
	SampleMarket.fill_market(layout, lot)
	lot.free()
	return layout


## By each reason why nobody can get to a front.
func test_a_blocked_front_is_told_apart() -> String:
	var facing := Facing.DOWN_LEFT
	for id: StringName in [&"bench", &"yakitori"]:
		var cell := Vector2i(5, 5)
		var layout := MarketLayout.new()
		if _blocked(layout, id, cell, facing) != [ThingEffect.Blocked.NO, false]:
			return "%s is blocked in an empty lot" % id
		if _blocked(layout, id, Vector2i(5, 11), facing) != [ThingEffect.Blocked.FACES_OUT, true]:
			return "%s facing out isn't noticed" % id
		for x in Catalogue.find(id).width:
			layout.place(&"path", cell + Vector2i(x, 1))
		if _blocked(layout, id, cell, facing) != [ThingEffect.Blocked.NO, false]:
			return "a path in front blocks %s" % id
		for x in Catalogue.find(id).width:
			if _blocked(layout, id, cell, facing) != [ThingEffect.Blocked.NO, false]:
				return "%s is blocked with part of its front free" % id
			layout.place(&"lantern", cell + Vector2i(x, 1))
		if _blocked(layout, id, cell, facing) != [ThingEffect.Blocked.IN_FRONT, true]:
			return "something in front of %s isn't noticed" % id
		# A wall across the lot, beyond which nobody can get.
		layout = MarketLayout.new()
		for y in 12:
			layout.place(&"lantern", Vector2i(3, y))
		if _blocked(layout, id, cell, facing) != [ThingEffect.Blocked.NO_WAY, false]:
			return "a wall between %s and the gate isn't noticed" % id
	var open := MarketLayout.new()
	for id: StringName in [&"lantern", &"path"]:
		if _blocked(open, id, Vector2i(5, 11), 0) != [ThingEffect.Blocked.NO, false]:
			return "%s has no front to block" % id
	return ""


func _blocked(layout: MarketLayout, id: StringName, cell: Vector2i, facing: int) -> Array:
	var effect := ThingEffect.if_put(layout, Catalogue.find(id), cell, facing)
	return [effect.blocked, effect.turning_helps]


func test_turning_is_only_advised_if_it_helps() -> String:
	var layout := MarketLayout.new()
	var cell := Vector2i(5, 5)
	for side: Vector2i in Facing.STEPS:
		layout.place(&"lantern", cell + side)
	return "" if _blocked(layout, &"bench", cell, 0) == [ThingEffect.Blocked.IN_FRONT, false] else "a bench shut in on all sides"
