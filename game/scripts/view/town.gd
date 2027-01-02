class_name Town
extends RefCounted
## What stands around the lot and where: homes with their gardens, the station, poles and what
## people leave in the lanes. Only for looks. Surroundings draws it.
##
## All of it is laid out once, whatever the size of the lot, so nothing moves when land is bought:
## ask is_shown() which plots are there at a size. The land between the lanes is divided into uneven
## plots, and each gets a home that mostly faces a lane, and things in what is left as its garden.

## Any other number gives another town.
const SEED := 8
const REACH := Rect2i(0, -28, 47, 78)
## No plot crosses these lines, along x or y. They are where land for sale can end, so
## a plot is either in its way or not.
const LAND_ENDS: Array[int] = [Land.SMALLEST.x + Land.STRIP, Land.SMALLEST.x + 2 * Land.STRIP, Land.LARGEST.x + Land.STRIP]
## How long the front of each home is, in cells. All are two cells deep.
const HOMES: Dictionary[String, int] = {"old": 3, "tall": 3, "tin": 2, "row": 4, "hip": 3, "narrow": 2}
const HOME_DEPTH := 2
## How many of the homes have a light on.
const LIT := 0.6
## How many plots have no home.
const EMPTY := 0.06
## Where a wire is tied to a pole.
const WIRE_HEIGHT := 100.0
## And to a home: just under the middle of its ridge, which shows from every side.
const RIDGES: Dictionary[String, float] = {"old": 58.0, "tall": 69.0, "tin": 41.0, "row": 47.0, "hip": 54.0, "narrow": 64.0}
## Cells a wire from a pole to a home may bridge.
const WIRE_REACH := 6.0
## The landmarks are where the view at the start shows them on the smallest lot, and no land is ever for sale.
const SHOP := Rect2i(5, -4, 2, 2)
const BATHHOUSE := Rect2i(8, -4, 4, 2)
## Kept free of homes, or the next one would hide the foot of the chimney.
const YARD := Rect2i(12, -4, 1, 2)
const TRUCK := Rect2i(-4, 8, 1, 2)
## Where smoke leaves the bathhouse, from the corner of its first cell: along x and y in cells, and
## how high. The same as CHIMNEY in tools/art/landmarks.py.
const CHIMNEY := Vector2(112, 50) / 32.0
const CHIMNEY_HEIGHT := 102.0
## Between the tracks. The wires hang from them over the middle of each track.
const MASTS := -11
const TRACK_WIRE := 66.0
## Of the homes that are lit when the market opens, how many put out their light during the evening, and
## of the dark ones, how many get one.
const TURN_IN := 0.25
const COME_HOME := 0.35


class Thing:
	## Its name in town.png.
	var art: String
	## The ground it stands on, in cells, with the corner of cell (0, 0) at (0, 0).
	var area: Rect2
	## The middle of the first cell of its picture.
	var at: Vector2
	## When its windows are lit, as a part of the evening from 0 to 1. Until 1 is for the whole night, and until
	## 0 never.
	var lit_from := 0.0
	var lit_until := 1.0

	func _init(p_art: String, p_area: Rect2, p_at: Vector2, is_lit := true) -> void:
		art = p_art
		area = p_area
		at = p_at
		lit_until = 1.0 if is_lit else 0.0

	## As the shader in Surroundings has it.
	func is_lit_at(evening: float) -> bool:
		return evening >= lit_from and (evening < lit_until or lit_until == 1.0)


class Plot:
	var cells: Rect2i
	## From the back to the front.
	var things: Array[Thing] = []
	## Beside a lane instead of between them.
	var on_lane := false
	var home := ""
	var facing := 0

	func _init(p_cells: Rect2i) -> void:
		cells = p_cells


## Poles in a row with wires from each to the next.
class Line:
	## Where they stand, as Thing.at.
	var poles: Array[Vector2] = []


## From a home to the nearest pole.
class HomeWire:
	## Both as Thing.at.
	var pole: Vector2
	var home: Vector2
	var height: float


static var _plots: Array[Plot] = []
static var _lines: Array[Line] = []
static var _home_wires: Array[HomeWire] = []


## From the back to the front.
static func plots() -> Array[Plot]:
	_lay_out()
	return _plots


static func lines() -> Array[Line]:
	_lay_out()
	return _lines


static func home_wires() -> Array[HomeWire]:
	_lay_out()
	return _home_wires


