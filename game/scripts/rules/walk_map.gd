class_name WalkMap
extends RefCounted
## Ways across a layout as it stood when this last took it in. Routes go around
## obstacles, never cut their corners, and prefer paths.
##
## After a change, ways found before are kept. Only the part of one that led
## through the changed cells is found anew, once someone asks for that way again.
## When many ask at once, some go on along the old way a little longer, as long as
## their next step is clear.

const AROUND: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1),
]
const FAR := 1 << 40
# Squeezing past something is a last resort: worth any detour on the lot.
const SQUEEZE := 1000.0
# A way isn't better for less than this, or rounding would decide.
const BETTER := 0.000001
# A way that nobody asked for during this many changes is found from scratch.
const MOST_MISSED := 6
# How many cells may be looked at in a step to bring old ways up to date. Counted
# rather than timed, so that the same changes give the same night on any computer.
const WORK_A_STEP := 2500


## From every cell, the next one to walk to and how far it still is. A cell
## that is a destination leads to itself; one with no way there leads nowhere.
class Route:
	var next: PackedInt32Array
	var distance: PackedFloat64Array
	# How many changes of the map it knows about.
	var _changes := 0


var _size: Vector2i
var _off_path: float
var _effort: PackedFloat64Array
var _walkable: PackedByteArray
var _neighbours: Array[PackedInt32Array] = []
# How far it feels to each of the neighbours, in the same order.
var _costs: Array[PackedFloat64Array] = []
# Cells with the same number can be reached from each other; -1 is blocked.
var _region: PackedInt32Array
var _out_regions: Dictionary[int, bool] = {}
var _routes: Dictionary[Vector2i, Route] = {}
# The ways to the gate, found when someone first asks.
var _out: Route
var _squeeze_out: Route
# For each change since the start, the cells from which a step may have changed.
var _touched: Array[PackedInt32Array] = []
var _work_left := 0


## With another map of the same layout at the same moment, only how far things
## feel is worked out anew: where one can walk doesn't depend on it.
func _init(layout: MarketLayout, off_path := CrowdTuning.OFF_PATH, twin: WalkMap = null) -> void:
	_size = layout.size
	_off_path = off_path
	_effort = _effort_on(layout)
	if twin != null:
		_share(twin)
	else:
		_walkable = _walkable_on(layout)
		_neighbours.resize(_effort.size())
		for i in _effort.size():
			_neighbours[i] = _find_neighbours(i)
		_find_regions()
	_costs.resize(_effort.size())
	for i in _effort.size():
		_costs[i] = _find_costs(i)


## Takes in what changed on the layout, which must still have the same size.
## A twin has to be given again, after it took in the same changes itself.
## Returns whether that changed where one can walk.
func take_in(layout: MarketLayout, twin: WalkMap = null) -> bool:
	assert(layout.size == _size)
	var effort := _effort_on(layout)
	var walkable := _walkable_on(layout)
	var blocks := walkable != _walkable
	if effort == _effort and not blocks:
		return false
	var touched: Dictionary[int, bool] = {}
	for i in effort.size():
		if effort[i] == _effort[i] and walkable[i] == _walkable[i]:
			continue
		touched[i] = true
		# Also the steps past its corners, which are between cells around it.
		for side in AROUND:
			if Rect2i(Vector2i.ZERO, _size).has_point(_cell(i) + side):
				touched[_index(_cell(i) + side)] = true
	_effort = effort
	if twin != null:
		_share(twin)
	elif blocks:
		_walkable = walkable
		for i in touched:
			_neighbours[i] = _find_neighbours(i)
		_find_regions()
	for i in touched:
		_costs[i] = _find_costs(i)
	_touched.append(PackedInt32Array(touched.keys()))
	_squeeze_out = null
	return blocks


func _share(twin: WalkMap) -> void:
	_neighbours = twin._neighbours
	_region = twin._region
	_out_regions = twin._out_regions
	_walkable = twin._walkable


func _effort_on(layout: MarketLayout) -> PackedFloat64Array:
	var effort := PackedFloat64Array()
	effort.resize(_size.x * _size.y)
	effort.fill(_off_path)
	for cell in layout.paved_cells():
		effort[_index(cell)] = 1.0
	return effort


func _walkable_on(layout: MarketLayout) -> PackedByteArray:
	var walkable := PackedByteArray()
	walkable.resize(_size.x * _size.y)
	walkable.fill(1)
	for cell in layout.taken_cells():
		walkable[_index(cell)] = 0
	return walkable


