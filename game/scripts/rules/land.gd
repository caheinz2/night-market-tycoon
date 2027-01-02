class_name Land
extends RefCounted
## How the lot can grow. It stays a rectangle with the gate where it is: one
## strip at a time is added, either away from the gate (x) or along the street (y).

const SMALLEST := Vector2i(12, 12)
const LARGEST := Vector2i(20, 20)
## How deep a strip is, in cells.
const STRIP := 4
## What a cell costs. Beside the street, and so near the station, it costs more.
const AWAY_FROM_STREET := 85
const ALONG_STREET := 95
## How much more a cell costs for every strip bought before.
const DEARER_EACH_TIME := 12


## A strip beside the lot that can be bought now.
class Offer:
	var cells: Rect2i
	## The size of the lot once it is bought.
	var size_then: Vector2i
	var cost: int


## What is for sale beside a lot of this size: one strip on each side that can
## still grow.
static func offers(size: Vector2i) -> Array[Offer]:
	var found: Array[Offer] = []
	for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		var then := size + side * STRIP
		if not is_a_size(then):
			continue
		var offer := Offer.new()
		offer.size_then = then
		offer.cells = Rect2i(side * size, then - size + (Vector2i.ONE - side) * size)
		var a_cell := (AWAY_FROM_STREET if side.x == 1 else ALONG_STREET) + DEARER_EACH_TIME * _strips_bought(size)
		offer.cost = offer.cells.get_area() * a_cell
		found.append(offer)
	return found


## Whether a lot can have this size at all.
static func is_a_size(size: Vector2i) -> bool:
	return size == size.clamp(SMALLEST, LARGEST) and (size - SMALLEST) % STRIP == Vector2i.ZERO


## Every size a lot can have.
static func sizes() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for x in range(SMALLEST.x, LARGEST.x + 1, STRIP):
		for y in range(SMALLEST.y, LARGEST.y + 1, STRIP):
			found.append(Vector2i(x, y))
	return found


## The largest crowd that word of mouth can bring to a lot of this size.
static func most_visitors(size: Vector2i) -> int:
	var bought := size.x * size.y - SMALLEST.x * SMALLEST.y
	return CrowdTuning.MOST_VISITORS + int(bought * CrowdTuning.VISITORS_PER_NEW_CELL)


static func _strips_bought(size: Vector2i) -> int:
	var grown := (size - SMALLEST) / STRIP
	return grown.x + grown.y
