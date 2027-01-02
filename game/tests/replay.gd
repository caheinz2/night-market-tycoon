extends RefCounted
## One layout played over a range of seeds, and what came of it.

const PlayedNights := preload("res://tests/played_nights.gd")

## Per measure, one number for each seed, in order. Stalls of one type are added up.
var values: Dictionary[StringName, PackedFloat64Array] = {}


## With an area, also measures what part of everyone's time was spent there, and
## what part of their steps on a stroll was on paths, both in percent.
func _init(layout: MarketLayout, seeds: int, first_seed := 1, area := Rect2i()) -> void:
	for random_seed in range(first_seed, first_seed + seeds):
		var night: MarketNight
		if area.has_area():
			var rng := RandomNumberGenerator.new()
			rng.seed = random_seed
			night = MarketNight.new(layout, rng)
			_watch(night, layout, area)
		else:
			night = PlayedNights.play(layout, random_seed)
		_add(&"takings", night.takings())
		_add(&"mood", night.average_mood())
		_add(&"seats", night.seats_used)
		_add(&"visitors", night.arrived)
		_add(&"followed chimes", night.followed_chimes)
		_add(&"stay", night.average_stay())
		_add(&"cheered", night.cheered)
		_add(&"refreshed", night.refreshed)
		# Stalls are told apart by type. Two of a kind are counted together.
		var sums: Dictionary[StringName, int] = {}
		for tally: StallTally in night.tallies.values():
			for count: Array in [[&" noticed", tally.noticed], [&" queued", tally.queued], [&"", tally.bought]]:
				var measure: StringName = tally.type.id + count[0]
				sums[measure] = sums.get(measure, 0) + count[1]
		for measure in sums:
			_add(measure, sums[measure])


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
