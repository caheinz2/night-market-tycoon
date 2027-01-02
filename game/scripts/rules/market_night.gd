class_name MarketNight
extends RefCounted
## One night at the market, from opening until the last visitor has left.
##
## Call step() until is_over(). The layout may change between steps. The same
## layout, random numbers and changes always give the same night.
##
## Changes are taken in by the next step(). Until then a new stall has no
## tally, and someone just built over is still where they were.

const Doing := Visitor.Doing
const STEPS_TO_LOOK := roundi(CrowdTuning.LOOK_EVERY / CrowdTuning.STEP)

## Everyone on the lot now, in order of arrival.
var visitors: Array[Visitor] = []
## Everyone who has left, as they were then.
var gone: Array[Visitor] = []
## How many have come so far.
var arrived := 0
## How many times someone sat down.
var seats_used := 0
## How many times someone sat down without food, just to rest.
var rests := 0
## How many times someone came over to chimes, and how many people were cheered up
## and cooled off.
var followed_chimes := 0
var cheered := 0
var refreshed := 0
## How each stall did, by item id, including stalls that have been removed.
var tallies: Dictionary[int, StallTally] = {}
## Whether anything on the lot changed after opening.
var rearranged := false

var _layout: MarketLayout
var _seen_version := -1
var _map: WalkMap
# The same lot for people on a stroll, who keep to the paths even if it's longer.
var _stroll_map: WalkMap
var _senses: MarketSenses
# How much paths and light draw strollers to each cell.
var _pull := PackedFloat64Array()
var _stalls: Dictionary[int, AttendedItem] = {}
var _benches: Dictionary[int, AttendedItem] = {}
var _decorations: Decorations
# Where each lantern and banner stands, to tell when one is new or has been moved.
var _eye_catchers: Dictionary[int, Vector2i] = {}
var _steps := 0
# Asked for many times a step.
var _time := 0.0
# Who will come, in order of arrival. With their own random numbers the same
# people come at the same times whatever the layout, so two layouts can be
# compared fairly.
var _coming: Array[Arrival] = []
var _events: Array[CrowdEvent] = []
var _moods_of_gone := 0.0
var _stays_of_gone := 0.0
var _looks := WeighedLooks.new()
# How many people are in each cell, row by row, and in which step that was counted.
var _crowd := PackedInt32Array()
var _crowd_counted := -1
# Whether the last step took in a change.
var _was_changed := false


class Arrival:
	## Also decides when they look around, so it mustn't depend on who else comes.
	var id: int
	var time: float
	var random_seed: int


## The extra people come on top of the usual crowd, which stays the same.
func _init(layout: MarketLayout, rng: RandomNumberGenerator, extra := 0) -> void:
	_layout = layout
	var usual := CrowdTuning.VISITORS + rng.randi_range(-CrowdTuning.VISITORS_SPREAD, CrowdTuning.VISITORS_SPREAD)
	# Someone always comes right away, so that a night never opens on nothing.
	var first := rng.randf_range(1.0, 3.0)
	var times: Array[float] = [first]
	for i in usual - 1:
		times.append(_time_to_arrive(rng, first))
	times.sort()
	for time_to_arrive in times:
		_expect(time_to_arrive, rng.randi())
	for i in extra:
		_expect(_time_to_arrive(rng, first), rng.randi())
	_coming.sort_custom(func(a: Arrival, b: Arrival) -> bool: return a.time < b.time or (a.time == b.time and a.id < b.id))
	_take_in_changes()


## Seconds since opening.
func time() -> float:
	return _time


func is_open() -> bool:
	return _time < CrowdTuning.OPEN_FOR


func is_over() -> bool:
	return not is_open() and visitors.is_empty()


func step() -> void:
	_steps += 1
	_time = _steps * CrowdTuning.STEP
	_was_changed = _layout.version != _seen_version
	if _was_changed:
		_take_in_changes()
	_map.start_step()
	_stroll_map.start_step()
	while arrived < _coming.size() and _coming[arrived].time <= time():
		_arrive()
	var staying: Array[Visitor] = []
	for visitor in visitors:
		if not _act(visitor):
			staying.append(visitor)
	visitors = staying


## Runs the rest of the night at once.
func play_out() -> void:
	while not is_over():
		step()


## For after a step when playing in real time: does some of the work for the reports
## on stalls. Otherwise all of it is done when someone asks for one.
func prepare_reports() -> void:
	# A step with a change has enough to do.
	if not _was_changed:
		_looks.weigh_some()


## What happened since the last call.
func take_events() -> Array[CrowdEvent]:
	var events := _events
	_events = []
	return events


