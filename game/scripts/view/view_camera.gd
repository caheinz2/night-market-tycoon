class_name ViewCamera
extends Camera2D
## Moves the view with the middle mouse button, WASD or the arrow keys, and
## zooms with the wheel. A unit of the lot always covers a whole number of window
## pixels, so that the pixels of every picture stay square and even.

## Another set of pictures is needed now: see shows_small.
signal detail_changed(small: bool)

## The picture the game is designed for, in units.
const BASE_SIZE := Vector2(1280, 720)
## How much closer than the base picture the view can go.
const CLOSEST := 4.0
## A second, in units of the interface.
const KEY_SPEED := 320.0
## How far above the toolbar the lot starts at least, in the same units.
const START_GAP := 10.0

var lot_size := Land.SMALLEST
## How many window pixels a unit is wide and high. One, or an even number: the
## full pictures have two pixels to a unit, and would be uneven at 3.
var pixel_size := 1
## The height of what covers the bottom of the window, in units of the interface.
var covered_below := 0.0
# Whether the player has left the view as the game set it.
var _at_start := true
# How many steps closer than at the start the player wants it, even where the window
# doesn't allow that now.
var _closer := 0
## Where the view is centred, before snapping to whole pixels.
var _center: Vector2
var _window: Vector2


func _ready() -> void:
	_window = _window_size()
	pixel_size = first_pixel_size(_window)
	detail_changed.emit(shows_small())
	_show_lot()
	get_viewport().size_changed.connect(_fit_window)


func _process(delta: float) -> void:
	var direction := Vector2(
		_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT),
		_held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
	if direction != Vector2.ZERO:
		_at_start = false
		_go_to(_center + direction.normalized() * KEY_SPEED * delta / zoom.x)


## Before the interface, so that a drag doesn't stall while it crosses the toolbar.
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_at_start = false
		_go_to(_center - motion.relative / zoom.x)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(1, button.position)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(-1, button.position)


## The lot has another size now. A view the player hasn't moved shows all of it.
func show_lot(size: Vector2i) -> void:
	lot_size = size
	if _at_start:
		_show_lot()
	else:
		_go_to(_center)


func look_at_cell(cell: Vector2) -> void:
	_at_start = false
	_go_to(IsoGrid.point_to_screen(cell))


## Whether the view is so far out that only the small pictures fit their pixels.
func shows_small() -> bool:
	return pixel_size < PaintedArt.FULL_DETAIL


func _set_pixel_size(size: int) -> void:
	var before := shows_small()
	pixel_size = size
	if shows_small() != before:
		detail_changed.emit(shows_small())


## Zooms by whole steps, keeping what is under `pointer` where it is.
func zoom_by(steps: int, pointer: Vector2) -> void:
	var size := _within_limits(size_at(step_of(pixel_size) + steps))
	if size == pixel_size:
		return
	_at_start = false
	_closer = step_of(size) - step_of(first_pixel_size(_window))
	var from_middle := pointer - get_viewport_rect().size / 2.0
	var under := _center + from_middle / zoom.x
	_set_pixel_size(size)
	_go_to(under)  # Sets the zoom, which the next line needs.
	_go_to(under - from_middle / zoom.x)


## Keeps the player's own zoom, as far as the new size allows, and brings it back
## once there is room for it again.
func _fit_window() -> void:
	_window = _window_size()
	_set_pixel_size(_within_limits(size_at(step_of(first_pixel_size(_window)) + _closer)))
	# A window is often made larger right after the game starts.
	if _at_start:
		_show_lot()
	else:
		_go_to(_center)


func _show_lot() -> void:
	var covered := (covered_below + START_GAP) * _interface_scale()
	_go_to(first_center(_window, pixel_size, lot_size, covered))


func _within_limits(size: int) -> int:
	return clampi(size, smallest_pixel_size(_window), largest_pixel_size(_window))


func _window_size() -> Vector2:
	return get_viewport_rect().size * _interface_scale()


func _interface_scale() -> float:
	return get_viewport().get_final_transform().get_scale().x


## How many times the base picture fits in a window.
static func _fit(window: Vector2) -> float:
	return minf(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y)


## The sizes there are, from the smallest: 1, 2, 4, 6 and so on.
static func size_at(step: int) -> int:
	return maxi(1, step * 2)


## The step of a size, or of the next smaller one there is.
static func step_of(size: int) -> int:
	return size / 2


## What the game starts with. May be larger than what fits the whole base picture,
## so that a 1080p screen gets 2×, also when a title bar and a taskbar take some of
## its height, and a 4K one 4×.
static func first_pixel_size(window: Vector2) -> int:
	return size_at(step_of(floori(_fit(window) * 1.49)))


## Where to centre the view so that the whole lot can be seen: in the middle, or
## as much higher as it takes to clear the lowest `covered` window pixels. If
## the lot doesn't fit above those, it only goes up as far as its top allows.
static func first_center(window: Vector2, pixels: int, size: Vector2i, covered: float) -> Vector2:
	var middle := IsoGrid.point_to_screen(Vector2(size - Vector2i.ONE) / 2.0)
	var half_lot := (IsoGrid.point_to_screen(Vector2(size) - Vector2(0.5, 0.5)).y - middle.y) * pixels
	var spare := maxf(0.0, window.y / 2.0 - half_lot)
	var up := clampf(half_lot + covered - window.y / 2.0, 0.0, spare)
	return middle + Vector2(0, up / pixels)


## Any smaller would show more around the lot than there is.
static func smallest_pixel_size(window: Vector2) -> int:
	return size_at(step_of(floori(_fit(window))))


static func largest_pixel_size(window: Vector2) -> int:
	return maxi(int(CLOSEST), size_at(step_of(roundi(_fit(window) * CLOSEST))))


## The nearest point over the lot. Clamping by cell rather than by screen
## rectangle keeps the lot in sight at its corners too, even zoomed in.
static func keep_on_lot(point: Vector2, size: Vector2i) -> Vector2:
	var cell := IsoGrid.screen_to_point(point)
	return IsoGrid.point_to_screen(cell.clamp(Vector2.ZERO, Vector2(size - Vector2i.ONE)))


## Moves a centre so that units start exactly on window pixels. `window` is in
## window pixels; `pixel_scale` is how many make a unit.
static func snap(point: Vector2, window: Vector2, pixel_scale: float) -> Vector2:
	return (window / 2.0 - (window / 2.0 - point * pixel_scale).round()) / pixel_scale


func _go_to(point: Vector2) -> void:
	_center = keep_on_lot(point, lot_size)
	zoom = Vector2.ONE * pixel_size / _interface_scale()
	position = snap(_center, _window_size(), pixel_size)


func _held(letter: Key, arrow: Key) -> float:
	# Physical keys, so WASD sits in the same place on every keyboard.
	return 1.0 if Input.is_physical_key_pressed(letter) or Input.is_physical_key_pressed(arrow) else 0.0
