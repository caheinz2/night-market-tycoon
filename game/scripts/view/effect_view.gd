class_name EffectView
extends Node2D
## Shows a ThingEffect on the lot: how far its light and smell reach on the
## ground, and a sign above every stall or bench it does something for.
##
## Like the preview, it is not part of the market, so lamps don't light it.

const LIGHT_COLOR := Color("ffdc82")
const SMELL_COLOR := Color("f2a6b4")
## In art pixels, measured along the ring.
const DASH := 10.0
const DOT := 3.0
const DASH_EVERY := 18.0
const DOT_EVERY := 12.0
const FILL := 0.07
const BOARD := Vector2(28, 22)

var shown: ThingEffect

var _lot_size: Vector2i
## What gets a sign: the ItemViews by kind of sign.
var _lit: Array[ItemView] = []
var _seats: Array[ItemView] = []
var _signs := Node2D.new()


func _init() -> void:
	# Over the stalls and the preview, as it says something about them.
	_signs.z_index = 2
	_signs.draw.connect(_draw_signs)
	add_child(_signs)


## Shows an effect, or nothing for null. `lot` has the pictures of what it is about.
func show_effect(effect: ThingEffect, lot: LotView, lot_size: Vector2i) -> void:
	if effect == shown:
		return
	shown = effect
	_lot_size = lot_size
	_lit.clear()
	_seats.clear()
	if effect != null:
		for id in effect.lights_up:
			_lit.append(lot.view_of(id))
		for id in effect.seats_for:
			_seats.append(lot.view_of(id))
	queue_redraw()
	_signs.queue_redraw()


func _draw() -> void:
	if shown != null:
		_draw_reach(shown.smell_reach, SMELL_COLOR, DOT, DOT_EVERY)
		_draw_reach(shown.light_reach, LIGHT_COLOR, DASH, DASH_EVERY)


## A ring around everything nearer than `reach`, left out where it leaves the
## lot, as nobody walks there.
func _draw_reach(reach: float, color: Color, dash: float, every: float) -> void:
	if reach <= 0.0:
		return
	var ring := ring_around(shown.middle, reach)
	var low := Vector2(-0.5, -0.5)
	var high := low + Vector2(_lot_size)
	var lot := PackedVector2Array([low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)])
	for part in Geometry2D.intersect_polygons(ring, lot):
		draw_colored_polygon(_on_screen(part), Color(color, FILL))
	var inside := Rect2(low, _lot_size)
	var along := 0.0
	var last := Vector2.INF
	for i in ring.size() + 1:
		var spot := ring[i % ring.size()]
		var at := IsoGrid.point_to_screen(spot)
		if last != Vector2.INF:
			along += at.distance_to(last)
		last = at
		if fmod(along, every) < dash and inside.has_point(spot):
			draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(2, 2)), color)


func _draw_signs() -> void:
	# Something may get both, so they stand side by side.
	for view in _lit:
		_draw_sign(SymbolArt.symbol(CrowdEvent.Kind.NOTICED), view, -1 if view in _seats else 0)
	for view in _seats:
		_draw_sign(SymbolArt.seat(), view, 1 if view in _lit else 0)


## A little board above it, so that it stands out from lanterns and awnings.
func _draw_sign(texture: Texture2D, view: ItemView, side: int) -> void:
	var picture := view.picture_rect()
	var middle := picture.get_center().x + side * (BOARD.x / 2.0 + 1.0)
	var board := Rect2(Vector2(middle - BOARD.x / 2.0, picture.position.y - BOARD.y - 2.0).round(), BOARD)
	_signs.draw_rect(board, LIGHT_COLOR)
	_signs.draw_rect(board.grow(-1.0), BuildUi.PANEL)
	_signs.draw_rect(Rect2(board.position.x + BOARD.x / 2.0 - 2.0, board.end.y, 4, 2), LIGHT_COLOR)
	_signs.draw_texture(texture, (board.get_center() - texture.get_size() / 2.0).round())


## Points close together on the circle, in cells.
static func ring_around(middle: Vector2, reach: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var count := ceili(TAU * reach * IsoGrid.TILE_SIZE.x / 2.0)
	for i in count:
		ring.append(middle + Vector2.from_angle(TAU * i / count) * reach)
	return ring


static func _on_screen(points: PackedVector2Array) -> PackedVector2Array:
	var placed := PackedVector2Array()
	for point in points:
		placed.append(IsoGrid.point_to_screen(point))
	return placed