## Over everyone who has come so far; those who left count as they left.
func average_mood() -> float:
	if arrived == 0:
		return CrowdTuning.MOOD_START
	var total := _moods_of_gone
	for visitor in visitors:
		total += visitor.mood
	return total / arrived


## How long those who have left stayed, in seconds.
func average_stay() -> float:
	return _stays_of_gone / maxi(1, gone.size())


func takings() -> int:
	var total := 0
	for tally: StallTally in tallies.values():
		total += tally.takings
	return total


## What the market gets of the takings.
func market_share() -> int:
	var total := 0
	for tally: StallTally in tallies.values():
		total += tally.share
	return total


static func _time_to_arrive(rng: RandomNumberGenerator, first: float) -> float:
	var when := rng.randf()
	if rng.randf() >= CrowdTuning.ARRIVE_ANY_TIME:
		when = (when + rng.randf() + rng.randf()) / 3.0
	return lerpf(first, CrowdTuning.LAST_ARRIVAL, when)


func _expect(when: float, random_seed: int) -> void:
	var arrival := Arrival.new()
	arrival.id = _coming.size() + 1
	arrival.time = when
	arrival.random_seed = random_seed
	_coming.append(arrival)


func _arrive() -> void:
	var visitor := Visitor.new(_coming[arrived].id, _coming[arrived].random_seed, time())
	arrived += 1
	var gate: Vector2i = MarketLayout.GATE[visitor.rng.randi_range(0, MarketLayout.GATE.size() - 1)]
	visitor.pos = Vector2(gate) + visitor.lane
	visitor.been.append(gate)
	visitors.append(visitor)


## One step for one visitor. Returns true once they have left.
func _act(visitor: Visitor) -> bool:
	# What most people do in most steps: walk on to the next cell on a stroll, with
	# nothing to decide before they get there.
	if (visitor.doing == Doing.STROLLING and visitor.next_cell != Visitor.NOWHERE and (_steps + visitor.id) % STEPS_TO_LOOK != 0
			and _time < visitor.leave_at and _time < visitor.bored_at and _time < CrowdTuning.HEAD_HOME[0]
			and (_time < visitor.food_until or visitor.food == &"")):
		var target := Vector2(visitor.next_cell) + visitor.lane
		var reach := visitor.speed * CrowdTuning.STEP
		if visitor.pos.distance_to(target) > reach:
			visitor.pos = visitor.pos.move_toward(target, reach)
			return false
	if visitor.food != &"" and _time >= visitor.food_until:
		visitor.food = &""
	if visitor.doing == Doing.GOING_TO_STALL and not is_open():
		_let_go(visitor)
	# Nobody does sooner, and this is asked for everyone in every step.
	if _time >= CrowdTuning.HEAD_HOME[0] and _calls_it_a_night(visitor):
		_go_home(visitor)
	if (_steps + visitor.id) % STEPS_TO_LOOK == 0:
		if is_open() and visitor.doing != Doing.LEAVING:
			_look_around(visitor)
			if visitor.doing == Doing.STROLLING and not _decorations.is_empty():
				_notice_decorations(visitor)
		elif _still_buys_goods(visitor):
			_look_around(visitor, true)
	match visitor.doing:
		Doing.STROLLING:
			_stroll(visitor)
		Doing.GOING_TO_STALL:
			_approach_stall(visitor)
		Doing.QUEUEING:
			_queue(visitor)
		Doing.BUYING:
			if time() >= visitor.busy_until:
				_sell(visitor)
		Doing.GOING_TO_SEAT:
			_approach_seat(visitor)
		Doing.SITTING:
			if time() >= visitor.busy_until:
				visitor.tired_at = time() + CrowdTuning.TIRED_AFTER * visitor.patience
				var gain := CrowdTuning.MOOD_RESTED if visitor.resting else CrowdTuning.MOOD_SAT
				_let_go(visitor)
				_change_mood(visitor, gain)
		Doing.LEAVING:
			return _walk_out(visitor)
	return false


## Whether it is too late for someone. Whoever is served or eats finishes first.
func _calls_it_a_night(visitor: Visitor) -> bool:
	if visitor.doing != Doing.STROLLING and visitor.doing != Doing.GOING_TO_STALL and visitor.doing != Doing.QUEUEING:
		return false
	var late := visitor.queue_until if visitor.doing == Doing.QUEUEING else visitor.home_by
	if not is_open():
		late = minf(late, CrowdTuning.GONE_BY - _map.distance_out(visitor.cell()) / visitor.speed)
	return time() >= late


# --- Noticing and choosing ---

## Someone on the way home who would still take something along.
func _still_buys_goods(visitor: Visitor) -> bool:
	return visitor.doing == Doing.LEAVING and visitor.has_bought and is_open() and time() < visitor.home_by and not visitor.squeezing


