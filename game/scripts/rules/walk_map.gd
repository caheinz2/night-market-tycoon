class_name WalkMap
extends RefCounted
## Ways across a layout as it stood when this was made. Routes go around
## obstacles, never cut their corners, and prefer paths.

const AROUND: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1),
]
const FAR := 1 << 40
# Squeezing past something is a last resort: worth any detour on the lot.
const SQUEEZE := 1000.0


## From every cell, the next one to walk to and how far it still is. A cell
## that is a destination leads to itself; one with no way there leads nowhere.
class Route:
	var next: PackedInt32Array
	var distance: PackedFloat64Array


var _size: Vector2i
var _effort: PackedFloat64Array
var _walkable: PackedByteArray
var _neighbours: Array[PackedInt32Array] = []
# Cells with the same number can be reached from each other; -1 is blocked.
var _region: PackedInt32Array
var _out_regions: Dictionary[int, bool] = {}
var _routes: Dictionary[Vector2i, Route] = {}
# The ways to the gate, found when someone first asks.
var _out: Route
var _squeeze_out: Route


## With another map of the same layout at the same moment, only how far things
## feel is worked out anew: where one can walk doesn't depend on it.
func _init(layout: MarketLayout, off_path := CrowdTuning.OFF_PATH, twin: WalkMap = null) -> void:
	_size = layout.size
	var count := _size.x * _size.y
	_effort.resize(count)
	for i in count:
		_effort[i] = 1.0 if layout.ground_at(_cell(i)) != null else off_path
	if twin != null:
		_neighbours = twin._neighbours
		_region = twin._region
		_out_regions = twin._out_regions
		_walkable = twin._walkable
	else:
		_find_neighbours(layout)


func _find_neighbours(layout: MarketLayout) -> void:
	var count := _size.x * _size.y
	_walkable.resize(count)
	for i in count:
		_walkable[i] = int(layout.is_walkable(_cell(i)))
	for i in count:
		var near := PackedInt32Array()
		if _walkable[i]:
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
		_neighbours.append(near)
	_region.resize(count)
	_region.fill(-1)
	for i in count:
		if _region[i] == -1 and _walkable[i]:
			_flood(i)
	for gate in MarketLayout.GATE:
		_out_regions[_region[_index(gate)]] = true


func _is_open(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _size.x and cell.y < _size.y and _walkable[_index(cell)] == 1


func can_walk(from: Vector2i, to: Vector2i) -> bool:
	var region := _region[_index(from)]
	return region != -1 and region == _region[_index(to)]


## Whether the gate can be reached from here without squeezing.
func leads_out(cell: Vector2i) -> bool:
	return _out_regions.has(_region[_index(cell)])


func route_to(cell: Vector2i) -> Route:
	var route: Route = _routes.get(cell)
	if route == null:
		route = _spread(PackedInt32Array([_index(cell)]), _neighbours, _effort)
		_routes[cell] = route
	return route


## The route to the gate. From somewhere walled in it goes past obstacles.
func way_out(from: Vector2i) -> Route:
	if leads_out(from):
		if _out == null:
			_out = _spread(_gates(), _neighbours, _effort)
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


## How far it feels, in cells of path.
func distance(from: Vector2i, to: Vector2i) -> float:
	return route_to(to).distance[_index(from)]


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
	var neighbours: Array[PackedInt32Array] = []
	for i in effort.size():
		var cell := _cell(i)
		if not _walkable[i]:
			effort[i] = SQUEEZE
		var near := PackedInt32Array()
		for side in 4:
			if Rect2i(Vector2i.ZERO, _size).has_point(cell + AROUND[side]):
				near.append(_index(cell + AROUND[side]))
		neighbours.append(near)
	return _spread(_gates(), neighbours, effort)


## Works outward from the destinations, revisiting a cell whenever a shorter
## way to it turns up. On a lot this small that beats keeping things sorted.
func _spread(to: PackedInt32Array, neighbours: Array[PackedInt32Array], effort: PackedFloat64Array) -> Route:
	var route := Route.new()
	route.next.resize(effort.size())
	route.next.fill(-1)
	route.distance.resize(effort.size())
	route.distance.fill(FAR)
	var next := route.next
	var distances := route.distance
	var todo := to.duplicate()
	for i in to:
		next[i] = i
		distances[i] = 0.0
	var at := 0
	# Cells already in line needn't be added again when a better way turns up.
	var in_line := PackedByteArray()
	in_line.resize(effort.size())
	while at < todo.size():
		var here := todo[at]
		at += 1
		in_line[here] = 0
		var so_far := distances[here]
		var effort_here := effort[here]
		for near in neighbours[here]:
			# No way through can be shorter than half the effort of both cells.
			var far := so_far + (effort_here + effort[near]) * 0.5
			if far >= distances[near]:
				continue
			var apart := absi(near - here)
			if apart != 1 and apart != _size.x:
				far = so_far + (effort_here + effort[near]) * 0.7071
			if far < distances[near] - 0.000001:
				distances[near] = far
				next[near] = here
				if in_line[near] == 0:
					in_line[near] = 1
					todo.append(near)
	route.next = next
	route.distance = distances
	return route
