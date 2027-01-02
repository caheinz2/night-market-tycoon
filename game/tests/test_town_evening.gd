extends RefCounted
## The landmarks, and what goes on around the lot during an evening.

const LENGTH := Land.SMALLEST.y


## All of them, whatever land is bought.
func test_landmarks_stay_at_every_size() -> String:
	for art: String in ["tobacco-1", "post-box-1", "bathhouse-1", "truck-0"]:
		var plots := Town.plots().filter(func(plot: Town.Plot) -> bool: return plot.things.any(func(thing: Town.Thing) -> bool: return thing.art == art))
		if plots.size() != 1:
			return "there are %d of %s" % [plots.size(), art]
		for size in Land.sizes():
			if not Town.is_shown(plots[0], size) or not Town.is_far(plots[0]):
				return "%s isn't behind a lot of %s" % [art, size]
	return ""


## On a 1080p screen, clear of the panels along the top and of the toolbar.
func test_landmarks_are_in_sight_at_the_start() -> String:
	const WINDOW := Vector2(1920, 1080)
	var pixels := ViewCamera.first_pixel_size(WINDOW)
	var interface := main_scene_scale()
	var covered := (BuildUi.BAR_HEIGHT + BuildUi.MARGIN + ViewCamera.START_GAP) * interface
	var center := ViewCamera.first_center(WINDOW, pixels, Land.SMALLEST, covered)
	var top := (NightUi.HEIGHT + BuildUi.MARGIN) * interface
	var in_sight := Rect2(0, top, WINDOW.x, WINDOW.y - top - covered)
	# Where each is known by: the counter, the whole post box, the curved roof, the chimney's top with some of its smoke, the cab.
	var chimney := _chimney_top()
	var spots: Dictionary[String, Vector2] = {
		"the shop's counter": _on_map(Vector2(Town.SHOP.end) - Vector2(0.2, 0.3), 24.0),
		"the post box": _on_map(Vector2(Town.SHOP.end) + Vector2(0.24, -0.3), 26.0),
		"the bathhouse": _on_map(Vector2(Town.BATHHOUSE.position) + Vector2(1.5, 1.9), 40.0),
		"the smoke": chimney - Vector2(0, 16),
		"the foot of the chimney": chimney + Vector2(0, Town.CHIMNEY_HEIGHT),
		"the truck": _on_map(Vector2(Town.TRUCK.position) + Vector2(0.5, 1.8), 30.0),
	}
	for what in spots:
		var at := (spots[what] - center) * pixels + WINDOW / 2.0
		if not in_sight.has_point(at):
			return "%s is out of sight, at %s" % [what, at]
	return ""


func main_scene_scale() -> float:
	return (load("res://scripts/main.gd") as GDScript).interface_scale(Vector2i(1920, 1080))


func _on_map(at: Vector2, height: float) -> Vector2:
	return IsoGrid.point_to_screen(at - Vector2(0.5, 0.5)) - Vector2(0, height)


func _chimney_top() -> Vector2:
	return _on_map(Vector2(Town.BATHHOUSE.position) + Town.CHIMNEY, Town.CHIMNEY_HEIGHT)


## The model is made elsewhere, so the two have to agree.
func test_smoke_comes_from_the_top_of_the_chimney() -> String:
	for small: bool in [false, true]:
		var sheet := PaintedArt.image("town", small)
		var corner := IsoGrid.point_to_screen(Vector2(Town.BATHHOUSE.position)) + PaintedArt.town_offset("bathhouse-1", small)
		var at := PaintedArt.town_area("bathhouse-1", small).position + _chimney_top() - corner
		if sheet.get_pixelv(Vector2i(at * PaintedArt.detail(small))).a < 0.5:
			return "the smoke starts beside the chimney"
		if sheet.get_pixelv(Vector2i((at - Vector2(0, 7)) * PaintedArt.detail(small))).a > 0.5:
			return "the smoke starts inside the chimney"
	return ""


## Each layer is drawn as a whole, with the traffic between them.
func test_layers_keep_the_order() -> String:
	for bound: float in Surroundings.LAYERS.values():
		var behind: Array[Rect2] = []
		var before: Array[Rect2] = []
		for plot in Town.plots():
			if Town.is_far(plot):
				for thing in plot.things:
					(before if thing.area.end.x > bound else behind).append(thing.area)
		for a in behind:
			for b in before:
				if not a.intersects(b) and Town.is_behind(b, a):
					return "%s is drawn before %s" % [a, b]
	return ""