func _look_around(visitor: Visitor, only_goods := false) -> void:
	var pos := visitor.pos
	var known := visitor.known
	var caught := WeighedLooks.NOTHING
	for stall in _senses.stalls:
		if known.has(stall.id) or (only_goods and not stall.sells_goods):
			continue
		# Drawn even for a stall that is too far off, or how far off it is would
		# change what else they do.
		var luck := visitor.rng.randf()
		# No chance is ever higher than this, so most stalls needn't be weighed up.
		if luck >= CrowdTuning.LOOK_CATCHES or luck >= _senses.chance_to_notice(stall, pos):
			continue
		if caught.is_empty():
			caught = [] as Array[int]
		caught.append(stall.id)
		visitor.stay_interested(_time)
		tallies[stall.id].add_noticed(visitor.id)
		_report(CrowdEvent.Kind.NOTICED, visitor, stall.id)
	_looks.add(visitor.id, pos, _senses, known, caught, only_goods)
	if not caught.is_empty():
		# The look that is kept still needs what they knew before.
		visitor.known = known.duplicate()
		for id in caught:
			visitor.known[id] = true
	if only_goods or (visitor.doing == Doing.STROLLING and visitor.food == &""):
		_choose_stall(visitor, only_goods)


func _choose_stall(visitor: Visitor, only_goods := false) -> void:
	var best: AttendedItem = null
	var best_worth := CrowdTuning.WORTH_IT
	for id in visitor.known:
		var stall := _stalls[id]
		if visitor.put_off.get(id, 0.0) > _time or (only_goods and stall.type.kind != ItemType.Kind.GOODS_STALL):
			continue
		# Before the queue and the walk, which only take away from it.
		if _wish(visitor, stall.type, _time) <= CrowdTuning.WORTH_IT:
			if stall.type.wanted_after > 0.0:
				_note_if_too_early(visitor, stall)
			continue
		var worth := _worth(visitor, stall)
		if worth > best_worth:
			best = stall
			best_worth = worth
		elif worth <= CrowdTuning.WORTH_IT:
			_note_why_not(visitor, stall)
	if best != null:
		visitor.doing = Doing.GOING_TO_STALL
		visitor.item_id = best.id


## How much someone wants to go to a stall, given its queue and the walk.
func _worth(visitor: Visitor, stall: AttendedItem) -> float:
	if stall.people.size() >= stall.places:
		return 0.0
	if stall.type.calm_up_to > 0.0 and _is_too_crowded(visitor, stall):
		return 0.0
	return _worth_without_queue(visitor, stall) - stall.people.size() * CrowdTuning.QUEUE_DISLIKE / visitor.patience


func _worth_without_queue(visitor: Visitor, stall: AttendedItem) -> float:
	if stall.line.is_empty():
		return 0.0
	var walk := _map.distance(visitor.cell(), stall.line[0])
	return 0.0 if walk >= WalkMap.FAR else _wish(visitor, stall.type, _time) - walk * CrowdTuning.WALK_DISLIKE * stall.type.walk_dislike


## Whether more people are around a stall than someone likes who came to look in peace.
## Those who queue at the stall itself don't count.
func _is_too_crowded(visitor: Visitor, stall: AttendedItem) -> bool:
	var width := _layout.size.x
	if _crowd_counted != _steps:
		# Once a step for all such stalls, and only if someone asks.
		_crowd_counted = _steps
		_crowd.resize(width * _layout.size.y)
		_crowd.fill(0)
		for other in visitors:
			var cell := other.cell()
			if _layout.is_inside(cell):
				_crowd[cell.y * width + cell.x] += 1
	var others := 0
	for i in stall.around:
		others += _crowd[i]
	# The line starts at the front, so they are among those counted, but for the end of a very long one.
	others -= stall.people.size()
	var here := visitor.cell()
	if here.y * width + here.x in stall.around:
		others -= 1
	return others > stall.type.calm_up_to * visitor.patience


## How much someone would like to have been there, wherever it is.
static func _wish(visitor: Visitor, type: ItemType, now: float) -> float:
	return _need(visitor, type, now) * visitor.taste[type.id] * type.appeal


static func _need(visitor: Visitor, type: ItemType, now: float) -> float:
	if type.wanted_after > 0.0:
		return visitor.warmth(now, type.wanted_after)
	match type.kind:
		ItemType.Kind.FOOD_STALL:
			return visitor.hunger
		ItemType.Kind.GAME_STALL:
			return visitor.fun
	# Nobody carries something around before they have had a good time.
	return visitor.fancy if visitor.has_bought else 0.0


