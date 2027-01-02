extends SceneTree
## Prints how the sample layouts do; see tools/replay-nights.sh.

const Replay := preload("res://tests/replay.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const STALLS: Array[StringName] = [&"yakitori", &"ramen", &"goldfish"]
const LATER_STALLS: Array[StringName] = [&"taiyaki", &"shooting", &"toys"]
const LAST_STALLS: Array[StringName] = [&"ice", &"plants", &"goldfish"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if not arg.is_valid_int():
			printerr("not a whole number: %s" % arg)
			quit(1)
			return
	var seeds := int(args[0]) if args.size() > 0 else 30
	var first_seed := int(args[1]) if args.size() > 1 else 1
	if seeds < 2:
		printerr("needs at least 2 seeds")
		quit(1)
		return
	print("%d nights each, seeds %d to %d. Average ± standard deviation between seeds." % [seeds, first_seed, first_seed + seeds - 1])
	print("Stalls: noticed / queued / bought.")
	_compare("1. One lantern moved", SampleNights.lantern(), seeds, first_seed)
	_compare("2. A stall moved away, then the way lit", SampleNights.far_corner(), seeds, first_seed)
	_compare("3. A stall turned around", SampleNights.facing(), seeds, first_seed)
	_compare("4. Benches moved", SampleNights.benches(), seeds, first_seed)
	_compare("5. Lanterns piled up or spread", SampleNights.piled_lanterns(), seeds, first_seed)
	_compare("6. Three whole markets", SampleNights.whole_markets(), seeds, first_seed)
	_compare("7. All the money on one idea", SampleNights.single_tricks(), seeds, first_seed)
	_corner("8. Something added to the empty corner of the street", SampleNights.corner(), seeds, first_seed)
	_in_a_row("9. Five evenings in a row, left unchanged", SampleNights.to_repeat(), seeds, first_seed)
	_compare("10. A stall in an out-of-the-way part of the largest lot", SampleNights.out_of_the_way(), seeds, first_seed)
	# Fewer nights, as each has two to four times the people.
	_in_a_row("11. Several lanes on all the land, or the same crammed into the smallest lot; from a crowd of %d" % CrowdTuning.MOST_VISITORS,
			SampleNights.large_and_crammed(), maxi(2, seeds / 5), first_seed, 9, CrowdTuning.MOST_VISITORS)
	_compare("12. Later stalls, where they are meant to be and not", SampleNights.later_stalls(), seeds, first_seed, LATER_STALLS)
	_spots("13. One more stall, of each kind in the same spots", SampleNights.spots(), seeds, first_seed)
	_in_a_row("14. Ten evenings with a strip of land, or with as much money spent on the smallest lot",
			SampleNights.land_or_more_stalls(), maxi(2, seeds / 5), first_seed, 10)
	var number := 15
	var decorations := SampleNights.decorations()
	for id in decorations:
		var samples: Array = decorations[id]
		for i: int in [0, 3]:
			_compare("%d. %s, %s" % [number, Catalogue.find(id).name, "where it is meant to be" if i == 0 else "where something else is better"],
					samples.slice(i, i + 3), seeds, first_seed)
		number += 1
	_compare("19. Ten of a decoration in one place", SampleNights.ten_of_a_kind(), seeds, first_seed)
	_compare("20. Shaved ice and potted plants, where they are meant to be and not", SampleNights.quiet_stalls(), seeds, first_seed, LAST_STALLS)
	_compare("21. The same with decorations around", SampleNights.quiet_and_decorated(), seeds, first_seed, LAST_STALLS)
	quit()


func _compare(title: String, samples: Array, seeds: int, first_seed: int, stalls := STALLS) -> void:
	print("\n%s" % title)
	print("%-31s %5s  %-20s %-20s %-20s %-11s %-10s %s" % ["", "cost", stalls[0], stalls[1], stalls[2], "takings", "mood", "seats"])
	var replays: Array[Replay] = []
	for sample: SampleNights.Sample in samples:
		var replay := Replay.new(sample.layout, seeds, first_seed)
		replays.append(replay)
		var row := "%-31s %5d  " % [sample.name, sample.cost()]
		for stall in stalls:
			if not replay.values.has(stall):
				row += "%-20s " % "-"
				continue
			row += "%-20s " % ("%2.0f / %2.0f / %2.0f±%.1f" % [
				replay.average(stall + &" noticed"), replay.average(stall + &" queued"), replay.average(stall), replay.spread(stall)])
		print(row + "%-11s %-10s %s" % [
			"%4.0f±%.0f" % [replay.average(&"takings"), replay.spread(&"takings")],
			"%.2f±%.2f" % [replay.average(&"mood"), replay.spread(&"mood")],
			"%2.0f±%.1f" % [replay.average(&"seats"), replay.spread(&"seats")]])
	for i in range(1, samples.size()):
		var sample: SampleNights.Sample = samples[i]
		if sample.watch == &"":
			continue
		var measures: Array[StringName] = [sample.watch]
		if not sample.watch in stalls and sample.watch != &"mood":
			measures.append(&"mood")
		if sample.watch == &"stay":
			measures.append(&"takings")
		for measure in measures:
			_print_change(sample.name, measure, replays[sample.against], replays[i])


## Which stall is the best buy depends on the spot.
func _spots(title: String, spots: Dictionary[String, Array], seeds: int, first_seed: int) -> void:
	print("\n%s" % title)
	print("More takings than without it / nights until the market's share has paid for it / mood.")
	var header := "%-28s" % ""
	for type: ItemType in Catalogue.all().filter(func(type: ItemType) -> bool: return type.is_stall()):
		header += "%-20s" % type.id
	print(header + "pays back first")
	for spot in spots:
		var size: Vector2i = spots[spot][2] if spots[spot].size() > 2 else Land.SMALLEST
		var without := Replay.new(SampleNights.Sample.new(spot, &"", spots[spot][0], size).layout, seeds, first_seed)
		var row := "%-28s" % spot
		var best: ItemType = null
		var fewest := INF
		for type: ItemType in Catalogue.all().filter(func(type: ItemType) -> bool: return type.is_stall()):
			var items: Array = spots[spot][0] + [[type.id] + spots[spot][1]]
			var replay := Replay.new(SampleNights.Sample.new(spot, &"", items, size).layout, seeds, first_seed)
			var more := replay.average(&"takings") - without.average(&"takings")
			var nights := type.cost * 100.0 / (more * Purse.SHARE_PERCENT) if more > 0.0 else INF
			row += "%-20s" % ("%+5.0f / %4.1f / %.2f" % [more, nights, replay.average(&"mood")])
			if nights < fewest:
				best = type
				fewest = nights
		print(row + (str(best.id) if best != null else "none"))


## What draws people into a part of the lot that has nothing to buy.
func _corner(title: String, samples: Array, seeds: int, first_seed: int) -> void:
	print("\n%s" % title)
	print("%-31s %-24s %-20s %-10s %-10s %s" % ["", "part of all time there", "strolling on paths", "rests", "takings", "mood"])
	var nothing := 0.0
	for sample: SampleNights.Sample in samples:
		var replay := Replay.new(sample.layout, seeds, first_seed, SampleNights.EMPTY_CORNER)
		var there := replay.average(&"time there")
		if nothing == 0.0:
			nothing = there
		print("%-31s %-24s %-20s %-10s %-10s %.2f" % [
			sample.name, "%4.1f%%±%.1f, %.1f times" % [there, replay.spread(&"time there"), there / nothing],
			"%.0f%%" % replay.average(&"on paths"), "%.0f" % replay.average(&"rests"),
			"%.0f" % replay.average(&"takings"), replay.average(&"mood")])


## Crowd, mood and takings of each evening, as word gets around.
func _in_a_row(title: String, samples: Array, seeds: int, first_seed: int, in_a_row := 5, crowd := WordOfMouth.USUAL) -> void:
	print("\n%s" % title)
	print("Visitors / mood / takings.")
	var header := "%-20s" % ""
	for i in in_a_row:
		header += "%-20s" % ("evening %d" % (i + 1))
	print(header + "all takings")
	var first_total := 0.0
	for sample: SampleNights.Sample in samples:
		var visitors := PackedFloat64Array()
		var moods := PackedFloat64Array()
		var takings := PackedFloat64Array()
		for sums: PackedFloat64Array in [visitors, moods, takings]:
			sums.resize(in_a_row)
		for market_seed in range(first_seed, first_seed + seeds):
			var evenings := Evenings.new(Purse.new(), NightRun.new(sample.layout), market_seed)
			evenings.crowd = crowd
			for i in in_a_row:
				evenings.open()
				var night := evenings.night_run.night
				while evenings.night_run.is_running():
					evenings.night_run.advance(NightRun.LONGEST_FRAME)
				visitors[i] += night.arrived
				moods[i] += night.average_mood()
				takings[i] += night.takings()
				evenings.go_on()
		var row := "%-20s" % sample.name
		var total := 0.0
		for i in in_a_row:
			row += "%-20s" % ("%3.0f / %.2f / %4.0f" % [visitors[i] / seeds, moods[i] / seeds, takings[i] / seeds])
			total += takings[i] / seeds
		if first_total == 0.0:
			first_total = total
			print(row + "%5.0f" % total)
		else:
			print(row + "%5.0f, %s takes %+.0f%%" % [total, samples[0].name, 100.0 * (first_total - total) / total])


func _print_change(name: String, measure: StringName, before: Replay, after: Replay) -> void:
	var from := before.average(measure)
	var to := after.average(measure)
	var spread := before.spread(measure)
	print("  -> %s, %s: %s, %s, up in %.0f%% of nights" % [
		name, measure + &" bought" if Catalogue.find(measure) != null else measure,
		"%+.0f%%" % (100.0 * (to - from) / from) if from > 0.0 else "from none to %.0f" % to,
		"%.1f times the spread" % (absf(to - from) / spread) if spread > 0.0 else "no spread to compare with",
		100.0 * after.beats(before, measure)])
