class_name ViewCamera
extends Camera2D
## Moves the view with the middle mouse button, WASD or the arrow keys, and
## zooms in whole steps with the wheel, so that pixels stay square.

const MIN_ZOOM := 1
const MAX_ZOOM := 4
## Pixels a second, in the 640×360 base picture.
const KEY_SPEED := 320.0

var lot_size := Vector2i(12, 12)
## Where the view is centred, before snapping to whole pixels.
var _center: Vector2


func _ready() -> void:
	look_at_cell(Vector2(lot_size - Vector2i.ONE) / 2.0)
	get_viewport().size_changed.connect(func() -> void: _go_to(_center))


func _process(delta: float) -> void:
	var direction := Vector2(
		_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT),
		_held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
	if direction != Vector2.ZERO:
		_go_to(_center + direction.normalized() * KEY_SPEED * delta / zoom.x)


## Before the interface, so that a drag doesn't stall while it crosses the toolbar.
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_go_to(_center - motion.relative / zoom.x)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(1, button.position)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(-1, button.position)


func look_at_cell(cell: Vector2) -> void:
	_go_to(IsoGrid.point_to_screen(cell))


## Zooms by whole steps, keeping what is under `pointer` where it is.
func zoom_by(steps: int, pointer: Vector2) -> void:
	var level := clampi(roundi(zoom.x) + steps, MIN_ZOOM, MAX_ZOOM)
	var from_middle := pointer - get_viewport_rect().size / 2.0
	var under := _center + from_middle / zoom.x
	zoom = Vector2(level, level)
	_go_to(under - from_middle / level)


## The nearest point over the lot. Clamping by cell rather than by screen
## rectangle keeps the lot in sight at its corners too, even zoomed in.
static func keep_on_lot(point: Vector2, size: Vector2i) -> Vector2:
	var cell := IsoGrid.screen_to_point(point)
	return IsoGrid.point_to_screen(cell.clamp(Vector2.ZERO, Vector2(size - Vector2i.ONE)))


## Moves a centre so that art pixels start exactly on window pixels.
## `window` is in window pixels; `pixel_scale` is how many make an art pixel.
static func snap(point: Vector2, window: Vector2, pixel_scale: float) -> Vector2:
	return (window / 2.0 - (window / 2.0 - point * pixel_scale).round()) / pixel_scale


func _go_to(point: Vector2) -> void:
	_center = keep_on_lot(point, lot_size)
	var stretch := get_viewport().get_final_transform().get_scale().x
	position = snap(_center, get_viewport_rect().size * stretch, zoom.x * stretch)


func _held(letter: Key, arrow: Key) -> float:
	# Physical keys, so WASD sits in the same place on every keyboard.
	return 1.0 if Input.is_physical_key_pressed(letter) or Input.is_physical_key_pressed(arrow) else 0.0
