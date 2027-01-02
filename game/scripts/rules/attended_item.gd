class_name AttendedItem
extends RefCounted
## A stall or bench as the crowd uses it: who is there, and where they stand.

var id: int
var type: ItemType
var cell: Vector2i
var facing: int
## Where people stand, from the front outward. Empty if it is blocked off.
var line: Array[Vector2i] = []
## In order of arrival. For a bench this includes people on their way to it.
var people: Array[Visitor] = []
## How many can stand in line. Nobody joins a full one.
var places := 0
## The cells around its front, as places in a list of all cells of the lot, row by row. Only
## for a stall that needs calm.
var around := PackedInt32Array()


func _init(item: PlacedItem) -> void:
	id = item.id
	type = item.type
	cell = item.cell
	facing = item.facing


## The cells from where others keep away people who want calm.
func find_around(layout: MarketLayout) -> void:
	around.clear()
	var front := Vector2.ZERO
	var cells := type.cells(cell, facing)
	for covered in cells:
		front += Vector2(covered + Facing.ahead(facing)) / cells.size()
	for y in layout.size.y:
		for x in layout.size.x:
			if front.distance_to(Vector2(x, y)) <= CrowdTuning.AROUND_STALL:
				around.append(y * layout.size.x + x)


func is_where(item: PlacedItem) -> bool:
	return item != null and item.cell == cell and item.facing == facing


## Lays the line straight ahead from the front, bending only around obstacles.
func lay_line(layout: MarketLayout, map: WalkMap) -> void:
	_find_line(layout, map)
	places = 1 + int((line.size() - 1) / type.queue_spacing)


func _find_line(layout: MarketLayout, map: WalkMap) -> void:
	line.clear()
	for front in layout.front_cells(id):
		# A front that can be reached from the gate beats one that can't.
		if layout.is_walkable(front) and (line.is_empty() or (map.leads_out(front) and not map.leads_out(line[0]))):
			line = [front]
	if line.is_empty() or not type.is_stall():
		return
	if type.queues_straight:
		_lay_straight(layout, map)
		return
	while line.size() < CrowdTuning.QUEUE_CELLS:
		var added := false
		for turn: int in [0, 1, 3]:
			var next: Vector2i = line[-1] + Facing.ahead(facing + turn)
			if layout.is_walkable(next) and not next in line:
				line.append(next)
				added = true
				break
		if not added:
			break


## Starts where there is most room, as long as that can be reached as well.
func _lay_straight(layout: MarketLayout, map: WalkMap) -> void:
	var best: Array[Vector2i] = []
	for front in layout.front_cells(id):
		if not layout.is_walkable(front) or map.leads_out(front) != map.leads_out(line[0]):
			continue
		var straight: Array[Vector2i] = []
		var next := front
		while straight.size() < CrowdTuning.QUEUE_CELLS and layout.is_walkable(next):
			straight.append(next)
			next += Facing.ahead(facing)
		if straight.size() > best.size():
			best = straight
	line = best


## Where the person with this many others before them stands. Once the line is
## full, the rest crowd together at its end: it can get shorter under them.
func spot(place: int) -> Vector2:
	var along := minf(place * type.queue_spacing, line.size() - 1)
	var from := int(along)
	var to := mini(from + 1, line.size() - 1)
	return Vector2(line[from]).lerp(Vector2(line[to]), along - from)
