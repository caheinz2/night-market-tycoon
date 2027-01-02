extends RefCounted
## Where things stand has to matter. tools/replay-nights.sh shows the whole
## picture; these keep the strongest effects, at about half their usual size,
## so that a few nights are enough.

const Replay := preload("res://tests/replay.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const NIGHTS := 4
## With tests in test_stall_report.gd.
const SHARES := {
	"test_a_far_dark_corner_costs_customers_and_light_wins_them_back": "far corner",
	"test_facing_away_costs_customers": "facing",
	"test_spreading_lanterns_beats_piling_them_up": "piled lanterns",
	"test_toys_sell_beside_busy_stalls": "toys",
	"test_a_path_brings_customers_to_an_out_of_the_way_stall": "out of the way",
}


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


func test_a_lane_or_a_lantern_doubles_the_time_in_an_empty_corner() -> String:
	var there: Array[float] = []
	for sample in SampleNights.corner().slice(0, 4):
		there.append(Replay.new(sample.layout, NIGHTS, 1, SampleNights.EMPTY_CORNER).average(&"time there"))
	if there[1] > there[0] * 2.0 and there[2] > there[0] * 2.0 and there[3] > maxf(there[1], there[2]) * 1.15:
		return ""
	return "percent of all time there, with nothing, a lane, a lantern, both: %s" % [there]


func test_taiyaki_pleases_people_where_there_are_no_seats() -> String:
	var moods := _averages(SampleNights.later_stalls().slice(0, 2), &"mood")
	return "" if moods[1] > moods[0] * 1.05 else "mood with yakitori and with taiyaki: %s" % [moods]


func test_a_shooting_gallery_earns_more_in_a_far_corner_than_goldfish() -> String:
	var takings := _averages(SampleNights.later_stalls().slice(2, 4), &"takings")
	return "" if takings[1] > takings[0] * 1.1 else "takings with goldfish and with a gallery: %s" % [takings]


func test_toys_sell_beside_busy_stalls() -> String:
	var bought := _averages(SampleNights.later_stalls().slice(6, 8), &"toys")
	return "" if bought[1] > bought[0] * 2.5 else "customers, far away and beside busy stalls: %s" % [bought]


## Without a path hardly anyone finds it, however long the night.
func test_a_path_brings_customers_to_an_out_of_the_way_stall() -> String:
	var samples := SampleNights.out_of_the_way()
	var bought := _averages([samples[0], samples[1], samples[4]], &"goldfish", 3)
	# About 4 come by the path alone over many nights, but 2 over the first three.
	return "" if bought[1] > bought[0] + 1.0 and bought[2] > bought[1] * 2.0 \
			else "customers with nothing, a path, a lit path: %s" % [bought]


func _averages(samples: Array[SampleNights.Sample], measure: StringName, nights := NIGHTS) -> Array[float]:
	var averages: Array[float] = []
	for sample in samples:
		averages.append(Replay.new(sample.layout, nights).average(measure))
	return averages
