class_name BuildInput
extends Node
## Passes the mouse and keyboard on to a Builder, and shows its preview,
## selection and changes on the lot.

const NUMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
const KEYPAD: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9]

var builder: Builder
var lot: LotView
## What the number keys pick from.
var shelf := ToolShelf.new()
## Where the mouse is in the window, in the interface's units.
var pointer: Vector2

var _preview: ItemView
var _in_window := false
var _marked: Array[int] = []


func _init(p_builder: Builder, p_lot: LotView) -> void:
	builder = p_builder
	lot = p_lot
	builder.changed.connect(refresh)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_in_window = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_in_window = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# The button may come up while another program is listening.
		builder.release()


## Every frame, because the view can move under a mouse that lies still.
func _process(_delta: float) -> void:
	if _in_window and get_viewport().gui_get_hovered_control() == null:
		_point()
	else:
		builder.point_away()


## Sees events before the interface does, which would otherwise swallow them,
## such as the end of a drag that finishes over the toolbar.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse:
		pointer = mouse.position
		# A drag is still reported after it has left the window.
		_in_window = get_viewport().get_visible_rect().has_point(pointer)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		builder.release()
	elif button and button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		# Backing out works everywhere, also over the panel that explains it.
		builder.cancel()


## Only gets what the interface has left alone.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _in_window:
		# Not left to _process, so that a drag passes through every point reported.
		_point()
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_point()
		# The second half of a double click would select what is behind.
		if not button.double_click or builder.tool != null or builder.moving:
			builder.press()
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and not key.is_command_or_control_pressed():
		_press_key(key)


func _press_key(key: InputEventKey) -> void:
	# By place on the keyboard: some layouts need Shift to type digits.
	var number := maxi(NUMBER_KEYS.find(key.physical_keycode), KEYPAD.find(key.physical_keycode))
	if number >= 0:
		if shelf.numbered(number + 1) != null:
			builder.pick_up(shelf.numbered(number + 1).id)
		return
	match key.keycode:
		KEY_TAB:
			if shelf.groups.size() > 1:
				shelf.show_next()
		KEY_R:
			builder.turn()
		KEY_M:
			builder.start_move()
		KEY_DELETE, KEY_BACKSPACE:
			builder.remove_selected()
		KEY_ESCAPE:
			builder.cancel()


## Tells the interface where the mouse is, for when something has changed under it.
func repeat_pointer() -> void:
	if _in_window:
		var motion := InputEventMouseMotion.new()
		motion.position = pointer
		get_viewport().push_input(motion, true)


func _point() -> void:
	var at := lot.get_global_transform_with_canvas().affine_inverse() * pointer
	builder.point_at(IsoGrid.screen_to_cell(at), lot.ids_at(at, builder.layout))


## Brings the lot in line with the builder.
func refresh() -> void:
	lot.show_layout(builder.layout)
	_show_highlights()
	_show_preview()
	lot.effect.show_effect(builder.effect(), lot, builder.layout.size)


func _show_highlights() -> void:
	for id in _marked:
		var view := lot.view_of(id)
		if view:
			view.highlight = ItemView.Highlight.NONE
	_marked = [builder.hovered(), builder.selected]
	if builder.hovered():
		lot.view_of(builder.hovered()).highlight = ItemView.Highlight.HOVERED
	if builder.selected:
		lot.view_of(builder.selected).highlight = \
				ItemView.Highlight.LIFTED if builder.moving else ItemView.Highlight.SELECTED


func _show_preview() -> void:
	var type := builder.preview_type()
	# Paths and standing things live in different layers, so start afresh.
	if _preview and _preview.type != type:
		_preview.free()
		_preview = null
	if type == null:
		return
	var state := ItemView.Preview.FITS if builder.reason() == "" else ItemView.Preview.BLOCKED
	if _preview:
		_preview.show_item(type.id, builder.preview_cell(), builder.preview_facing(), state)
	else:
		_preview = lot.add_item(type.id, builder.preview_cell(), builder.preview_facing(), state)
