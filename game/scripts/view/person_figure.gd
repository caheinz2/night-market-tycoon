class_name PersonFigure
extends Node2D
## A visitor as they stand, walk or sit: body, head and what is in their hand. Feet
## at `foot`, or where they sit.

const Pose := PersonArt.Pose
const Arm := PersonArt.Arm

var art: PersonArt
## Whether to use the pictures for small windows.
var small := false
## Where the feet are from this node, in units.
var foot := Vector2.ZERO

var _body := Sprite2D.new()
var _head := Sprite2D.new()
var _held := Sprite2D.new()
var _shown := -1
var _shown_held: StringName = &""
# In units, from `foot`.
var _body_rect: Rect2
var _head_rect: Rect2
var _held_at: Vector2
var _placed_at := Vector2.INF


func _init(p_art: PersonArt) -> void:
	art = p_art
	# Behind them first, then from the body up, so that what is eaten is before the mouth.
	for sprite: Sprite2D in [_held, _body, _head]:
		sprite.centered = false
		add_child(sprite)
	for sprite: Sprite2D in [_body, _head]:
		sprite.region_enabled = true
		sprite.material = PersonArt.material()


## `right` and `front` are where the body faces on screen, and the two for the head the same for
## that. `held` is the type id of the stall that what they carry is from, or "".
func show_as(pose: Pose, right: bool, front: bool, head_right: bool, head_front: bool, held: StringName = &"", biting := false) -> void:
	var arm := Arm.DOWN if held == &"" else Arm.BITE if biting else Arm.HOLD
	var key := pose * 128 + arm * 32 + int(small) * 16 + int(right) * 8 + int(front) * 4 + int(head_right) * 2 + int(head_front)
	if key != _shown or held != _shown_held:
		_shown = key
		_shown_held = held
		_choose(pose, arm, right, front, head_right, head_front)
	if foot != _placed_at:
		_place()


func _choose(pose: Pose, arm: Arm, right: bool, front: bool, head_right: bool, head_front: bool) -> void:
	var unit := 1.0 / PaintedArt.detail(small)
	var body := art.body(pose, arm, front, small)
	var head := art.head(head_front, small)
	var side := Vector2(1 if right else -1, 1)
	_body_rect = _show_piece(_body, body, Vector2.ZERO, not right)
	_head_rect = _show_piece(_head, head, body.head * side, not head_right)
	_held.visible = _shown_held != &""
	if _held.visible:
		var picture := PaintedArt.picture("held-" + _shown_held, small)
		_held.texture = picture.sided
		_held.material = EveningLight.standing() if right else EveningLight.standing_mirrored()
		_held.scale = Vector2.ONE * unit
		_held.flip_h = not right
		var corner := picture.offset
		if not right:
			corner.x = -corner.x - picture.size().x
		_held_at = body.hand * side * unit + corner
		move_child(_held, 2 if front else 0)
	_placed_at = Vector2.INF


func _show_piece(sprite: Sprite2D, piece: PersonArt.Piece, at: Vector2, flipped: bool) -> Rect2:
	var unit := 1.0 / PaintedArt.detail(small)
	sprite.texture = PersonArt.texture(small)
	sprite.scale = Vector2.ONE * unit
	sprite.region_rect = piece.region
	sprite.flip_h = flipped
	sprite.self_modulate = art.tint(flipped)
	return Rect2((at + piece.corner_for(flipped)) * unit, piece.region.size * unit)


## With an offset, so that the nodes stay at the foot, where their light comes from.
func _place() -> void:
	_placed_at = foot
	var detail := PaintedArt.detail(small)
	_body.offset = (foot + _body_rect.position) * detail
	_head.offset = (foot + _head_rect.position) * detail
	_held.offset = (foot + _held_at) * detail


func is_shown() -> bool:
	return _shown >= 0


## Where their picture is, in the parent's coordinates.
func rect() -> Rect2:
	var area := _body_rect.merge(_head_rect)
	area.position += position + foot
	return area


## Where a symbol above their head points at, in the parent's coordinates.
func above_head() -> Vector2:
	return position + foot + Vector2(_head_rect.get_center().x, _head_rect.position.y)


func head_rect() -> Rect2:
	return Rect2(_head_rect.position + position + foot, _head_rect.size)


## Draws their head on another node, for showing it through something.
func draw_head_on(canvas: CanvasItem, origin: Vector2) -> void:
	var area := head_rect()
	area.position -= origin
	if _head.flip_h:
		area.size.x = -area.size.x
	canvas.draw_texture_rect_region(_head.texture, area, _head.region_rect, Color(1, 1, 1, modulate.a))