## Whether there is room for it beside a lot of this size.
static func is_shown(plot: Plot, lot: Vector2i) -> bool:
	if plot.cells.end.x <= 0:
		return true  # Across the street, where the lot never reaches.
	if plot.on_lane:
		return not Neighbourhood.is_kept_clear(plot.cells.position, lot)
	return Neighbourhood.is_free(plot.cells, lot)


## Whether it belongs behind the lot, or in front of it.
static func is_far(plot: Plot) -> bool:
	return plot.cells.end.x <= 0 or plot.cells.end.y <= 0


static func _lay_out() -> void:
	if not _plots.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var made := _divide(rng)
	for plot in made:
		_build_on(plot, made, rng)
	_put_up_poles(made)
	_add_landmarks(made)
	_leave_things_in_lanes(made, rng)
	_cross_the_street(made)
	_keep_hours(made)
	for plot in made:
		var areas: Array[Rect2] = []
		for thing in plot.things:
			areas.append(thing.area)
		var things: Array[Thing] = []
		for i in back_to_front(areas):
			things.append(plot.things[i])
		plot.things = things
	var grounds: Array[Rect2] = []
	for plot in made:
		grounds.append(plot.things[0].area if plot.on_lane else Rect2(plot.cells))
	for i in back_to_front(grounds):
		_plots.append(made[i])


## The order to draw things in that stand on these areas. Going by their middles alone would
## put a long home in front of a small thing beside its far end.
static func back_to_front(areas: Array[Rect2]) -> Array[int]:
	var order: Array[int] = []
	var seen: Dictionary[int, bool] = {}
	for i in areas.size():
		_add_after_those_behind(i, areas, seen, order)
	return order


static func _add_after_those_behind(i: int, areas: Array[Rect2], seen: Dictionary[int, bool], order: Array[int]) -> void:
	if seen.has(i):
		return
	seen[i] = true
	for j in areas.size():
		if not seen.has(j) and is_behind(areas[j], areas[i]):
			_add_after_those_behind(j, areas, seen, order)
	order.append(i)


## False as well where neither can hide the other.
static func is_behind(a: Rect2, b: Rect2) -> bool:
	const TOUCH := 0.01
	var first := a.end.x <= b.position.x + TOUCH or a.end.y <= b.position.y + TOUCH
	var second := b.end.x <= a.position.x + TOUCH or b.end.y <= a.position.y + TOUCH
	if first == second:
		return not first and a.get_center().x + a.get_center().y < b.get_center().x + b.get_center().y
	return first


# The plots

static func _divide(rng: RandomNumberGenerator) -> Array[Plot]:
	var made: Array[Plot] = []
	var open: Dictionary[Vector2i, bool] = {}
	for y in range(REACH.position.y, REACH.end.y):
		for x in range(REACH.position.x, REACH.end.x):
			if Neighbourhood.is_free(Rect2i(x, y, 1, 1), Land.SMALLEST) and not [SHOP, BATHHOUSE, YARD].any(func(taken: Rect2i) -> bool: return taken.has_point(Vector2i(x, y))):
				open[Vector2i(x, y)] = true
	for y in range(REACH.position.y, REACH.end.y):
		for x in range(REACH.position.x, REACH.end.x):
			if not open.has(Vector2i(x, y)):
				continue
			var size := Vector2i(rng.randi_range(3, 5), rng.randi_range(3, 4))
			var wide := 1
			while wide < size.x and open.has(Vector2i(x + wide, y)) and not _ends_at(x + wide, y):
				wide += 1
			# A single cell left over is no use to anyone.
			if open.has(Vector2i(x + wide, y)) and not _ends_at(x + wide, y) \
					and (not open.has(Vector2i(x + wide + 1, y)) or _ends_at(x + wide + 1, y)):
				wide += 1
			var deep := 1
			while deep < size.y and not (y + deep in LAND_ENDS) and _is_row_open(x, y + deep, wide, open):
				deep += 1
			var plot := Plot.new(Rect2i(x, y, wide, deep))
			made.append(plot)
			for a in wide:
				for b in deep:
					open.erase(Vector2i(x + a, y + b))
	return made


static func _is_row_open(x: int, y: int, wide: int, open: Dictionary[Vector2i, bool]) -> bool:
	for a in wide:
		if not open.has(Vector2i(x + a, y)):
			return false
	return true