func test_trains_come_wait_and_leave() -> String:
	for length in [Land.SMALLEST.y, Land.LARGEST.y]:
		var halts := 0
		var was := INF
		for i in int(CrowdTuning.OPEN_FOR * 10):
			var at := TownEvening.train_at(i * 0.1, length)
			if was != INF and at != INF:
				if at < was:
					return "a train goes back at %.1f s" % (i * 0.1)
				if at - was > TownEvening.TRAIN_SPEED * 0.1 + 0.001:
					return "a train jumps at %.1f s" % (i * 0.1)
				if at == was and TownEvening.train_at((i - 2) * 0.1, length) != at:
					halts += 1
					if not is_equal_approx(at, TownEvening.STOPS_AT):
						return "a train stops at %s" % at
			elif at != INF and Surroundings.darkness(Vector2(-10, at), Vector2i(12, length)) < 1.0:
				return "a train appears in plain sight, at %s" % at
			elif was != INF and at == INF and Surroundings.darkness(Vector2(-10, was - TownEvening.CARS * TownEvening.CAR_LENGTH), Vector2i(12, length)) < 1.0:
				return "a train vanishes in plain sight, at %s" % was
			was = at
		if halts != TownEvening.TRAINS.size():
			return "%d trains stopped" % halts
		if was != INF:
			return "a train is still there at closing"
	return ""


## Lights would seem to flicker or stand still if the next window were where the last one was.
func test_windows_of_a_train_don_t_flicker_at_four_times_the_speed() -> String:
	const BETWEEN_DOORS := 54.0
	var fastest: int = NightRun.SPEEDS[-1]
	var a_frame := TownEvening.TRAIN_SPEED * fastest / 60.0 * IsoGrid.TILE_SIZE.x / 2.0
	return "" if a_frame < BETWEEN_DOORS / 2.0 else "a train moves %.0f units a frame" % a_frame


## Now and then, and never in a crowd. All are gone by closing, as the street then starts over.
func test_a_few_people_pass_every_evening() -> String:
	for length: int in [Land.SMALLEST.y, Land.LARGEST.y]:
		for evening in range(1, 30):
			var all := TownEvening.passers(evening, false) + TownEvening.passers(evening, true)
			var busy := 0
			for time in range(0, int(CrowdTuning.OPEN_FOR)):
				var seen := 0
				for passer in all:
					# The dark at either end doesn't count.
					if passer.is_there(time, length) and Surroundings.darkness(Vector2(-5, passer.at(time, length)), Vector2i(12, length)) < 0.7:
						seen += 1
				busy += int(seen > 0)
				if seen > 3:
					return "%d people are on the street on evening %d" % [seen, evening]
			if busy < 30 or busy > CrowdTuning.OPEN_FOR * 2.0 / 3.0:
				return "someone is on the street for %d s of evening %d" % [busy, evening]
			for passer in all:
				if passer.is_there(CrowdTuning.OPEN_FOR, length):
					return "someone is still on the street at closing on evening %d" % evening
	return ""


func test_walkers_come_and_go() -> String:
	var street := TownTraffic.new(TownTraffic.Kind.WALKERS)
	var problem := ""
	for evening in [1, 2]:
		var passers := TownEvening.passers(evening, false)
		for time in range(0, int(CrowdTuning.OPEN_FOR) + 1, 5):
			street.show_at(time, evening, Land.SMALLEST, false)
			var there := passers.filter(func(passer: TownEvening.Passer) -> bool: return passer.is_there(time, LENGTH)).size()
			if street._figures.size() != there:
				problem = "%d walkers are shown instead of %d" % [street._figures.size(), there]
	# Back to an earlier moment of another evening, with someone on the way.
	street.show_at(TownEvening.passers(1, false)[0].starts + 20.0, 1, Land.SMALLEST, false)
	if street._figures.is_empty():
		problem = "nobody walks by"
	street.show_at(0.0, 2, Land.SMALLEST, false)
	if not street._figures.is_empty():
		problem = "someone stays on from the last evening"
	street.free()
	return problem


## Each window goes on or off once at most, so nothing can flash however fast the evening goes.
func test_lights_change_in_some_homes() -> String:
	var on := 0
	var off := 0
	for plot in Town.plots():
		for thing in plot.things:
			var changes := 0
			for i in 100:
				if thing.is_lit_at((i + 1) / 100.0) != thing.is_lit_at(i / 100.0):
					changes += 1
					on += int(not thing.is_lit_at(i / 100.0))
					off += int(thing.is_lit_at(i / 100.0))
			if changes > 1:
				return "the light of %s changes %d times" % [thing.art, changes]
	return "" if on >= 5 and off >= 5 else "%d lights go on and %d off" % [on, off]


func test_the_town_follows_the_night() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var problem := _follow_a_night(main)
	main.free()
	return problem


func _follow_a_night(main: Node) -> String:
	main._process(0.1)
	if main._town_time != 0.0:
		return "the evening goes on while the player is arranging"
	main.evenings.open()
	for i in 50:
		main._process(0.1)
	if absf(main._town_time - 5.0) > 0.01:
		return "after 5 s it is %.2f s around the lot" % main._town_time
	main.night_run.toggle_pause()
	var puffs: Array[float] = main._behind._chimney._ages.duplicate()
	main._process(0.1)
	if absf(main._town_time - 5.0) > 0.01 or puffs != main._behind._chimney._ages:
		return "the town goes on during a pause"
	main.night_run.set_speed(4)
	for i in 50:
		main._process(0.1)
	if absf(main._town_time - 25.0) > 0.01:
		return "at 4× it is %.2f s instead of 25" % main._town_time
	if main._behind._traffic[0].is_empty():
		return "no train stands at the station"
	return ""
