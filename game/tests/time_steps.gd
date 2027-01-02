extends SceneTree
## Times the steps of busy evenings in which something changes every second; see
## tools/time-steps.sh.

const SampleNights := preload("res://tests/sample_nights.gd")
const FROM := 60.0
const UNTIL := 150.0
const EVERY := 5
## Each evening is played this often, and the quickest time of each step counts:
## the steps are the same each time, and other programs only ever slow them down.
const TIMES := 3


func _init() -> void:
	var lanes := SampleNights.large_and_crammed()
	print("Milliseconds for a step of the rules, from %.0f to %.0f s, with a change every second." % [FROM, UNTIL])
	print("%-22s %6s %6s  %-21s %-21s %s" % ["", "stalls", "people", "with a change", "the four after it", "nothing changed"])
	print("%-22s %6s %6s  %-21s %-21s %s" % ["", "", "", "middle / 95% / most", "middle / 95% / most", "middle / 95% / most"])
	_time("lanes, 12×12", lanes[0].layout)
	_time("cluttered, 12×12", _cluttered(Land.SMALLEST))
	_time("lanes, 20×20", lanes[1].layout)
	_time("cluttered, 20×20", _cluttered(Land.LARGEST))
	quit()


func _time(name: String, layout: MarketLayout) -> void:
	# The lanes have only the first three kinds of stall.
	for type in Catalogue.all():
		if type.is_stall() and not layout.items().any(func(item: PlacedItem) -> bool: return item.type == type):
			_place_anywhere(layout, type.id)
	var busy := PackedFloat64Array()
	var calm := PackedFloat64Array()
	var people := 0
	for i in TIMES:
		people = _play(layout.copy(), true, busy)
		_play(layout.copy(), false, calm)
	var changed := PackedFloat64Array()
	var after := PackedFloat64Array()
	for i in busy.size():
		(changed if i % EVERY == 0 else after).append(busy[i])
	var stalls := layout.items().filter(func(item: PlacedItem) -> bool: return item.type.is_stall()).size()
	print("%-22s %6d %6d  %-21s %-21s %s" % [name, stalls, people, _sum_up(changed), _sum_up(after), _sum_up(calm)])


## Fills in the quickest times so far, and returns how many people were there at most.
func _play(layout: MarketLayout, changes: bool, quickest: PackedFloat64Array) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# As the game does it, with what it does between steps.
	var night_run := NightRun.new(layout)
	night_run.open(rng, Land.most_visitors(layout.size) - WordOfMouth.USUAL)
	var night := night_run.night
	while night.time() < FROM:
		night_run.advance(CrowdTuning.STEP)
	var most := 0
	var i := 0
	while night.time() < UNTIL:
		if changes and i % EVERY == 0:
			_change(layout, night, rng)
		var started := Time.get_ticks_usec()
		night_run.advance(CrowdTuning.STEP)
		var took := (Time.get_ticks_usec() - started) / 1000.0
		if i == quickest.size():
			quickest.append(took)
		quickest[i] = minf(quickest[i], took)
		most = maxi(most, night.visitors.size())
		i += 1
	return most


## Places, moves, turns or removes something, mostly right where people are.
func _change(layout: MarketLayout, night: MarketNight, rng: RandomNumberGenerator) -> void:
	var before := layout.version
	while layout.version == before:
		var items := layout.items()
		var item := items[rng.randi_range(0, items.size() - 1)]
		var near := night.visitors[rng.randi_range(0, night.visitors.size() - 1)].cell()
		var cell := near + Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
		match rng.randi_range(0, 3):
			0:
				layout.place(Catalogue.all()[rng.randi_range(0, Catalogue.all().size() - 1)].id, cell, rng.randi_range(0, 3))
			1:
				layout.move(item.id, cell, rng.randi_range(0, 3))
			2:
				layout.turn(item.id)
			3:
				layout.remove(item.id)


## Things of every kind all over the lot, with just enough room left to walk. Decorations
## come on top, so that there are as many stalls as before there were any.
func _cluttered(size: Vector2i) -> MarketLayout:
	var layout := MarketLayout.new(size)
	var decorations := Catalogue.all().filter(func(type: ItemType) -> bool: return type.kind == ItemType.Kind.DECORATION)
	var types := Catalogue.all().filter(func(type: ItemType) -> bool: return type.kind != ItemType.Kind.DECORATION)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	@warning_ignore("integer_division")
	for i in size.x * size.y * 2 / 5:
		var cell := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		# The gate has to lead somewhere.
		if cell.x > 2 or absi(cell.y - 5) > 2:
			layout.place(types[i % types.size()].id, cell, rng.randi_range(0, 3))
	@warning_ignore("integer_division")
	for i in size.x * size.y / 10:
		layout.place(decorations[i % decorations.size()].id, Vector2i(rng.randi_range(3, size.x - 1), rng.randi_range(0, size.y - 1)))
	return layout


func _place_anywhere(layout: MarketLayout, type: StringName) -> void:
	for y in range(layout.size.y - 1, -1, -1):
		for x in layout.size.x:
			for facing in 4:
				var ahead := Vector2i(x, y) + Facing.ahead(facing)
				if layout.is_walkable(ahead) and layout.place(type, Vector2i(x, y), facing) != 0:
					return


func _sum_up(times: PackedFloat64Array) -> String:
	var sorted := times.duplicate()
	sorted.sort()
	return "%4.1f / %4.1f / %4.1f" % [sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[-1]]