func _find_neighbours(i: int) -> PackedInt32Array:
	var near := PackedInt32Array()
	if not _walkable[i]:
		return near
	# The four sides come first in AROUND, then the corner after each.
	var cell := _cell(i)
	var open: Array[bool] = []
	for side in 4:
		open.append(_is_open(cell + AROUND[side]))
		if open[side]:
			near.append(_index(cell + AROUND[side]))
	for side in 4:
		var corner := cell + AROUND[side + 4]
		if open[side] and open[(side + 1) % 4] and _is_open(corner):
			near.append(_index(corner))
	return near


func _find_costs(i: int) -> PackedFloat64Array:
	var costs := PackedFloat64Array()
	for near in _neighbours[i]:
		var apart := absi(near - i)
		costs.append((_effort[i] + _effort[near]) * (0.5 if apart == 1 or apart == _size.x else 0.7071))
	return costs


func _find_regions() -> void:
	_region.resize(_walkable.size())
	_region.fill(-1)
	for i in _walkable.size():
		if _region[i] == -1 and _walkable[i]:
			_flood(i)
	_out_regions = {}
	for gate in MarketLayout.GATE:
		_out_regions[_region[_index(gate)]] = true


func _is_open(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _size.x and cell.y < _size.y and _walkable[_index(cell)] == 1


func is_for(size: Vector2i) -> bool:
	return _size == size


func is_paved(cell: Vector2i) -> bool:
	return _effort[_index(cell)] == 1.0


func can_walk(from: Vector2i, to: Vector2i) -> bool:
	var region := _region[from.y * _size.x + from.x]
	return region != -1 and region == _region[to.y * _size.x + to.x]


## Whether someone anywhere in one cell can walk straight to anywhere in the other.
func is_step(from: Vector2i, to: Vector2i) -> bool:
	return _walkable[_index(from)] == 1 and (from == to or _index(to) in _neighbours[_index(from)])


## Whether the gate can be reached from here without squeezing.
func leads_out(cell: Vector2i) -> bool:
	return _out_regions.has(_region[_index(cell)])


## To be called at the start of each step of the night.
func start_step() -> void:
	_work_left = WORK_A_STEP


## For someone who is somewhere, this may still be the way from before a change.
func route_to(cell: Vector2i, from := Visitor.NOWHERE) -> Route:
	var route: Route = _routes.get(cell)
	if route == null or (route._changes != _touched.size() and not _will_do(route, from)):
		route = _up_to_date(route, PackedInt32Array([_index(cell)]))
		_routes[cell] = route
	return route


## The route to the gate. From somewhere walled in it goes past obstacles.
func way_out(from: Vector2i) -> Route:
	if leads_out(from):
		if _out == null or (_out._changes != _touched.size() and not _will_do(_out, from)):
			_out = _up_to_date(_out, _gates())
		return _out
	if _squeeze_out == null:
		_squeeze_out = _spread_through_everything()
	return _squeeze_out


## How far the gate feels, in cells of path. Huge from somewhere walled in.
func distance_out(from: Vector2i) -> float:
	return way_out(from).distance[_index(from)]


func next_on(route: Route, from: Vector2i) -> Vector2i:
	var next := route.next[_index(from)]
	return Visitor.NOWHERE if next == -1 else _cell(next)


## How far it feels, in cells of path, or FAR if there is no way there.
func distance(from: Vector2i, to: Vector2i) -> float:
	var here := from.y * _size.x + from.x
	# An old route may not know yet that they have been cut off from each other.
	if _region[here] == -1 or _region[here] != _region[to.y * _size.x + to.x]:
		return FAR
	return route_to(to, from).distance[here]


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x


func _cell(index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(index % _size.x, index / _size.x)


func _flood(start: int) -> void:
	var todo: Array[int] = [start]
	_region[start] = start
	while not todo.is_empty():
		for near in _neighbours[todo.pop_back()]:
			if _region[near] == -1:
				_region[near] = start
				todo.append(near)


func _gates() -> PackedInt32Array:
	var gates := PackedInt32Array()
	for gate in MarketLayout.GATE:
		gates.append(_index(gate))
	return gates


func _spread_through_everything() -> Route:
	var effort := _effort.duplicate()
	for i in effort.size():
		if not _walkable[i]:
			effort[i] = SQUEEZE
	var neighbours: Array[PackedInt32Array] = []
	var costs: Array[PackedFloat64Array] = []
	for i in effort.size():
		var near := PackedInt32Array()
		var cost := PackedFloat64Array()
		for side in 4:
			var cell := _cell(i) + AROUND[side]
			if Rect2i(Vector2i.ZERO, _size).has_point(cell):
				near.append(_index(cell))
				cost.append((effort[i] + effort[_index(cell)]) * 0.5)
		neighbours.append(near)
		costs.append(cost)
	return _spread(_gates(), neighbours, costs)


## Whether someone can use an old route for now, as there is too much to do already.
func _will_do(route: Route, from: Vector2i) -> bool:
	if _work_left > 0 or from == Visitor.NOWHERE:
		return false
	var next := route.next[_index(from)]
	return next != -1 and is_step(from, _cell(next))


func _up_to_date(route: Route, to: PackedInt32Array) -> Route:
	if route == null or _touched.size() - route._changes > MOST_MISSED or not _repair(route, to):
		route = _spread(to, _neighbours, _costs)
	route._changes = _touched.size()
	return route


func _spread(to: PackedInt32Array, neighbours: Array[PackedInt32Array], costs: Array[PackedFloat64Array]) -> Route:
	var route := Route.new()
	route.next.resize(neighbours.size())
	route.next.fill(-1)
	route.distance.resize(neighbours.size())
	route.distance.fill(FAR)
	for i in to:
		route.next[i] = i
		route.distance[i] = 0.0
	_spread_from(to.duplicate(), route, neighbours, costs)
	return route


## Works outward from some cells, revisiting a cell whenever a shorter way to it
## turns up. On a lot this small that beats keeping things sorted. The order
## decides between ways that are equally short.
func _spread_from(todo: PackedInt32Array, route: Route, neighbours: Array[PackedInt32Array], costs: Array[PackedFloat64Array]) -> void:
	var next := route.next
	var distances := route.distance
	# Cells already in line needn't be added again when a better way turns up.
	var in_line := PackedByteArray()
	in_line.resize(next.size())
	for i in todo:
		in_line[i] = 1
	var at := 0
	while at < todo.size():
		var here := todo[at]
		at += 1
		in_line[here] = 0
		var so_far := distances[here]
		var costs_here := costs[here]
		var k := 0
		for near in neighbours[here]:
			var far := so_far + costs_here[k]
			k += 1
			if far < distances[near] - BETTER:
				distances[near] = far
				next[near] = here
				if in_line[near] == 0:
					in_line[near] = 1
					todo.append(near)
	route.next = next
	route.distance = distances
	_work_left -= at


## Brings a route up to date with the changes it has missed. Returns false if it
## has to be found from scratch, as it leads to somewhere that is blocked now.
func _repair(route: Route, to: PackedInt32Array) -> bool:
	for i in to:
		if not _walkable[i]:
			return false
	var next := route.next
	var distances := route.distance
	var touched := _touched[route._changes]
	for change in range(route._changes + 1, _touched.size()):
		touched = touched + _touched[change]
	# Cells that have lost their way, along with everyone who would have come through them.
	var lost := PackedInt32Array()
	for i in touched:
		var on := next[i]
		if on == -1 or on == i:
			continue
		var k := _neighbours[i].find(on)
		if k != -1 and distances[on] + _costs[i][k] <= distances[i] + BETTER:
			continue
		var at := lost.size()
		lost.append(i)
		next[i] = -1
		distances[i] = FAR
		while at < lost.size():
			var here := lost[at]
			at += 1
			for near in _neighbours[here]:
				if next[near] == here:
					next[near] = -1
					distances[near] = FAR
					lost.append(near)
	# Whatever became better or has to be found again starts from the cells around it.
	var todo := PackedInt32Array()
	for i: int in touched + lost:
		var nearest := distances[i] - BETTER
		var from := -1
		var k := 0
		var costs := _costs[i]
		for near in _neighbours[i]:
			var far := distances[near] + costs[k]
			k += 1
			if far < nearest:
				nearest = far
				from = near
		if from != -1 and nearest < FAR:
			distances[i] = nearest
			next[i] = from
			todo.append(i)
	route.next = next
	route.distance = distances
	# Each of these takes as long as two others.
	_work_left -= 2 * (touched.size() + lost.size())
	_spread_from(todo, route, _neighbours, _costs)
	return true