## When someone doesn't want to cool off. Whoever would later has passed too early, and
## doesn't think of it again for a while, or a stall at the gate would be as good as any.
func _note_if_too_early(visitor: Visitor, stall: AttendedItem) -> void:
	var later := visitor.heat * visitor.taste[stall.type.id] * stall.type.appeal
	# Once they have cooled off somewhere, it isn't the hour that keeps them away.
	if later > CrowdTuning.WORTH_IT and visitor.warm_from == visitor.came_at:
		tallies[stall.id].add_too_early(visitor.id)
		visitor.put_off[stall.id] = _time + CrowdTuning.THINKS_AGAIN_AFTER


## When a stall that someone wants something from isn't worth it to them.
func _note_why_not(visitor: Visitor, stall: AttendedItem) -> void:
	if stall.type.calm_up_to > 0.0 and _is_too_crowded(visitor, stall):
		if _worth_without_queue(visitor, stall) > CrowdTuning.WORTH_IT:
			tallies[stall.id].add_put_off_by_crowd(visitor.id)
			visitor.put_off[stall.id] = _time + CrowdTuning.PUT_OFF_FOR
		return
	if not stall.people.is_empty() and _worth_without_queue(visitor, stall) > CrowdTuning.WORTH_IT:
		tallies[stall.id].add_put_off_by_queue(visitor.id)
		if stall.type.queues_straight and stall.people.size() >= stall.places and StallSpot.is_cramped(stall.places):
			tallies[stall.id].add_found_no_room(visitor.id)


# --- Strolling ---

func _stroll(visitor: Visitor) -> void:
	# After closing only the hour counts. With several reasons to go at once,
	# people would bunch up at the gate.
	if (_time >= visitor.leave_at or _time >= visitor.bored_at) and is_open():
		_go_home(visitor)
		return
	if _time < visitor.busy_until:
		return
	# Nobody lingers in a place that has been closed off around them.
	if not _map.leads_out(visitor.cell()):
		_go_home(visitor)
		return
	if visitor.stroll_to == Visitor.NOWHERE:
		visitor.stroll_to = _somewhere_to_stroll(visitor)
	if _walk(visitor, Vector2(visitor.stroll_to) + visitor.lane, _stroll_map):
		visitor.been.append(visitor.stroll_to)
		if visitor.been.size() > CrowdTuning.PLACES_REMEMBERED:
			visitor.been.pop_front()
		visitor.stroll_to = Visitor.NOWHERE
		if visitor.drawn_to != 0 and _arrive_at_decoration(visitor):
			return
		var linger := 1.0 + CrowdTuning.LINGER_IN_LIGHT * _senses.glow_at(visitor.cell())
		visitor.busy_until = time() + visitor.between(CrowdTuning.PAUSE) * linger
		if is_open() and time() >= visitor.tired_at and visitor.food == &"":
			_rest_nearby(visitor)


## Compares a few places nearby and drifts to the one that draws them most.
func _somewhere_to_stroll(visitor: Visitor) -> Vector2i:
	var here := visitor.cell()
	var size := _layout.size
	var hunger := visitor.hunger
	var best := here
	var best_pull := -INF
	for i in CrowdTuning.STROLL_CHOICES:
		var cell := here + Vector2i(
				visitor.rng.randi_range(-CrowdTuning.STROLL_REACH, CrowdTuning.STROLL_REACH),
				visitor.rng.randi_range(-CrowdTuning.STROLL_REACH, CrowdTuning.STROLL_REACH))
		var pull := visitor.rng.randf() * CrowdTuning.PULL_CHANCE
		if cell == here or cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y or not _map.can_walk(here, cell):
			continue
		pull += _pull[cell.y * size.x + cell.x]
		pull += _senses.smell_at(cell) * hunger * CrowdTuning.PULL_SMELL
		# Where they have been only takes away from it.
		if pull <= best_pull:
			continue
		for place in visitor.been:
			if Vector2(place).distance_to(Vector2(cell)) < CrowdTuning.BEEN_THERE_REACH:
				pull -= CrowdTuning.BEEN_THERE
		if pull > best_pull:
			best = cell
			best_pull = pull
	if best == here:
		# Hemmed in, so any step will do.
		for side in WalkMap.AROUND:
			if _layout.is_inside(here + side) and _map.can_walk(here, here + side):
				return here + side
	return best


# --- Decorations ---