## Far behind the lot no land is for sale.
static func _ends_at(x: int, y: int) -> bool:
	return y >= -Neighbourhood.CLEAR_FAR and x in LAND_ENDS


static func _build_on(plot: Plot, all: Array[Plot], rng: RandomNumberGenerator) -> void:
	var free: Dictionary[Vector2i, bool] = {}
	for x in plot.cells.size.x:
		for y in plot.cells.size.y:
			free[plot.cells.position + Vector2i(x, y)] = true
	var home := Rect2i()
	if rng.randf() >= EMPTY:
		home = _choose_home(plot, all, rng)
	if plot.home != "":
		_add(plot, "%s-%d" % [plot.home, plot.facing], home, rng.randf() < LIT)
		for cell: Vector2i in free.keys():
			if home.has_point(cell):
				free.erase(cell)
	_fence_in(plot, free, rng)
	if plot.home == "" and plot.cells.size.x >= 3 and plot.cells.size.y >= 3:
		_leave_empty(plot, all, free, rng)
	else:
		_plant(plot, home, free, rng)


## Picks a home that fits, and stands unlike those around it. Gives the cells it takes.
static func _choose_home(plot: Plot, all: Array[Plot], rng: RandomNumberGenerator) -> Rect2i:
	var best := 0.0
	var size := Vector2i.ZERO
	# What each home would lose here by being like those nearby, facing any way or the same one.
	var alike: Dictionary[String, float] = {}
	for other in all:
		var away := Vector2(other.cells.get_center() - plot.cells.get_center()).length()
		if other.home != "" and away < 11.0:
			var loss := 3.0 if away < 6.0 else 1.0
			alike[other.home] = alike.get(other.home, 0.0) + loss
			var same_way := "%s-%d" % [other.home, other.facing]
			alike[same_way] = alike.get(same_way, 0.0) + 0.8 * loss
	var on_lane: Array[bool] = []
	for facing in 4:
		on_lane.append(_has_lane(plot.cells, facing))
	for home in HOMES:
		for facing in 4:
			var needs := Vector2i(HOMES[home], HOME_DEPTH)
			if Facing.ahead(facing).x != 0:
				needs = Vector2i(needs.y, needs.x)
			if needs.x > plot.cells.size.x or needs.y > plot.cells.size.y:
				continue
			# Fronts toward the viewer are nicer to look at, but all alike they would look lined up.
			var score := 10.0 + rng.randf() * 1.6 + (2.0 if on_lane[facing] else 0.0) \
					+ (0.6 if facing in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT] else 0.0) + 0.25 * HOMES[home]
			score -= alike.get(home, 0.0) + alike.get("%s-%d" % [home, facing], 0.0)
			if score > best:
				best = score
				size = needs
				plot.home = home
				plot.facing = facing
	if plot.home == "":
		return Rect2i()
	var spare := plot.cells.size - size
	return Rect2i(plot.cells.position + Vector2i(rng.randi_range(0, spare.x), rng.randi_range(0, spare.y)), size)


static func _has_lane(cells: Rect2i, facing: int) -> bool:
	var ahead := Facing.ahead(facing)
	var middle := cells.get_center()
	var outside := Vector2i(
			middle.x if ahead.x == 0 else (cells.end.x if ahead.x > 0 else cells.position.x - 1),
			middle.y if ahead.y == 0 else (cells.end.y if ahead.y > 0 else cells.position.y - 1))
	# Homes beside the lot turn to the lane around it, across the grass.
	return Neighbourhood.ground_at(outside, Land.SMALLEST) != GroundArt.Kind.YARD


