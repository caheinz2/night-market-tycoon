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


func _init(item: PlacedItem) -> void:
	id = item.id
	type = item.type
	cell = item.cell
	facing = item.facing


func is_where(item: PlacedItem) -> bool:
	return item != null and item.cell == cell and item.facing == facing


## Lays the line straight ahead from the front, bending only around obstacles.
func lay_line(layout: MarketLayout, map: WalkMap) -> void:
	line.clear()
	for front in layout.front_cells(id):
		# A front that can be reached from the gate beats one that can't.
		if layout.is_walkable(front) and (line.is_empty() or (map.leads_out(front) and not map.leads_out(line[0]))):
			line = [front]
	if line.is_empty() or not type.is_stall():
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


## Where the person with this many others before them stands. Once the line is
## full, the rest crowd together at its end.
func spot(place: int) -> Vector2:
	var along := minf(place * CrowdTuning.QUEUE_SPACING, line.size() - 1)
	var from := int(along)
	var to := mini(from + 1, line.size() - 1)
	return Vector2(line[from]).lerp(Vector2(line[to]), along - from)
