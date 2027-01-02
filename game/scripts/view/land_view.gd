class_name LandView
extends Node2D
## Stakes out the land for sale on the map. LandUi puts a board with the price on it.

const ROPE := Color("f0e2bd")
const STAKE := Color("8a6a4e")
const WASH := Color("ffdc82", 0.10)
const WASH_POINTED := Color("ffdc82", 0.28)
const STAKE_HEIGHT := 14.0

var offers: Array[Land.Offer] = []
## Which of the offers the mouse is over, or -1.
var pointed := -1


func show_offers(p_offers: Array[Land.Offer], p_pointed: int) -> void:
	# A strip is the same one as long as the lot would end up as large.
	var same := offers.size() == p_offers.size() and pointed == p_pointed
	for i in p_offers.size():
		same = same and offers[i].size_then == p_offers[i].size_then
	if same:
		return
	offers = p_offers
	pointed = p_pointed
	queue_redraw()


func _draw() -> void:
	for i in offers.size():
		var corners := _corners(offers[i].cells)
		draw_colored_polygon(corners, WASH_POINTED if i == pointed else WASH)
	for offer in offers:
		var corners := _corners(offer.cells)
		for side in 4:
			_draw_side(corners[side], corners[(side + 1) % 4], offer.cells.size.x if side % 2 == 0 else offer.cells.size.y)


## Stakes every two cells, with a rope between them that sags a little.
func _draw_side(from: Vector2, to: Vector2, cells: int) -> void:
	@warning_ignore("integer_division")
	var stakes := cells / 2
	for i in stakes:
		var here := from.lerp(to, float(i) / stakes)
		var next := from.lerp(to, float(i + 1) / stakes)
		var top := Vector2(0, 2.0 - STAKE_HEIGHT)
		draw_polyline(PackedVector2Array([here + top, (here + next) / 2.0 + top + Vector2(0, 3), next + top]), ROPE, 1.0)
		draw_rect(Rect2((here - Vector2(1, STAKE_HEIGHT)).round(), Vector2(3, STAKE_HEIGHT)), STAKE)


## Just inside its edges, or the ropes of two strips would lie on each other.
static func _corners(cells: Rect2i) -> PackedVector2Array:
	var area := Rect2(Vector2(cells.position) - Vector2(0.5, 0.5), cells.size).grow(-0.15)
	return PackedVector2Array([
		IsoGrid.point_to_screen(area.position),
		IsoGrid.point_to_screen(Vector2(area.end.x, area.position.y)),
		IsoGrid.point_to_screen(area.end),
		IsoGrid.point_to_screen(Vector2(area.position.x, area.end.y)),
	])
