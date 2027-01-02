extends RefCounted
## One layout played over a range of seeds, and what came of it.

## Per measure, one number for each seed, in order. Stalls of one type are added up.
var values: Dictionary[StringName, PackedFloat64Array] = {}


## With an area, also measures what part of everyone's time was spent there, and
## what part of their steps on a stroll was on paths, both in percent.
func _init(layout: MarketLayout, seeds: int, first_seed := 1, area := Rect2i()) -> void:
	for random_seed in range(first_seed, first_seed + seeds):
		var rng := RandomNumberGenerator.new()
		rng.seed = random_seed
		var night := MarketNight.new(layout, rng)
		if area.has_area():
			_watch(night, layout, area)
		else:
			night.play_out()
		_add(&"takings", night.takings())
		_add(&"mood", night.average_mood())
		_add(&"seats", night.seats_used)
		_add(&"visitors", night.arrived)
		var by_type: Dictionary[StringName, Array] = {}
		for tally: StallTally in night.tallies.values():
			by_type.get_or_add(tally.type.id, []).append(tally)
		for type in by_type:
			var same: Array[StallTally] = []
			same.assign(by_type[type])
			_add(type + &" noticed", StallTally.noticed_any(same))
			_add(type + &" queued", same.reduce(func(sum: int, tally: StallTally) -> int: return sum + tally.queued, 0))
			_add(type, same.reduce(func(sum: int, tally: StallTally) -> int: return sum + tally.bought, 0))
			_add(type + &" gave up", same.reduce(func(sum: int, tally: StallTally) -> int: return sum + tally.gave_up, 0))


func _watch(night: MarketNight, layout: MarketLayout, area: Rect2i) -> void:
	var all := 0
	var inside := 0
	var steps := 0
	var on_path := 0
	while not night.is_over():
		night.step()
		for visitor in night.visitors:
			all += 1
			inside += int(area.has_point(visitor.cell()))
			if visitor.doing == Visitor.Doing.STROLLING and visitor.stroll_to != Visitor.NOWHERE:
				steps += 1
				on_path += int(layout.ground_at(visitor.cell()) != null)
	_add(&"time there", 100.0 * inside / all)
	_add(&"on paths", 100.0 * on_path / maxi(1, steps))
	_add(&"rests", night.rests)


func average(measure: StringName) -> float:
	var total := 0.0
	for value in values[measure]:
		total += value
	return total / values[measure].size()


## The standard deviation between seeds.
func spread(measure: StringName) -> float:
	var middle := average(measure)
	var total := 0.0
	for value in values[measure]:
		total += (value - middle) ** 2
	return sqrt(total / maxi(1, values[measure].size() - 1))


## In what part of the nights this did better than another with the same seeds.
func beats(other: RefCounted, measure: StringName) -> float:
	var better := 0
	for i in values[measure].size():
		better += int(values[measure][i] > other.values[measure][i])
	return float(better) / values[measure].size()


func _add(measure: StringName, value: float) -> void:
	if not values.has(measure):
		values[measure] = PackedFloat64Array()
	values[measure].append(value)
