extends RefCounted
## What stands around the lot.


func test_everything_has_a_picture_in_both_sets() -> String:
	for small: bool in [false, true]:
		var places := ArtPlaces.TOWN_SMALL if small else ArtPlaces.TOWN_FULL
		var sheet := Rect2(Vector2.ZERO, PaintedArt.image("town", small).get_size() / PaintedArt.detail(small))
		for plot in Town.plots():
			for thing in plot.things:
				if not places.has(thing.art):
					return "there is no picture of %s" % thing.art
				if not sheet.encloses(PaintedArt.town_area(thing.art, small)):
					return "%s reaches out of the sheet" % thing.art
	return ""


## Only empty corners are left out, and enough of them to be worth it.
func test_outlines_hold_the_whole_picture() -> String:
	for small: bool in [false, true]:
		var detail := PaintedArt.detail(small)
		var sheet := PaintedArt.image("town", small)
		for art: String in ["old-1", "hip-0", "station-0", "lamp-pole-2", "pine", "boards-3", "laundry-1"]:
			var outline := PaintedArt.town_outline(art, small)
			var area := PaintedArt.town_area(art, small)
			var full := 0.0
			for i in outline.size():
				full += outline[i].cross(outline[(i + 1) % outline.size()]) / 2.0
			if art in ["old-1", "station-0"] and full > area.get_area() * 0.8:
				return "the outline of %s leaves next to nothing out" % art
			for x in int(area.size.x * detail):
				for y in int(area.size.y * detail):
					var spot := (Vector2(x, y) + Vector2(0.5, 0.5)) / detail
					if sheet.get_pixelv(Vector2i(area.position * detail) + Vector2i(x, y)).a > 0.0 and not Geometry2D.is_point_in_polygon(spot, outline):
						return "%s is cut off at %s" % [art, spot]
	return ""


## Each on ground of its own, and all of it there or gone: a plot that new land cut in
## two would leave a garden without its home.
func test_plots_have_room_at_every_size() -> String:
	var plots := Town.plots().filter(func(plot: Town.Plot) -> bool: return not plot.on_lane)
	for i in plots.size():
		for j in i:
			if plots[i].cells.intersects(plots[j].cells):
				return "%s and %s overlap" % [plots[i].cells, plots[j].cells]
		for thing: Town.Thing in plots[i].things:
			# The truck stands a little over the kerb.
			if not Rect2(plots[i].cells).grow(0.21 if thing.art == "truck-0" else 0.01).encloses(thing.area):
				return "%s stands outside %s" % [thing.art, plots[i].cells]
	for size in Land.sizes():
		for plot: Town.Plot in plots:
			if plot.cells.position.x < 0 or Town.is_shown(plot, size):
				continue
			for x in range(plot.cells.position.x, plot.cells.end.x):
				for y in range(plot.cells.position.y, plot.cells.end.y):
					if Neighbourhood.is_free(Rect2i(x, y, 1, 1), size):
						return "only a part of %s is in the way of a lot of %s" % [plot.cells, size]
	return ""


func test_nearer_things_are_drawn_later() -> String:
	var grounds: Array[Rect2] = []
	for plot in Town.plots():
		var areas: Array[Rect2] = []
		for thing in plot.things:
			areas.append(thing.area)
		var wrong := _wrong_order(areas)
		if wrong != "":
			return wrong
		grounds.append(plot.things[0].area if plot.on_lane else Rect2(plot.cells))
	return _wrong_order(grounds)


func _wrong_order(areas: Array[Rect2]) -> String:
	for i in areas.size():
		for j in i:
			# Only where one is clearly behind: a hedge may share the corner of a cell with another.
			if not areas[i].intersects(areas[j]) and Town.is_behind(areas[i], areas[j]):
				return "%s is drawn after %s" % [areas[i], areas[j]]
	return ""