## Uses none of their random numbers, so that an evening without any stays as it is.
func _notice_decorations(visitor: Visitor) -> void:
	if not visitor.was_cheered and _time >= visitor.came_at + CrowdTuning.EYES_FOR_FLOWERS_AFTER:
		var flowers := _decorations.cheering_at(visitor.cell())
		if flowers != null:
			visitor.was_cheered = true
			cheered += 1
			visitor.next_cell = Visitor.NOWHERE
			visitor.busy_until = maxf(visitor.busy_until, _time + CrowdTuning.STOP_TO_LOOK)
			_report(CrowdEvent.Kind.CHEERED, visitor, flowers.id)
			_change_mood(visitor, flowers.type.cheers)
			return
	if visitor.drawn_to != 0:
		return
	if not visitor.was_refreshed and _time >= visitor.tired_at and visitor.food == &"":
		var tub := _decorations.nearest_refreshing(visitor.pos)
		if tub != null and _stroll_over(visitor, tub):
			return
	var chimes := _decorations.nearest_heard(visitor.pos, visitor.keen_ears, visitor.heard)
	if chimes != null and _stroll_over(visitor, chimes):
		_report(CrowdEvent.Kind.HEARD, visitor, chimes.id)


## Turns someone on a stroll round to a decoration. Returns false if there is no way.
func _stroll_over(visitor: Visitor, to: Decorations.Spot) -> bool:
	var place := to.around[visitor.id % to.around.size()]
	if not _map.can_walk(visitor.cell(), place):
		return false
	visitor.drawn_to = to.id
	visitor.stroll_to = place
	visitor.next_cell = Visitor.NOWHERE
	visitor.busy_until = _time
	return true


## Returns true if they stay there for what it does, and not as anywhere else.
func _arrive_at_decoration(visitor: Visitor) -> bool:
	var spot := _decorations.find(visitor.drawn_to)
	visitor.drawn_to = 0
	if spot == null or not is_open():
		return false
	if spot.type.heard_from > 0.0:
		# Only now: whoever buys something on the way still hears them afterwards.
		visitor.heard.append(spot.middle)
		followed_chimes += 1
		visitor.busy_until = _time + CrowdTuning.LISTEN_FOR
		return true
	visitor.was_refreshed = true
	refreshed += 1
	visitor.busy_until = _time + CrowdTuning.COOL_OFF_FOR
	visitor.tired_at = _time + CrowdTuning.TIRED_AFTER * visitor.patience
	visitor.leave_at += spot.type.refreshes
	visitor.bored_at += spot.type.refreshes
	_report(CrowdEvent.Kind.REFRESHED, visitor, spot.id)
	return true


# --- Stalls ---

func _approach_stall(visitor: Visitor) -> void:
	var stall := _stalls[visitor.item_id]
	var end := stall.spot(stall.people.size())
	_walk(visitor, end)
	if visitor.cell() != Vector2i(end.round()):
		return
	# The queue may have grown on the way.
	var worth := _worth(visitor, stall)
	if worth > CrowdTuning.WORTH_IT:
		visitor.doing = Doing.QUEUEING
		visitor.waited = 0.0
		stall.people.append(visitor)
		tallies[stall.id].add_queued(visitor.id)
	else:
		_note_why_not(visitor, stall)
		visitor.put_off[stall.id] = time() + CrowdTuning.PUT_OFF_FOR
		_let_go(visitor)


func _queue(visitor: Visitor) -> void:
	var stall := _stalls[visitor.item_id]
	var place := stall.people.find(visitor)
	var in_place := _walk(visitor, stall.spot(place))
	if place == 0:
		if in_place:
			visitor.doing = Doing.BUYING
			visitor.busy_until = time() + stall.type.serve_time
		return
	visitor.waited += CrowdTuning.STEP
	if visitor.waited > CrowdTuning.WAIT_FREELY:
		_change_mood(visitor, CrowdTuning.MOOD_WAITING * CrowdTuning.STEP)
	if visitor.waited > CrowdTuning.QUEUE_PATIENCE * visitor.patience:
		tallies[stall.id].gave_up += 1
		visitor.put_off[stall.id] = time() + CrowdTuning.PUT_OFF_FOR
		_change_mood(visitor, CrowdTuning.MOOD_GAVE_UP)
		_report(CrowdEvent.Kind.GAVE_UP, visitor, stall.id)
		_let_go(visitor)


func _sell(visitor: Visitor) -> void:
	var stall := _stalls[visitor.item_id]
	tallies[stall.id].add_sale(visitor.id)
	visitor.has_bought = true
	visitor.stay_interested(time())
	visitor.leave_at += CrowdTuning.STAY_LONGER
	_report(CrowdEvent.Kind.BOUGHT, visitor, stall.id)
	_change_mood(visitor, CrowdTuning.MOOD_BOUGHT)
	_let_go(visitor)
	match stall.type.kind:
		ItemType.Kind.FOOD_STALL:
			if stall.type.wanted_after > 0.0:
				visitor.warm_from = _time
			else:
				visitor.hunger = maxf(0.0, visitor.hunger - stall.type.satisfies)
			visitor.food = stall.type.id
			visitor.food_until = time() + CrowdTuning.EAT_FOR
			if is_open() and visitor.rng.randf() < stall.type.wants_seat:
				_look_for_seat(visitor)
		ItemType.Kind.GAME_STALL:
			visitor.fun = maxf(0.0, visitor.fun - stall.type.satisfies)
		ItemType.Kind.GOODS_STALL:
			visitor.fancy = maxf(0.0, visitor.fancy - stall.type.satisfies)


