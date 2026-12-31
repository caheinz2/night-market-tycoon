extends RefCounted
## One layout played over a range of seeds, and what came of it.

## Per measure, one number for each seed, in order.
var values: Dictionary[StringName, PackedFloat64Array] = {}


func _init(layout: MarketLayout, seeds: int, first_seed := 1) -> void:
	for random_seed in range(first_seed, first_seed + seeds):
		var rng := RandomNumberGenerator.new()
		rng.seed = random_seed
		var night := MarketNight.new(layout, rng)
		night.play_out()
		_add(&"takings", night.takings())
		_add(&"mood", night.average_mood())
		_add(&"seats", night.seats_used)
		_add(&"visitors", night.arrived)
		assert(_one_of_each(night), "stalls are told apart by type, so a layout can't have two of one")
		for tally: StallTally in night.tallies.values():
			_add(tally.type.id + &" noticed", tally.noticed)
			_add(tally.type.id + &" queued", tally.queued)
			_add(tally.type.id, tally.bought)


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


func _one_of_each(night: MarketNight) -> bool:
	var types: Array[StringName] = []
	for tally: StallTally in night.tallies.values():
		if tally.type.id in types:
			return false
		types.append(tally.type.id)
	return true


func _add(measure: StringName, value: float) -> void:
	if not values.has(measure):
		values[measure] = PackedFloat64Array()
	values[measure].append(value)