## A hedge or a fence along the sides that are on a lane, with a way in.
static func _fence_in(plot: Plot, free: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	var with: String = ["hedge", "boards", "hedge", "boards", ""][rng.randi_range(0, 4)]
	if with == "" or plot.home == "":
		return
	for facing in 4:
		if not _has_lane(plot.cells, facing):
			continue
		var ahead := Facing.ahead(facing)
		var edge: Array[Vector2i] = []
		for cell in free:
			if not plot.cells.has_point(cell + ahead):
				edge.append(cell)
		if edge.size() < 3:
			continue  # A single piece would fence nothing in.
		var way_in := rng.randi_range(0, edge.size() - 1)
		for i in edge.size():
			if i != way_in:
				var corner := Vector2(edge[i])
				var strip := Rect2(corner + Vector2(0.8 * maxi(0, ahead.x), 0.8 * maxi(0, ahead.y)), Vector2(1.0 if ahead.x == 0 else 0.2, 1.0 if ahead.y == 0 else 0.2))
				plot.things.append(Thing.new("%s-%d" % [with, facing], strip, corner + Vector2(0.5, 0.5)))


## A garden: washing, something that grows, and what people keep outside.
static func _plant(plot: Plot, home: Rect2i, free: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.4 and plot.home != "":
		_add_long(plot, "laundry", free, rng)
	if rng.randf() < 0.3:
		for i in 2:
			_add_long(plot, "beds", free, rng)
	var kinds: Array[String] = ["tree", "pine", "bush", "pots", "tree", "pump", "crates", "bucket", "bush", "bicycle-%d" % rng.randi_range(0, 3), "pots"]
	var wanted := ceili(free.size() * rng.randf_range(0.4, 0.75))
	for cell in _shuffled(free.keys(), rng):
		if wanted == 0:
			return
		wanted -= 1
		var kind: String = kinds.pop_at(mini(rng.randi_range(0, 5), kinds.size() - 1)) if not kinds.is_empty() else "reeds"
		# People keep their pots by the wall.
		if kind == "pots" and not home.grow(1).has_point(cell):
			kind = "bush"
		_add_small(plot, kind, cell)
		free.erase(cell)


static func _leave_empty(plot: Plot, all: Array[Plot], free: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	var middle := plot.cells.position + (plot.cells.size - Vector2i(2, 2)) / 2
	# One such heap is a find, and two in sight look like a building site.
	var has_pipes := all.any(func(other: Plot) -> bool: return other.things.any(func(thing: Thing) -> bool: return thing.art.begins_with("pipes")))
	var what := "big-tree" if has_pipes or plot.cells.position.y < 0 else "pipes-%d" % rng.randi_range(0, 1)
	_add(plot, what, Rect2i(middle, Vector2i(2, 2)))
	for cell: Vector2i in free.keys():
		if not Rect2i(middle, Vector2i(2, 2)).has_point(cell) and rng.randf() < 0.55:
			_add_small(plot, "reeds" if rng.randf() < 0.7 else "bush", cell)


## Something two cells long, or for beds a row of two, wherever there is room.
static func _add_long(plot: Plot, kind: String, free: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	for cell in _shuffled(free.keys(), rng):
		for facing: int in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT]:
			var next := cell + (Vector2i(1, 0) if facing == Facing.DOWN_LEFT else Vector2i(0, 1))
			if not free.has(next):
				continue
			free.erase(cell)
			free.erase(next)
			if kind == "beds":
				_add(plot, "beds-%d" % facing, Rect2i(cell, Vector2i.ONE))
				_add(plot, "beds-%d" % facing, Rect2i(next, Vector2i.ONE))
			else:
				_add(plot, "%s-%d" % [kind, facing], Rect2i(cell, next - cell + Vector2i.ONE))
			return


## Array.shuffle() doesn't take a seed.
static func _shuffled(cells: Array[Vector2i], rng: RandomNumberGenerator) -> Array[Vector2i]:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var cell := cells[i]
		cells[i] = cells[j]
		cells[j] = cell
	return cells


static func _add(plot: Plot, art: String, cells: Rect2i, is_lit := true) -> void:
	plot.things.append(Thing.new(art, cells, Vector2(cells.position) + Vector2(0.5, 0.5), is_lit))


## Leaves the sides of its cell to a hedge.
static func _add_small(plot: Plot, art: String, cell: Vector2i) -> void:
	plot.things.append(Thing.new(art, Rect2(Vector2(cell) + Vector2(0.2, 0.2), Vector2(0.6, 0.6)), Vector2(cell) + Vector2(0.5, 0.5)))


# The lanes

static func _put_up_poles(made: Array[Plot]) -> void:
	# Each row: where it starts, the step to the next pole, how many, and the way its lamps hang.
	# They stand at the side of a lane, a third of a cell from its middle.
	_add_line(made, Vector2(-0.5, -27.5), Vector2(0, 6), 13, Facing.UP_LEFT)
	_add_line(made, Vector2(18.5, 13.83), Vector2(6, 0), 5, Facing.UP_RIGHT)
	_add_line(made, Vector2(16.5, -1.83), Vector2(6.5, 0), 5, Facing.DOWN_LEFT)
	_add_line(made, Vector2(6.83, 17.5), Vector2(0, 6), 3, Facing.UP_LEFT)
	_add_line(made, Vector2(9.17, 32.5), Vector2(0, 6), 3, Facing.DOWN_RIGHT)
	_add_line(made, Vector2(3.5, -8.83), Vector2(6, 0), 2, Facing.DOWN_LEFT)
	_add_line(made, Vector2(12.5, -12.83), Vector2(6, 0), 3, Facing.DOWN_LEFT)
	_add_line(made, Vector2(20.17, 17.5), Vector2(0, 6), 2, Facing.DOWN_RIGHT)
	_add_line(made, Vector2(23.5, 27.83), Vector2(6, 0), 4, Facing.UP_RIGHT)
	for plot in made:
		if plot.home == "":
			continue
		var middle := plot.things[0].area.get_center()
		var best := Vector2.INF
		for line in _lines:
			for pole in line.poles:
				if pole.distance_to(middle) < minf(WIRE_REACH, best.distance_to(middle)):
					best = pole
		if best != Vector2.INF:
			var wire := HomeWire.new()
			wire.pole = best
			wire.home = middle
			wire.height = RIDGES[plot.home]
			_home_wires.append(wire)


static func _add_line(made: Array[Plot], from: Vector2, step: Vector2, count: int, lamps: int) -> void:
	var line := Line.new()
	for i in count:
		var at := from + step * i
		line.poles.append(at)
		var art := "lamp-pole-%d" % lamps if i % 2 == 1 else "pole-%d" % (Facing.DOWN_LEFT if step.x != 0.0 else Facing.DOWN_RIGHT)
		_add_beside_lane(made, art, at, 0.06)
	_lines.append(line)


static func _leave_things_in_lanes(made: Array[Plot], rng: RandomNumberGenerator) -> void:
	for lane in Neighbourhood.LANES:
		var runs_along_x := lane.size.x > lane.size.y
		var spot := rng.randi_range(1, 4)
		while spot < maxi(lane.size.x, lane.size.y) - 1:
			var side := 0.24 if rng.randf() < 0.5 else -0.24
			var at := Vector2(lane.position) + Vector2(0.5, 0.5) + (Vector2(spot, side) if runs_along_x else Vector2(side, spot))
			var way := (Facing.DOWN_LEFT if runs_along_x else Facing.DOWN_RIGHT) + 2 * rng.randi_range(0, 1)
			var what: String = ["bicycle-%d" % way, "dustbin-%d" % (way % 2), "bucket", "bicycle-%d" % way][rng.randi_range(0, 3)]
			if not _is_taken(made, at):
				_add_beside_lane(made, what, at, 0.2)
			spot += rng.randi_range(4, 8)


static func _is_taken(made: Array[Plot], at: Vector2) -> bool:
	return made.any(func(plot: Plot) -> bool: return plot.on_lane and plot.things[0].at.distance_to(at) < 1.0)


static func _add_beside_lane(made: Array[Plot], art: String, at: Vector2, half: float) -> void:
	var plot := Plot.new(Rect2i(Vector2i(at.floor()), Vector2i.ONE))
	plot.on_lane = true
	plot.things.append(Thing.new(art, Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), at))
	made.append(plot)


static func _add_landmarks(made: Array[Plot]) -> void:
	_stand(made, "tobacco-1", SHOP)
	_stand(made, "bathhouse-1", BATHHOUSE)
	_stand(made, "crates", Rect2i(YARD.position, Vector2i.ONE))
	_stand(made, "reeds", Rect2i(YARD.position + Vector2i(0, 1), Vector2i.ONE))
	# Close to the kerb, so that it is parked and not in the way.
	var truck := Plot.new(TRUCK)
	truck.things.append(Thing.new("truck-0", Rect2(Vector2(TRUCK.position) - Vector2(0.2, 0), TRUCK.size), Vector2(TRUCK.position) + Vector2(0.3, 0.5)))
	made.append(truck)
	# On the corner, where the lane comes past the counter.
	_add_beside_lane(made, "post-box-1", Vector2(SHOP.end) + Vector2(0.24, -0.3), 0.2)


## Has numbers of its own, so that other hours don't mean another town.
static func _keep_hours(made: Array[Plot]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for plot in made:
		for thing in plot.things:
			if not HOMES.has(thing.art.get_slice("-", 0)):
				continue
			if thing.lit_until == 1.0 and rng.randf() < TURN_IN:
				thing.lit_until = rng.randf_range(0.3, 0.95)
			elif thing.lit_until == 0.0 and rng.randf() < COME_HOME:
				thing.lit_from = rng.randf_range(0.08, 0.8)
				thing.lit_until = 1.0


# Across the street. Nothing is for sale there, so each place is given by hand.

static func _cross_the_street(made: Array[Plot]) -> void:
	_stand(made, "station-0", Rect2i(-8, 2, 2, 7))
	for y in range(-8, 20, 2):
		_stand(made, "platform-roof-0" if y >= 0 and y < 6 else "platform-0", Rect2i(-9, y, 1, 2))
	for y in range(-26, 44):
		_stand(made, "railing-0", Rect2i(-14, y, 1, 1))
	for y in range(-26, 44, 7):
		_stand(made, "mast-0", Rect2i(MASTS, y, 1, 1))
	# Beside the station.
	for spot: Array in [
			["bicycle-0", Vector2i(-7, 9)], ["bicycle-0", Vector2i(-6, 9)], ["crates", Vector2i(-8, 1)], ["bicycle-1", Vector2i(-6, 0)],
			["tree", Vector2i(-6, -2)], ["pine", Vector2i(-7, 0)], ["bush", Vector2i(-8, -1)], ["tree", Vector2i(-7, -4)], ["bush", Vector2i(-6, -5)],
			["reeds", Vector2i(-8, 10)], ["reeds", Vector2i(-7, 12)], ["bush", Vector2i(-8, 14)], ["reeds", Vector2i(-6, 15)], ["reeds", Vector2i(-8, 16)],
			["tree", Vector2i(-7, 18)], ["reeds", Vector2i(-6, 19)], ["pump", Vector2i(-6, 24)], ["bush", Vector2i(-8, 24)],
			["tree", Vector2i(-6, 29)], ["pots", Vector2i(-7, 29)], ["tree", Vector2i(-7, -9)], ["pots", Vector2i(-6, -10)], ["tree", Vector2i(-7, -18)]]:
		_stand(made, spot[0], Rect2i(spot[1], Vector2i.ONE))
	_stand(made, "big-tree", Rect2i(-8, 20, 2, 2))
	for home: Array in [["row-0", Vector2i(-8, -15), 4, true], ["tin-0", Vector2i(-8, 26), 2, true], ["old-0", Vector2i(-8, 31), 3, false],
			["narrow-0", Vector2i(-8, -7), 2, false], ["tall-0", Vector2i(-8, -22), 3, true]]:
		_stand(made, home[0], Rect2i(home[1], Vector2i(HOME_DEPTH, home[2])), home[3])
	# Beyond the tracks: farms among their fields.
	for home: Array in [["old-0", Rect2i(-17, 3, 2, 3), true], ["tin-1", Rect2i(-18, 7, 2, 2), false], ["hip-0", Rect2i(-17, 19, 2, 3), true],
			["narrow-0", Rect2i(-23, 3, 2, 2), true], ["tall-0", Rect2i(-24, -8, 2, 3), true], ["tin-0", Rect2i(-17, 32, 2, 2), true]]:
		_stand(made, home[0], home[1], home[2])
	for at: Vector2i in [Vector2i(-20, 3), Vector2i(-17, 9), Vector2i(-23, 9), Vector2i(-23, -14), Vector2i(-23, 19), Vector2i(-24, 14)]:
		_stand(made, "big-tree", Rect2i(at, Vector2i(2, 2)))
	for at: Vector2i in [Vector2i(-15, -7), Vector2i(-15, 1), Vector2i(-16, -19), Vector2i(-15, 11), Vector2i(-15, 18), Vector2i(-19, 1), Vector2i(-22, 1), Vector2i(-15, 31), Vector2i(-22, 21)]:
		_stand(made, "tree", Rect2i(at, Vector2i.ONE))
	for y in range(-20, 36, 3):
		_stand(made, "reeds" if y % 2 == 0 else "bush", Rect2i(-15 - posmod(y, 2), y, 1, 1))


static func _stand(made: Array[Plot], art: String, cells: Rect2i, is_lit := true) -> void:
	if made.any(func(plot: Plot) -> bool: return not plot.on_lane and plot.cells.intersects(cells)):
		return
	var plot := Plot.new(cells)
	_add(plot, art, cells, is_lit)
	made.append(plot)
