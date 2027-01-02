class_name SummaryUi
extends CanvasLayer
## How the night went, over everything else until the player goes on.

const SIZE_X := 400.0
const BAR := Vector2(SIZE_X, 8)
const HAPPY := Color("ff8fb0")
const CONTENT := Color("d9a75a")
const DISAPPOINTED := Color("7a86c8")
const QUIET := Color("b5a98f")
## Someone still rearranging mustn't click it away before they have seen it.
const WAIT := 0.5

var evenings: Evenings
var panel := PanelContainer.new()
var go_on_button := BuildUi.action_button("Next evening (%s)" % NightUi.label_of(NightUi.OPEN_KEY))

var _screen := ColorRect.new()
var _rows := VBoxContainer.new()
var _shown: NightSummary
var _age := 0.0


## How people felt, as parts of one bar.
class MoodBar extends Control:
	var parts: Array[int]
	const COLORS: Array[Color] = [HAPPY, CONTENT, DISAPPOINTED]

	func _init(p_parts: Array[int]) -> void:
		parts = p_parts
		custom_minimum_size = BAR

	func _draw() -> void:
		var total := 0
		for part in parts:
			total += part
		var so_far := 0
		for i in parts.size():
			var from := roundf(size.x * so_far / maxi(1, total))
			so_far += parts[i]
			var to := roundf(size.x * so_far / maxi(1, total))
			draw_rect(Rect2(from, 0, to - from, size.y), COLORS[i])


func _init(p_evenings: Evenings) -> void:
	evenings = p_evenings
	layer = 2
	_screen.theme = BuildUi.make_theme()
	_screen.color = Color(Surroundings.NIGHT, 0.6)
	# Stops the mouse, so that nothing behind it can be changed unseen.
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(middle)
	middle.add_child(panel)
	var outside := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		outside.add_theme_constant_override("margin_" + side, 6)
	panel.add_child(outside)
	outside.add_child(_rows)
	go_on_button.custom_minimum_size.x = 120
	go_on_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go_on_button.pressed.connect(go_on)
	_rows.add_child(go_on_button)
	visible = false


func _process(delta: float) -> void:
	if evenings.summary != _shown:
		_shown = evenings.summary
		_age = 0.0
		if _shown != null:
			_fill(_shown)
	visible = _shown != null
	_age += delta
	go_on_button.disabled = _age < WAIT


func go_on() -> void:
	if _age >= WAIT:
		evenings.go_on()


## Before anything else hears of it: there is only one thing to do here.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if visible and button and button.button_index == MOUSE_BUTTON_RIGHT:
		# It would put down what is in hand, unseen.
		get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if not visible or key == null or key.is_command_or_control_pressed():
		return
	get_viewport().set_input_as_handled()
	if key.pressed and not key.echo and key.physical_keycode == NightUi.OPEN_KEY:
		go_on()


func _fill(summary: NightSummary) -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		if row != go_on_button:
			row.queue_free()
	_rows.add_child(_text("Evening %d is over" % evenings.number, BuildUi.ACCENT))
	_rows.add_child(_text("%d visitors  ·  The market earned %s, %d%% of the %s the stalls took" % [
		summary.visitors, Purse.yen(summary.share), Purse.SHARE_PERCENT, Purse.yen(summary.takings)]))
	_rows.add_child(_text("You now have %s" % Purse.yen(evenings.purse.money)))
	if not summary.stalls.is_empty():
		_rows.add_child(HSeparator.new())
		_rows.add_child(_table(summary))
	_rows.add_child(HSeparator.new())
	_rows.add_child(_text("How people felt as they left", QUIET))
	_rows.add_child(MoodBar.new([summary.happy, summary.content, summary.disappointed]))
	var moods := HBoxContainer.new()
	moods.add_theme_constant_override("separation", 16)
	moods.add_child(_text("%d happy" % summary.happy, HAPPY))
	moods.add_child(_text("%d content" % summary.content, CONTENT))
	moods.add_child(_text("%d disappointed" % summary.disappointed, DISAPPOINTED))
	_rows.add_child(moods)
	_rows.add_child(_text("%d sat down to eat  ·  %d found no seat  ·  %d bought nothing" % [
		summary.sat_down, summary.without_seat, summary.bought_nothing]))
	_rows.add_child(_text(summary.word))
	_rows.add_child(HSeparator.new())
	var remark := _text(summary.observation, BuildUi.ACCENT)
	remark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	remark.custom_minimum_size.x = SIZE_X
	_rows.add_child(remark)
	_rows.add_child(go_on_button)


func _table(summary: NightSummary) -> GridContainer:
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation", 12)
	table.add_theme_constant_override("v_separation", 0)
	for heading: String in ["Stall", "Noticed by", "Sales", "Took", "Your share"]:
		_add_cell(table, heading, QUIET)
	for stall in summary.stalls:
		for value: String in [stall.name, str(stall.noticed), str(stall.bought), Purse.yen(stall.takings), Purse.yen(stall.share)]:
			_add_cell(table, value, BuildUi.TEXT)
	return table


func _add_cell(table: GridContainer, text: String, color: Color) -> void:
	var cell := _text(text, color)
	if table.get_child_count() % table.columns == 0:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	table.add_child(cell)


func _text(text: String, color := BuildUi.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label