# --- Benches ---

func _look_for_seat(visitor: Visitor) -> void:
	var best: AttendedItem = null
	var best_distance := INF
	for bench: AttendedItem in _benches.values():
		if bench.line.is_empty() or bench.people.size() >= CrowdTuning.SEATS_PER_BENCH:
			continue
		var distance := _map.distance(visitor.cell(), bench.line[0])
		if distance < WalkMap.FAR and distance <= best_distance:
			best = bench
			best_distance = distance
	# They only weigh up the nearest one. With a chance for each, a pile of
	# benches far away would be as good as one nearby.
	if visitor.rng.randf() >= chance_to_walk_to_seat(best_distance):
		_change_mood(visitor, CrowdTuning.MOOD_NO_SEAT)
		_report(CrowdEvent.Kind.NO_SEAT, visitor)
		visitor.missed_seat = true
		return
	best.people.append(visitor)
	visitor.doing = Doing.GOING_TO_SEAT
	visitor.item_id = best.id


## Only takes a bench nobody is on, so that whoever eats still finds a seat.
func _rest_nearby(visitor: Visitor) -> void:
	var best: AttendedItem = null
	var best_distance := CrowdTuning.REST_WALK
	for bench: AttendedItem in _benches.values():
		if bench.line.is_empty() or not bench.people.is_empty():
			continue
		var distance := _map.distance(visitor.cell(), bench.line[0])
		if distance <= best_distance:
			best = bench
			best_distance = distance
	if best != null:
		best.people.append(visitor)
		visitor.doing = Doing.GOING_TO_SEAT
		visitor.resting = true
		visitor.item_id = best.id


## For someone with food who wants a seat, and the nearest free one is this far.
static func chance_to_walk_to_seat(distance: float) -> float:
	return pow(0.5, (distance / CrowdTuning.SEAT_HALF_WALK) ** 2)


func _approach_seat(visitor: Visitor) -> void:
	if not is_open() and visitor.food == &"":
		_let_go(visitor)
		return
	if _walk(visitor, Vector2(_benches[visitor.item_id].line[0])):
		visitor.doing = Doing.SITTING
		if visitor.resting:
			visitor.busy_until = time() + CrowdTuning.REST_FOR
			visitor.leave_at += CrowdTuning.REST_FOR
			visitor.bored_at += CrowdTuning.REST_FOR
			rests += 1
			return
		# After closing they only finish what is left, so that the night ends.
		if is_open():
			visitor.food_until = time() + CrowdTuning.EAT_FOR
		visitor.busy_until = visitor.food_until
		visitor.leave_at += CrowdTuning.EAT_FOR
		visitor.bored_at += CrowdTuning.EAT_FOR
		seats_used += 1
		visitor.has_sat = true


# --- Leaving ---

func _go_home(visitor: Visitor) -> void:
	var queued := visitor.doing == Doing.QUEUEING
	if queued:
		tallies[visitor.item_id].went_home += 1
	_let_go(visitor)
	visitor.doing = Doing.LEAVING
	# Whoever was still in a queue might have bought something, so closing
	# isn't held against the market.
	if not visitor.has_bought and not queued:
		_change_mood(visitor, CrowdTuning.MOOD_NOTHING_BOUGHT)


## Returns true once they are through the gate.
func _walk_out(visitor: Visitor) -> bool:
	var here := visitor.cell()
	visitor.squeezing = not _map.leads_out(here)
	_follow(visitor, _map, Visitor.NOWHERE, Vector2(here))
	if not visitor.cell() in MarketLayout.GATE:
		return false
	_moods_of_gone += visitor.mood
	_stays_of_gone += _time - visitor.came_at
	gone.append(visitor)
	_report(CrowdEvent.Kind.LEFT, visitor)
	return true


# --- Walking ---

## Moves someone one step towards a place. Returns true once they are there.
func _walk(visitor: Visitor, to: Vector2, map := _map) -> bool:
	if visitor.pos == to and visitor.next_cell == Visitor.NOWHERE:
		return true
	var goal := Vector2i(to.round())
	if goal != visitor.goal_cell:
		visitor.goal_cell = goal
		visitor.next_cell = Visitor.NOWHERE
	return _follow(visitor, map, goal, to)


