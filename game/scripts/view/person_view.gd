class_name PersonView
extends Node2D
## One visitor on screen, gliding from where the last step of the night left
## them to where the newest one put them. Belongs in LotView.things.

const Pose := PersonArt.Pose
const Doing := Visitor.Doing

## People walk in from the street and back out to it, this far from the gate.
const OUTSIDE := 1.7
const FADE_OVER := 0.6
const WALK_IN_SPEED := 0.9
const STRIDE := 0.17
const WALKING: Array[Pose] = [Pose.STEP_LEFT, Pose.STAND, Pose.STEP_RIGHT, Pose.STAND]
## Where on a bench people sit: from its middle to each side, and forward.
const SEAT_ASIDE := 0.22
const SEAT_AHEAD := 0.06
const SEAT_HEIGHT := 6.0
## Eating: a bite every so often.
const BITE_EVERY := 2.4
const BITE_TAKES := 0.7
## How long their head stays turned to what caught their eye. In night time, or
## at 4× it would still be turned long after they have walked past.
const GLANCE_FOR := 1.5

var art: PersonArt
## Which end of the bench they sit at, 0 or 1, or -1.
var seat := -1
var bench_id := 0
## True once the night is done with them and they are walking off.
var is_leaving := false

# Where they are drawn, in cells, at the last step and the one before.
var _from: Vector2
var _to: Vector2
# How far they have sat down, from 0 to 1, likewise.
var _sat_from := 0.0
var _sat_to := 0.0
var _seat_sort := 0.0
var _outside := OUTSIDE
var _speed: float
var _food: StringName = &""
## What they took home from a game or a shop, by the stall's type.
var _keepsake: StringName = &""
var _looks_right := true
var _looks_front := true
var _walked := 0.0
var _glance_at: Vector2
var _glance_left := 0.0
var _seconds := 0.0
var _shown_at: Vector2
var _body := Sprite2D.new()
var _held := Sprite2D.new()


func _init(visitor: Visitor) -> void:
	# Their own seed, so that the same night also looks the same. Hashed, or
	# looks would go together with character.
	art = PersonArt.new(hash(visitor.rng.seed))
	_speed = visitor.speed
	_seconds = visitor.id * 0.7
	_from = visitor.pos
	_to = visitor.pos
	_shown_at = visitor.pos - Vector2(_outside, 0)
	_body.centered = false
	_held.centered = false
	_body.material = EveningLight.standing()
	_held.material = EveningLight.standing()
	add_child(_body)
	_body.add_child(_held)


## Takes in a step of the night. Give someone who sits down a `seat` first.
func take_step(visitor: Visitor, layout: MarketLayout) -> void:
	_from = _to
	_sat_from = _sat_to
	_to = visitor.pos
	_sat_to = 0.0
	_food = visitor.food
	var item := layout.find(visitor.item_id)
	if visitor.doing == Doing.SITTING and item != null and seat >= 0:
		var ahead := Vector2(Facing.ahead(item.facing))
		var along := Vector2(absf(ahead.y), absf(ahead.x))
		_to = Vector2(item.cell) + along * SEAT_ASIDE * (seat * 2 - 1) + ahead * SEAT_AHEAD
		_sat_to = 1.0
		# In front of the seat, or behind the back rest.
		_seat_sort = ItemView.sort_y(item.cells()) + (0.5 if ahead.x + ahead.y > 0.0 else -0.5)
		_look(ahead)
	elif _from.distance_to(_to) > 0.01:
		_look(_to - _from)
	elif visitor.doing in [Doing.QUEUEING, Doing.BUYING] and item != null:
		_look(-Vector2(Facing.ahead(item.facing)))


## Turns their head to a point on the lot for a moment, whatever they are doing.
func glance_at(point: Vector2) -> void:
	_glance_at = point
	_glance_left = GLANCE_FOR


func keep(from: StringName) -> void:
	_keepsake = from


func walk_off() -> void:
	is_leaving = true
	_from = _to
	_look(Vector2.LEFT)


func has_gone() -> bool:
	return is_leaving and _outside >= OUTSIDE