## The same in every row was what made the old one look like a pattern.
func test_homes_differ_from_their_neighbours() -> String:
	var homes := Town.plots().filter(func(plot: Town.Plot) -> bool: return plot.home != "")
	var kinds: Dictionary[String, int] = {}
	var ways: Dictionary[int, int] = {}
	var lit := [0, 0, 0]
	for plot: Town.Plot in homes:
		kinds[plot.home] = kinds.get(plot.home, 0) + 1
		ways[plot.facing] = ways.get(plot.facing, 0) + 1
		for i in lit.size():
			lit[i] += int(plot.things.any(func(thing: Town.Thing) -> bool: return thing.art.begins_with(plot.home + "-") and thing.is_lit_at(i * 0.5)))
		for other: Town.Plot in homes:
			var away := (plot.things[0].area.get_center() - other.things[0].area.get_center()).length()
			if other != plot and other.home == plot.home and other.facing == plot.facing and away < 4.0:
				return "two of %s stand side by side at %s" % [plot.home, plot.cells]
	for home in Town.HOMES:
		if kinds.get(home, 0) < homes.size() / 20:
			return "there are only %d of %s among %d" % [kinds.get(home, 0), home, homes.size()]
	for facing in 4:
		if ways.get(facing, 0) < homes.size() / 10:
			return "only %d of %d homes face %d" % [ways.get(facing, 0), homes.size(), facing]
	for count: int in lit:
		if count <= homes.size() / 3 or count >= homes.size() * 3 / 4:
			return "%s of %d homes are lit at the start, halfway and at closing" % [lit, homes.size()]
	return ""


## On no lot, from its middle to its edges.
func test_nothing_hides_the_lot() -> String:
	const STEP := 0.25
	var around := Surroundings.new(true, Land.SMALLEST)
	var sheet := PaintedArt.image("town", false)
	var problem := ""
	for size in Land.sizes():
		around.show_lot(size)
		for piece in around._pieces:
			var area := Rect2(piece.at, piece.source.size)
			for i in int(maxi(size.x, size.y) / STEP) + 1:
				# Only the two near sides need a look: what hides the rest hides them too, or stands on it.
				for spot: Vector2 in [Vector2(minf(i * STEP, size.x), size.y), Vector2(size.x, minf(i * STEP, size.y))]:
					var at := IsoGrid.point_to_screen(spot - Vector2(0.5, 0.5))
					if area.has_point(at) and sheet.get_pixelv(Vector2i((piece.source.position + at - piece.at) * PaintedArt.FULL_DETAIL)).a > 0.5:
						problem = "something covers the edge of a lot of %s at %s" % [size, spot]
	around.free()
	return problem


## None hangs in the air where land was bought.
func test_wires_hang_between_poles_that_are_there() -> String:
	for size in Land.sizes():
		var shown: Array[Vector2] = []
		for plot in Town.plots():
			if plot.on_lane and plot.things[0].art.contains("pole") and Town.is_shown(plot, size):
				shown.append(plot.things[0].at)
		for near: bool in [false, true]:
			var around := Surroundings.new(near, size)
			for line in Town.lines():
				for pole in line.poles:
					if around._has_pole(pole) and not pole in shown:
						around.free()
						return "a wire hangs from %s beside a lot of %s" % [pole, size]
			around.free()
	return ""


func test_wires_end_on_the_homes_they_belong_to() -> String:
	for small: bool in [false, true]:
		var detail := PaintedArt.detail(small)
		var sheet := PaintedArt.image("town", small)
		for wire in Town.home_wires():
			for plot in Town.plots():
				for thing in plot.things:
					if plot.home == "" or not thing.art.begins_with(plot.home + "-") or thing.area.get_center() != wire.home:
						continue
					var end := IsoGrid.point_to_screen(wire.home - Vector2(0.5, 0.5)) - Vector2(0, wire.height)
					var corner := IsoGrid.point_to_screen(thing.at - Vector2(0.5, 0.5)).round() + PaintedArt.town_offset(thing.art, small)
					var in_sheet := PaintedArt.town_area(thing.art, small).position + end - corner
					if sheet.get_pixelv(Vector2i(in_sheet * detail)).a < 0.5:
						return "the wire to %s at %s ends in the air" % [thing.art, plot.cells]
	return ""


## Otherwise one half would be squeezed to half its size in a small window.
func test_both_halves_follow_the_view() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var problem := ""
	for small: bool in [true, false, true]:
		main.camera.detail_changed.emit(small)
		for half: Surroundings in [main._behind, main._in_front]:
			if half._small != small:
				problem = "a half of the surroundings keeps the wrong pictures"
	main.free()
	return problem
