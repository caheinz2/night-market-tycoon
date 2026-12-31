extends RefCounted
## Where things stand has to matter. tools/replay-nights.sh shows the whole
## picture; these keep the strongest effects, at about half their usual size,
## so that a few nights are enough.

const Replay := preload("res://tests/replay.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const NIGHTS := 4


func test_a_lantern_beside_a_dark_stall_brings_customers() -> String:
	var bought := _averages(SampleNights.lantern(), &"goldfish")
	return "" if bought[1] > bought[0] * 1.4 else "customers, lantern away and beside: %s" % [bought]


func test_a_far_dark_corner_costs_customers_and_light_wins_them_back() -> String:
	var bought := _averages(SampleNights.far_corner(), &"goldfish")
	if bought[1] < bought[0] * 0.65 and bought[2] > bought[1] * 2.0:
		return ""
	return "customers near the gate, far away, far but lit: %s" % [bought]


func test_facing_away_costs_customers() -> String:
	# The smallest of these effects, so it takes more nights.
	var bought := _averages(SampleNights.facing(), &"ramen", 8)
	return "" if bought[1] < bought[0] * 0.92 else "customers, facing the street and away: %s" % [bought]


func test_benches_near_food_lift_the_mood() -> String:
	var moods := _averages(SampleNights.benches(), &"mood")
	return "" if moods[1] > moods[0] * 1.08 else "mood, benches far and near: %s" % [moods]


func test_spreading_lanterns_beats_piling_them_up() -> String:
	var takings := _averages(SampleNights.piled_lanterns(), &"takings")
	return "" if takings[1] > takings[0] * 1.3 else "takings, piled up and spread: %s" % [takings]


func _averages(samples: Array[SampleNights.Sample], measure: StringName, nights := NIGHTS) -> Array[float]:
	var averages: Array[float] = []
	for sample in samples:
		averages.append(Replay.new(sample.layout, nights).average(measure))
	return averages