## Draws them part of the way between two steps, `seconds` of night time later
## than before.
func show_at(between: float, seconds: float, layout: MarketLayout) -> void:
	_seconds += seconds
	if is_leaving:
		_outside += _speed * seconds
	else:
		_outside = maxf(0.0, _outside - WALK_IN_SPEED * seconds)
	modulate.a = clampf((OUTSIDE - _outside) / FADE_OVER, 0.0, 1.0)
	var at := _from.lerp(_to, between) - Vector2(_outside, 0)
	var moved := at.distance_to(_shown_at)
	_walked += moved
	_shown_at = at
	var sat := lerpf(_sat_from, _sat_to, between)
	var on_screen := IsoGrid.point_to_screen(at)
	var sort := lerpf(sort_y(at, layout), _seat_sort, sat)
	position = Vector2(on_screen.x, sort)

	var pose := Pose.STAND
	if sat > 0.5:
		pose = Pose.SIT
	elif _from != _to or _outside > 0.0:
		pose = WALKING[int(_walked / STRIDE) % WALKING.size()]
	_glance_left -= seconds
	if _glance_left > 0.0 and pose != Pose.SIT:
		var way := _glance_at - at
		_body.texture = art.picture_looking(pose, _looks_front, _faces_front(way, _looks_front), _faces_right(way, _looks_right) != _looks_right)
	else:
		_body.texture = art.picture(pose, _looks_front)
	_body.flip_h = not _looks_right
	var size := _body.texture.get_size()
	_body.offset = Vector2(
			-PersonArt.MIDDLE, on_screen.y - sort - sat * SEAT_HEIGHT - size.y + 3.0)
	_show_held(size.y)


func _show_held(height: float) -> void:
	var carried := _food if _food != &"" else _keepsake
	_held.visible = carried != &""
	if not _held.visible:
		return
	_held.texture = SymbolArt.carried(carried)
	# From behind, the body hides most of it.
	_held.show_behind_parent = not _looks_front
	var is_biting := _food != &"" and fposmod(_seconds, BITE_EVERY) < BITE_TAKES
	var size := _held.texture.get_size()
	# Hands are about fifteen pixels up, and mouths near the top.
	var hand := Vector2(13, 9 if is_biting else (height - 15.0))
	if not _looks_right:
		hand.x = 2 * PersonArt.MIDDLE - hand.x
	_held.offset = _body.offset + (hand - Vector2(size.x / 2.0, 2.0)).floor()


func _look(way: Vector2) -> void:
	_looks_right = _faces_right(way, _looks_right)
	_looks_front = _faces_front(way, _looks_front)


## Straight up or down on screen leaves this as it was, and straight across the other.
static func _faces_right(way: Vector2, before: bool) -> bool:
	return way.x > way.y if absf(way.x - way.y) > 0.01 else before


static func _faces_front(way: Vector2, before: bool) -> bool:
	return way.x + way.y > 0.0 if absf(way.x + way.y) > 0.01 else before


## Whether they have been drawn yet, and so have a place on screen.
func is_shown() -> bool:
	return _body.texture != null


## Where their picture is, in the coordinates of LotView.
func rect() -> Rect2:
	return Rect2(position + _body.offset, _body.texture.get_size())


## Where a symbol above their head points at.
func above_head() -> Vector2:
	return position + _body.offset + Vector2(PersonArt.MIDDLE, 0)


## Draws just their body on another node, for showing them through something.
func draw_body_on(canvas: CanvasItem, origin: Vector2) -> void:
	var area := rect()
	area.position -= origin
	if _body.flip_h:
		area.size.x = -area.size.x
	canvas.draw_texture_rect(_body.texture, area, false, modulate)


## Where someone standing at a point sorts among the items. Mostly the y of
## that point; but close to the end of a stall, which is longer than it is
## deep, that isn't always on the right side of the stall's own y.
static func sort_y(at: Vector2, layout: MarketLayout) -> float:
	var y := IsoGrid.point_to_screen(at).y
	var cell := Vector2i(at.round())
	for side in WalkMap.AROUND:
		var item := layout.standing_at(cell + side)
		if item == null or item.type.width == 1:
			continue
		var cells := item.cells()
		var stall_y := ItemView.sort_y(cells)
		if at.x >= cells[-1].x + 0.5 or at.y >= cells[-1].y + 0.5:
			y = maxf(y, stall_y + 0.1)
		elif at.x <= cells[0].x - 0.5 or at.y <= cells[0].y - 0.5:
			y = minf(y, stall_y - 0.1)
	return y
