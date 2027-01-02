class_name MessageUi
extends CanvasLayer
## Something to read or to answer before anything else, over everything.

const SIZE_X := 300.0
const BUTTON_X := 116.0

var panel := PanelContainer.new()
## Does what was asked about. Only by mouse, so that no key does it by accident.
var yes_button := BuildUi.action_button("", BUTTON_X)
var close_button := BuildUi.action_button("", BUTTON_X)

var _text := Label.new()
var _on_yes := Callable()


func _init() -> void:
	# Above the summary.
	layer = 3
	visible = false
	var screen := ColorRect.new()
	screen.theme = BuildUi.make_theme()
	screen.color = Color(Surroundings.NIGHT, 0.6)
	# Stops the mouse, so that nothing behind it can be changed unseen.
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(middle)
	middle.add_child(panel)
	var outside := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		outside.add_theme_constant_override("margin_" + side, 6)
	panel.add_child(outside)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	outside.add_child(rows)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = SIZE_X
	rows.add_child(_text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	rows.add_child(buttons)
	for button: Button in [yes_button, close_button]:
		buttons.add_child(button)
	yes_button.pressed.connect(_say_yes)
	close_button.pressed.connect(hide)


func tell(text: String) -> void:
	_show(text, "", "Go on (Esc)", Callable())


func ask(text: String, yes: String, no: String, on_yes: Callable) -> void:
	_show(text, yes, no + " (Esc)", on_yes)


func _show(text: String, yes: String, close: String, on_yes: Callable) -> void:
	_text.text = text
	yes_button.text = yes
	yes_button.visible = yes != ""
	close_button.text = close
	_on_yes = on_yes
	show()


func _say_yes() -> void:
	hide()
	_on_yes.call()


## Before anything else hears of it.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var button := event as InputEventMouseButton
	var key := event as InputEventKey
	if key and not key.is_command_or_control_pressed():
		get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			hide()
	elif button and button.button_index == MOUSE_BUTTON_RIGHT:
		# It would put down what is in hand, unseen.
		get_viewport().set_input_as_handled()