## Goes from cell to cell, finishing each move before looking up the next. From
## anywhere in a cell, a straight line to anywhere in the next one is clear.
## The goal is NOWHERE for the gate.
func _follow(visitor: Visitor, map: WalkMap, goal: Vector2i, to: Vector2) -> bool:
	var reach := visitor.speed * CrowdTuning.STEP
	while true:
		var target := to
		if visitor.next_cell == Visitor.NOWHERE:
			var here := visitor.cell()
			var next := map.next_on(map.way_out(here) if goal == Visitor.NOWHERE else map.route_to(goal, here), here)
			if next == Visitor.NOWHERE:
				return false
			if next != here:
				visitor.next_cell = next
		if visitor.next_cell != Visitor.NOWHERE:
			target = Vector2(visitor.next_cell) + visitor.lane
		var distance := visitor.pos.distance_to(target)
		if distance > reach:
			visitor.pos = visitor.pos.move_toward(target, reach)
			return false
		visitor.pos = target
		reach -= distance
		if visitor.next_cell == Visitor.NOWHERE:
			return true
		visitor.next_cell = Visitor.NOWHERE
	return false


# --- Changes to the layout ---

func _take_in_changes() -> void:
	_seen_version = _layout.version
	rearranged = _steps > 0
	var blocks := true
	var is_resized := _map == null or not _map.is_for(_layout.size)
	if is_resized:
		_map = WalkMap.new(_layout)
		_stroll_map = WalkMap.new(_layout, CrowdTuning.STROLL_OFF_PATH, _map)
	else:
		blocks = _map.take_in(_layout)
		_stroll_map.take_in(_layout, _map)
	_senses = MarketSenses.new(_layout)
	_decorations = Decorations.new(_layout, _map)
	_find_pull()
	for visitor in visitors:
		# Whoever still can goes on to their next cell, and looks up the new way there.
		# If all did so now, the game would stop for a moment.
		if visitor.next_cell != Visitor.NOWHERE and not _map.is_step(visitor.cell(), visitor.next_cell):
			visitor.next_cell = Visitor.NOWHERE
		if not visitor.squeezing and not _layout.is_walkable(visitor.cell()):
			_nudge_aside(visitor)
		if visitor.stroll_to != Visitor.NOWHERE and not _map.can_walk(visitor.cell(), visitor.stroll_to):
			visitor.stroll_to = Visitor.NOWHERE
			visitor.drawn_to = 0
		if visitor.drawn_to != 0 and not _decorations.is_around(visitor.stroll_to, visitor.drawn_to):
			visitor.stroll_to = Visitor.NOWHERE
			visitor.drawn_to = 0
	_update_attended(_stalls, blocks)
	_update_attended(_benches, blocks)
	_show_new_eye_catchers()
	for item in _layout.items():
		if item.type.is_stall() and not _stalls.has(item.id):
			_stalls[item.id] = AttendedItem.new(item)
			_stalls[item.id].lay_line(_layout, _map)
			if not tallies.has(item.id):
				tallies[item.id] = StallTally.new(item.type, StallSpot.new(_layout, item, _senses.stall(item.id).brightness), _looks, item.id)
				tallies[item.id].stood_all_night = not rearranged
		elif item.type.kind == ItemType.Kind.SEAT and not _benches.has(item.id):
			_benches[item.id] = AttendedItem.new(item)
			_benches[item.id].lay_line(_layout, _map)
	for stall: AttendedItem in _stalls.values():
		# Cells are counted row by row, so another width gives them other places.
		if stall.type.calm_up_to > 0.0 and (is_resized or stall.around.is_empty()):
			stall.find_around(_layout)
	var has_others := _stalls.values().any(
			func(stall: AttendedItem) -> bool: return stall.type.kind != ItemType.Kind.GOODS_STALL)
	for id in _stalls:
		var line := _stalls[id].line
		if not is_open():
			continue
		if has_others:
			tallies[id].had_others = true
		if not line.is_empty() and _map.leads_out(line[0]):
			tallies[id].could_be_reached = true
		else:
			tallies[id].was_cut_off = true


func _find_pull() -> void:
	_pull.resize(_layout.size.x * _layout.size.y)
	var i := 0
	for y in _layout.size.y:
		for x in _layout.size.x:
			var cell := Vector2i(x, y)
			# The stronger one, not both: otherwise a lit street holds on to everyone,
			# and neither a dark lane nor a lantern on grass gets them to leave it.
			var on_path := CrowdTuning.PULL_PATH if _map.is_paved(cell) else 0.0
			_pull[i] = maxf(on_path, _senses.glow_at(cell) * CrowdTuning.PULL_LIGHT)
			i += 1


