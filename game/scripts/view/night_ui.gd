class_name NightUi
extends CanvasLayer
## Shows the evening, the money and how much of the evening is left in one top
## corner, and opens the market and sets the speed in the other. The lot's far
## corner can come up to the top of the window between them.

# By place on the keyboard, like the keys that move the view: by letter, some
# keyboards would have the two share a key.
const OPEN_KEY := KEY_O
const SPEED_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const SPEED_SIZE := Vector2(68, 20)
## Of both panels.
const HEIGHT := 28.0

## Someone wants to begin again with an empty lot, and should be asked first.
signal start_over_wanted

var evenings: Evenings
var night_run: NightRun
var auto_save: AutoSave
## On the left, what there is to know, and on the right, what there is to press.
var status := PanelContainer.new()
var controls := PanelContainer.new()
var open_button := BuildUi.action_button("Open the market (%s)" % label_of(OPEN_KEY))
## Only there while arranging, and once there is a market to lose.
var start_over_button := BuildUi.action_button("Start over")
var pause_button := BuildUi.action_button("Pause (Space)")
var speed_buttons: Dictionary[int, Button] = {}

var _evening := Label.new()
var _money := Label.new()
var _not_saved := Label.new()
var _clock := HBoxContainer.new()
var _speeds := HBoxContainer.new()
var _dial := Dial.new()
var _time := Label.new()


## A lit disc that empties clockwise as the evening passes.
class Dial extends Control:
	const RADIUS := 8.0
	var left := 1.0:
		set(value):
			if value != left:
				left = value
				queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(20, 20)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := size / 2.0
		draw_circle(middle, RADIUS + 1.0, BuildUi.RAISED.lightened(0.15))
		draw_circle(middle, RADIUS, BuildUi.PANEL)
		if left <= 0.0:
			return
		var wedge := PackedVector2Array([middle])
		for i in 33:
			wedge.append(middle + Vector2.UP.rotated(TAU * lerpf(1.0 - left, 1.0, i / 32.0)) * RADIUS)
		draw_colored_polygon(wedge, ItemArt.PAPER if left > 0.15 else SymbolArt.COLORS["R"])


func _init(p_evenings: Evenings, p_auto_save: AutoSave) -> void:
	evenings = p_evenings
	auto_save = p_auto_save
	night_run = evenings.night_run
	var screen := Control.new()
	screen.theme = BuildUi.make_theme()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, BuildUi.MARGIN)
	controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, BuildUi.MARGIN)
	controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	screen.add_child(status)
	screen.add_child(controls)

	var row := HBoxContainer.new()
	status.add_child(row)
	row.add_theme_constant_override("separation", 8)
	# As high as the other panel, also without the clock.
	row.custom_minimum_size.y = BuildUi.ACTION_SIZE.y
	for label: Label in [_evening, _money, _not_saved]:
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
	_money.add_theme_color_override("font_color", BuildUi.ACCENT)
	_not_saved.text = "Not saved"
	_not_saved.add_theme_color_override("font_color", BuildUi.TOO_MUCH)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money.custom_minimum_size.x = 38
	open_button.custom_minimum_size.x = 120
	open_button.pressed.connect(open)
	row.add_child(_clock)
	_clock.add_child(_dial)
	# Wide enough for any time, so the panel doesn't change size with it.
	_time.custom_minimum_size.x = 34
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.add_child(_time)
	var choices := HBoxContainer.new()
	controls.add_child(choices)
	start_over_button.pressed.connect(start_over_wanted.emit)
	choices.add_child(start_over_button)
	choices.add_child(open_button)
	choices.add_child(_speeds)
	pause_button.pressed.connect(night_run.toggle_pause)
	_add_choice(pause_button)
	for i in NightRun.SPEEDS.size():
		var times := NightRun.SPEEDS[i]
		var button := BuildUi.action_button("%d× (%s)" % [times, label_of(SPEED_KEYS[i])])
		button.pressed.connect(night_run.set_speed.bind(times))
		speed_buttons[times] = button
		_add_choice(button)
	_refresh()


func _add_choice(button: Button) -> void:
	button.toggle_mode = true
	button.custom_minimum_size = SPEED_SIZE
	_speeds.add_child(button)


func open() -> void:
	if evenings.is_arranging():
		# So that an odd night can be looked at again.
		print("Evening %d with seed %d, about %d people" % [evenings.number, evenings.seed_tonight(), evenings.crowd])
		evenings.open()


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	_evening.text = "Evening %d" % evenings.number
	_money.text = Purse.yen(evenings.purse.money)
	open_button.visible = not night_run.is_running()
	start_over_button.visible = evenings.is_arranging() and auto_save.has_begun()
	_not_saved.visible = auto_save.file != null and not auto_save.file.is_up_to_date
	_clock.visible = night_run.is_running()
	_speeds.visible = night_run.is_running()
	_dial.left = night_run.left()
	_time.text = night_run.clock()
	pause_button.set_pressed_no_signal(night_run.paused)
	for times in speed_buttons:
		speed_buttons[times].set_pressed_no_signal(not night_run.paused and night_run.speed == times)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.is_command_or_control_pressed():
		return
	if key.physical_keycode == OPEN_KEY:
		open()
	elif key.keycode == KEY_SPACE:
		night_run.toggle_pause()
	elif key.physical_keycode in SPEED_KEYS:
		night_run.set_speed(NightRun.SPEEDS[SPEED_KEYS.find(key.physical_keycode)])


## What is printed on a key on the player's own keyboard.
static func label_of(physical: Key) -> String:
	var printed := KEY_NONE
	if DisplayServer.get_name() != "headless":
		printed = DisplayServer.keyboard_get_label_from_physical(physical)
	return OS.get_keycode_string(physical if printed == KEY_NONE else printed)
