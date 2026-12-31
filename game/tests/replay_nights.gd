extends SceneTree
## Prints how the sample layouts do; see tools/replay-nights.sh.

const Replay := preload("res://tests/replay.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const STALLS: Array[StringName] = [&"yakitori", &"ramen", &"goldfish"]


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
	quit()


func _compare(title: String, samples: Array, seeds: int, first_seed: int) -> void:
	print("\n%s" % title)
	print("%-31s %5s  %-20s %-20s %-20s %-11s %-10s %s" % ["", "cost", "yakitori", "ramen", "goldfish", "takings", "mood", "seats"])
	var replays: Array[Replay] = []
	for sample: SampleNights.Sample in samples:
		var replay := Replay.new(sample.layout, seeds, first_seed)
		replays.append(replay)
		var row := "%-31s %5d  " % [sample.name, sample.cost()]
		for stall in STALLS:
			row += "%-20s " % ("%2.0f / %2.0f / %2.0f±%.1f" % [
				replay.average(stall + &" noticed"), replay.average(stall + &" queued"), replay.average(stall), replay.spread(stall)])
		print(row + "%-11s %-10s %s" % [
			"%4.0f±%.0f" % [replay.average(&"takings"), replay.spread(&"takings")],
			"%.2f±%.2f" % [replay.average(&"mood"), replay.spread(&"mood")],
			"%2.0f±%.1f" % [replay.average(&"seats"), replay.spread(&"seats")]])
	for i in range(1, samples.size()):
		var sample: SampleNights.Sample = samples[i]
		var measures: Array[StringName] = [sample.watch]
		if not sample.watch in STALLS:
			measures.append(&"mood")
		for measure in measures:
			_print_change(sample.name, measure, replays[sample.against], replays[i])


func _print_change(name: String, measure: StringName, before: Replay, after: Replay) -> void:
	var from := before.average(measure)
	var to := after.average(measure)
	var spread := before.spread(measure)
	print("  -> %s, %s: %s, %s, up in %.0f%% of nights" % [
		name, measure + &" bought" if measure in STALLS else measure,
		"%+.0f%%" % (100.0 * (to - from) / from) if from > 0.0 else "from none to %.0f" % to,
		"%.1f times the spread" % (absf(to - from) / spread) if spread > 0.0 else "no spread to compare with",
		100.0 * after.beats(before, measure)])