## People look up at a lantern or banner that appears near them. Only for the screen: what
## it does to where they go is decided when they next choose a place.
func _show_new_eye_catchers() -> void:
	var before := _eye_catchers
	_eye_catchers = {}
	for item in _layout.items():
		if item.type.kind != ItemType.Kind.LIGHT and item.type.shows_off == 0.0:
			continue
		_eye_catchers[item.id] = item.cell
		if before.get(item.id, Visitor.NOWHERE) == item.cell:
			continue
		for visitor in visitors:
			if visitor.doing != Doing.LEAVING and visitor.pos.distance_to(item.middle()) < CrowdTuning.LANTERN_REACH:
				_report(CrowdEvent.Kind.LOOKED_UP, visitor, item.id)


## Drops what was moved or removed, and sends away whoever can't use it now.
## Lines only have to be laid again when it has changed where one can walk.
func _update_attended(attended: Dictionary[int, AttendedItem], blocks: bool) -> void:
	var displaced: Array[int] = []
	var fronts_before: Dictionary[int, Vector2i] = {}
	for id in attended:
		var item := attended[id]
		fronts_before[id] = Visitor.NOWHERE if item.line.is_empty() else item.line[0]
		if not item.is_where(_layout.find(id)):
			displaced.append(id)
			item.line.clear()
			if tallies.has(id):
				tallies[id].stood_all_night = false
		elif blocks:
			item.lay_line(_layout, _map)
	for visitor in visitors:
		for id in displaced:
			# They only know what they notice, so a moved stall is news again.
			if visitor.known.has(id):
				# Not in place: see _look_around().
				visitor.known = visitor.known.duplicate()
				visitor.known.erase(id)
			visitor.put_off.erase(id)
		var item: AttendedItem = attended.get(visitor.item_id)
		if item == null:
			continue
		if item.line.is_empty() or not _map.can_walk(visitor.cell(), item.line[0]):
			_turn_away(visitor)
		elif item.line[0] != fronts_before[item.id] and visitor.doing == Doing.BUYING:
			# The front is somewhere else now, so walk there first.
			visitor.doing = Doing.QUEUEING
	for id in displaced:
		attended.erase(id)


## Puts someone who has just been built over in the nearest free place.
func _nudge_aside(visitor: Visitor) -> void:
	# Nearly always right beside them, so look at the whole lot only if it isn't.
	var around := Rect2i(visitor.cell() - Vector2i(2, 2), Vector2i(5, 5)).intersection(Rect2i(Vector2i.ZERO, _layout.size))
	var best := _nearest_free(visitor.pos, around)
	if best == Vector2(Visitor.NOWHERE) or best.distance_to(visitor.pos) > 1.5:
		best = _nearest_free(visitor.pos, Rect2i(Vector2i.ZERO, _layout.size))
	if best != Vector2(Visitor.NOWHERE):
		visitor.pos = best


func _nearest_free(pos: Vector2, among: Rect2i) -> Vector2:
	var margin := Vector2(0.4, 0.4)
	var best := Vector2(Visitor.NOWHERE)
	var best_distance := INF
	for y in range(among.position.y, among.end.y):
		for x in range(among.position.x, among.end.x):
			var cell := Vector2i(x, y)
			if not _layout.is_walkable(cell):
				continue
			var place := pos.clamp(Vector2(cell) - margin, Vector2(cell) + margin)
			var distance := pos.distance_to(place)
			if distance < best_distance:
				best = place
				best_distance = distance
	return best


# --- Small helpers ---

## Someone loses their place through no choice of their own.
func _turn_away(visitor: Visitor) -> void:
	if visitor.doing == Doing.QUEUEING or visitor.doing == Doing.BUYING:
		tallies[visitor.item_id].turned_away += 1
		_change_mood(visitor, CrowdTuning.MOOD_TURNED_AWAY)
	_let_go(visitor)


## Back to strolling, giving up any place in a queue or on a bench.
func _let_go(visitor: Visitor) -> void:
	for attended: Dictionary[int, AttendedItem] in [_stalls, _benches]:
		if attended.has(visitor.item_id):
			attended[visitor.item_id].people.erase(visitor)
	visitor.doing = Doing.STROLLING
	visitor.resting = false
	visitor.item_id = 0
	visitor.drawn_to = 0
	visitor.busy_until = time()
	visitor.stroll_to = Visitor.NOWHERE
	visitor.next_cell = Visitor.NOWHERE
	visitor.goal_cell = Visitor.NOWHERE


func _change_mood(visitor: Visitor, change: float) -> void:
	var before := visitor.mood
	visitor.mood = clampf(before + change, 0.0, 1.0)
	if before < CrowdTuning.HAPPY_FROM and visitor.mood >= CrowdTuning.HAPPY_FROM:
		_report(CrowdEvent.Kind.HAPPY, visitor)


func _report(kind: CrowdEvent.Kind, visitor: Visitor, item_id := 0) -> void:
	_events.append(CrowdEvent.new(kind, time(), visitor, item_id))
