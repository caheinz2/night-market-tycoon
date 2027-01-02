class_name BuildUi
extends CanvasLayer
## The toolbar, the panel for what is pointed at, in hand or selected, and the
## note beside the mouse that says why something doesn't fit or can't be used.

const MARGIN := 6
const FONT_SIZE := 9
const PANEL := Color("17142b")
const RAISED := Color("2c2850")
const TEXT := ItemArt.CREAM
const ACCENT := ItemView.SELECTED_COLOR
const TOO_MUCH := Color("ff7a6a")
const BAR_WIDTH := 632.0
## How far to the right the words may go in a wide window, as twice the way from
## its middle. It keeps them clear of the lot, but not far from the bar.
const WIDEST := 952.0
const TOOL_HEIGHT := 58.0
const TOOL_GAP := 2
const BAR_PADDING := 3
const BAR_HEIGHT := TOOL_HEIGHT + 2 * BAR_PADDING
## Buttons are as wide as if there were at least this many, so that a few
## don't stretch along the whole bar.
const FEWEST_IN_ROW := 6
## The room for a picture in a tool button, above the name.
const PICTURE_HEIGHT := 46.0
## A picture may lose this much of its height, at its foot, to be shown larger.
const MAY_LOSE := 0.2
## The lines of text in the corner. Any wider, and at 1080p the first hint would
## reach the lot, whose near corner is in the middle just above the bar.
const WORDS_WIDTH := 176.0
const ACTION_SIZE := Vector2(72, 20)

var builder: Builder
var input: BuildInput
var evenings: Evenings

var toolbar := PanelContainer.new()
## Opens the groups of the shelf. Only there if it has more than one.
var tabs := HBoxContainer.new()
var panel := PanelContainer.new()
var note := PanelContainer.new()
## How far people got at the selected stall on the last evening. In the top left
## corner, as the lot leaves no room for it above the panel.
var report := PanelContainer.new()
## What to do first. Lets the mouse through, as it only tells.
var advice := PanelContainer.new()
## Other panels, at the top of the window, that the note must not end up under.
var top_panels: Array[Control] = []
var tools: Dictionary[StringName, Button] = {}
var costs: Dictionary[StringName, Label] = {}
# Together no wider than the words above them.
var move_button := action_button("Move (M)", 52)
var turn_button := action_button("Turn (R)", 48)
var remove_button := action_button("Remove (Del)", 68)

# The tool button the mouse is over, or null.
var _pointed: ItemType
# The last tool seen in hand, and whether it was taken after pointing at a button.
var _in_hand: ItemType
var _just_picked := false
var _pictures: Array[TextureRect] = []
var _screen := Control.new()
var _stack := VBoxContainer.new()
# Keeps the tabs over the left end of the bar.
var _beside_tabs := MarginContainer.new()
var _title := Label.new()
var _about := Label.new()
var _hint := Label.new()
var _warning := Label.new()
# What the report is about, how many people got how far, and a line about it, which
# is in the panel: what it suggests is done with the buttons there.
var _when := Label.new()
var _could_report := false
var _steps := HBoxContainer.new()
var _finding := Label.new()
var _actions := HBoxContainer.new()
var _note_text := Label.new()
var _advice_text := Label.new()


func _init(p_builder: Builder, p_input: BuildInput, p_evenings: Evenings) -> void:
	builder = p_builder
	input = p_input
	evenings = p_evenings
	_screen.theme = make_theme()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)

	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_theme_constant_override("separation", 2)
	_stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, MARGIN)
	_stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_screen.add_child(_stack)
	# The lot's near corner comes down to the middle of the bar, so what stands on
	# the bar keeps to its ends.
	var ends := HBoxContainer.new()
	ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(ends)
	_fill_tabs()
	_beside_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beside_tabs.add_child(tabs)
	ends.add_child(_beside_tabs)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	words.alignment = BoxContainer.ALIGNMENT_END
	ends.add_child(words)
	_fill_panel()
	words.add_child(panel)
	_wrap(_advice_text)
	advice.add_child(_advice_text)
	advice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(advice)
	_fill_toolbar()
	_stack.add_child(toolbar)

	_fill_report()
	_screen.add_child(report)
	note.add_child(_note_text)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(note)

	move_button.pressed.connect(builder.start_move)
	turn_button.pressed.connect(builder.turn)
	remove_button.pressed.connect(builder.remove_selected)
	builder.changed.connect(refresh)
	input.shelf.changed.connect(_show_group)
	_show_group()
	refresh()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()


func _fit_window() -> void:
	_stack.custom_minimum_size.x = clampf(get_viewport().get_visible_rect().size.x - 2 * MARGIN, BAR_WIDTH, WIDEST)
	_beside_tabs.add_theme_constant_override("margin_left", int((_stack.custom_minimum_size.x - BAR_WIDTH) / 2.0))
	_fit_pictures()


func _process(_delta: float) -> void:
	if evenings.has_reports() != _could_report:
		refresh()  # A stall may stay selected from one evening to the next.
	report.reset_size()  # By itself it only grows.
	_show_advice()
	_place_note()


func refresh() -> void:
	for id in tools:
		tools[id].set_pressed_no_signal(builder.tool != null and builder.tool.id == id)
		var affordable := builder.purse.can_afford(Catalogue.find(id).cost)
		costs[id].add_theme_color_override("font_color", ACCENT if affordable else TOO_MUCH)
		tools[id].get_child(0).modulate = Color.WHITE if affordable else Color(1, 1, 1, 0.35)
	var item := builder.layout.find(builder.selected)
	if builder.tool != _in_hand:
		_in_hand = builder.tool
		_just_picked = _in_hand != null
	# The latest comes first: a thing just picked, by mouse or key, or another
	# one pointed at since, to compare it with what is in hand.
	var described := _pointed if _pointed != null and not _just_picked else builder.tool
	panel.visible = described != null or item != null
	_actions.visible = described == null and item != null and not builder.moving
	turn_button.disabled = not builder.can_turn()
	_about.text = ""
	_hint.text = ""
	_warning.text = ""
	_finding.text = ""
	report.visible = false
	_could_report = evenings.has_reports()
	if described != null:
		_title.text = described.name
		_title.text += "  ·  customers pay %s" % Purse.yen(described.sells_at) if described.is_stall() else ""
		_about.text = described.about
		if described == builder.tool:
			_hint.text = _how_to_place(described)
	elif builder.moving:
		_title.text = "Moving: %s" % item.type.name
		_hint.text = "Click to put it down" + ("  ·  R turns it" if builder.can_turn() else "")
		_hint.text += "\nRight click or Esc to leave it where it was"
	elif item != null:
		_title.text = "%s  ·  refund %s" % [item.type.name, Purse.yen(item.type.cost)]
		_warning.text = builder.warning()
		if item.type.is_stall() and _could_report:
			_show_report(item, evenings.report_on(item.id))
		# With any two of these, the panel would reach up to the lot. What is wrong
		# now matters most, and another click works without being told.
		if _warning.text != "":
			_finding.text = ""
		elif builder.behind() and _finding.text == "":
			_hint.text = "Click again for: %s" % builder.layout.find(builder.behind()).type.name
	for label: Label in [_about, _hint, _warning, _finding]:
		label.visible = label.text != ""
	_note_text.text = builder.reason()
	if _note_text.text == "" and builder.preview_type() != null:
		_note_text.text = builder.warning()
	note.visible = _note_text.text != ""
	_place_note()


func _show_report(item: PlacedItem, found: StallReport) -> void:
	_finding.text = "It hasn't stood here for a whole evening yet." if found == null else found.line()
	report.visible = found != null
	if found == null:
		return
	_when.text = "%s  ·  last evening" % item.type.name
	for step: int in _steps.get_child_count():
		var lost := found.lost_at(step) if step > 0 else 0
		var is_worst := step == found.worst and lost > 0
		var color := TEXT if not is_worst else ACCENT if found.did_well() else TOO_MUCH
		var texts: Array[String] = [str(found.people[step]) + (" −%d" % lost if is_worst else ""), StallReport.STEP_NAMES[step]]
		for i in 2:
			var label: Label = _steps.get_child(step).get_child(i)
			label.text = texts[i]
			label.add_theme_color_override("font_color", color)


func _how_to_place(type: ItemType) -> String:
	if not builder.purse.can_afford(type.cost):
		return "You can't afford it now. Removing something gives all its money back"
	var how := "Drag to paint, %s each" if type.is_ground() else "Click to place for %s"
	return how % Purse.yen(type.cost) + ("  ·  R turns it" if type.has_front() else "") + "\nRight click or Esc to stop"


## On the first evening, and whenever nothing on the lot could earn a thing.
func _show_advice() -> void:
	var has_stall := builder.layout.items().any(func(item: PlacedItem) -> bool: return item.type.is_stall())
	# Whoever has bought land knows all this, and it would cover the price of more.
	advice.visible = not panel.visible and evenings.is_arranging() and builder.layout.size == Land.SMALLEST and (evenings.number == 1 or not has_stall)
	if not has_stall:
		_advice_text.text = "Pick a stall below and place it near the gate, where people come in.\nThe market gets %d%% of what it sells." % Purse.SHARE_PERCENT
	else:
		_advice_text.text = "Lanterns help people notice a stall, and benches let them sit down to eat.\nThey are under \"%s\". Ready? Open the market, top right." % input.shelf.groups[-1].name


## Beside the mouse, but always in the window and clear of the panels.
func _place_note() -> void:
	if not note.visible or not note.is_inside_tree():
		return
	note.reset_size()
	var room := Vector2(_screen.size.x, toolbar.get_global_rect().position.y) - note.size - Vector2(MARGIN, MARGIN)
	note.position = (input.pointer + Vector2(14, 10)).min(room).max(Vector2(MARGIN, MARGIN)).round()
	for part: Control in [panel, tabs]:
		if part.visible and part.get_global_rect().intersects(note.get_global_rect()):
			note.position.y = part.get_global_rect().position.y - note.size.y - MARGIN
	for part: Control in top_panels + [report]:
		if not part.visible:
			continue
		if part.get_global_rect().intersects(note.get_global_rect()):
			note.position.y = part.get_global_rect().end.y + MARGIN


func _fill_panel() -> void:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	panel.add_child(rows)
	_title.add_theme_color_override("font_color", ACCENT)
	_warning.add_theme_color_override("font_color", TOO_MUCH)
	for label: Label in [_title, _about, _hint, _warning, _finding]:
		_wrap(label)
		rows.add_child(label)
	for button: Button in [move_button, turn_button, remove_button]:
		_actions.add_child(button)
	rows.add_child(_actions)


func _fill_report() -> void:
	report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report.position = Vector2(MARGIN, NightUi.HEIGHT + 2 * MARGIN)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	report.add_child(rows)
	_when.add_theme_color_override("font_color", ACCENT)
	rows.add_child(_when)
	rows.add_child(_steps)
	_steps.add_theme_constant_override("separation", 6)
	for step in StallReport.STEP_NAMES:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		for i in 2:
			var label := Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(label)
		_steps.add_child(column)


func _wrap(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WORDS_WIDTH


func _fill_tabs() -> void:
	var groups := input.shelf.groups
	tabs.visible = groups.size() > 1
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.size_flags_vertical = Control.SIZE_SHRINK_END
	for i in groups.size():
		var tab := action_button("", 92)
		tab.toggle_mode = true
		# An edge, as there is no bar behind them to stand out from.
		tab.add_theme_stylebox_override("normal", _box(RAISED, 2, RAISED.lightened(0.15)))
		tab.pressed.connect(input.shelf.show_group.bind(i))
		tabs.add_child(tab)


func _fill_toolbar() -> void:
	toolbar.custom_minimum_size.x = BAR_WIDTH
	toolbar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toolbar.add_theme_stylebox_override("panel", _box(PANEL, BAR_PADDING, RAISED.lightened(0.15)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", TOOL_GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	toolbar.add_child(row)
	var most := FEWEST_IN_ROW
	for group in input.shelf.groups:
		most = maxi(most, group.types.size())
	var width := floorf((BAR_WIDTH - 2 * BAR_PADDING - TOOL_GAP * (most - 1)) / most)
	for group in input.shelf.groups:
		for i in group.types.size():
			var type := group.types[i]
			var button := _tool_button(type, i + 1, width)
			button.pressed.connect(builder.pick_up.bind(type.id))
			button.mouse_entered.connect(_point_at.bind(type))
			button.mouse_exited.connect(_point_away_from.bind(type))
			tools[type.id] = button
			row.add_child(button)


func _show_group() -> void:
	var shelf := input.shelf
	for id in tools:
		tools[id].visible = shelf.shown().any(func(type: ItemType) -> bool: return type.id == id)
	for i in tabs.get_child_count():
		var tab: Button = tabs.get_child(i)
		tab.text = shelf.groups[i].name + (" (Tab)" if i == shelf.next() else "")
		tab.set_pressed_no_signal(i == shelf.open)
	_pointed = null
	refresh()
	if is_inside_tree():
		# Once the buttons have their places, find the one under a mouse that lies
		# still. Until it moved, it would count as being over the lot.
		await get_tree().process_frame
		input.repeat_pointer()


func _point_at(type: ItemType) -> void:
	_pointed = type
	_just_picked = false
	refresh()


## Another button may have been entered before this one is left.
func _point_away_from(type: ItemType) -> void:
	if _pointed == type:
		_pointed = null
		refresh()


func _tool_button(type: ItemType, number: int, width: float) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, TOOL_HEIGHT)

	var picture := TextureRect.new()
	picture.texture = AtlasTexture.new()
	picture.set_meta(&"id", type.id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	_pictures.append(picture)
	button.add_child(picture)

	button.add_child(_line(str(number), Rect2(4, 0, 20, 13), HORIZONTAL_ALIGNMENT_LEFT, ACCENT))
	# The short name, as "Goldfish scooping" is wider than one of eight buttons.
	var short := type.called.left(1).to_upper() + type.called.substr(1)
	button.add_child(_line(short, Rect2(0, TOOL_HEIGHT - 13, width, 13), HORIZONTAL_ALIGNMENT_CENTER, TEXT))
	costs[type.id] = _line(Purse.yen(type.cost), Rect2(0, 0, width - 3, 13), HORIZONTAL_ALIGNMENT_RIGHT, ACCENT)
	button.add_child(costs[type.id])
	for child: Control in button.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


## Shows the tools with one whole window pixel for each unit, two in a large window,
## or at half size in the smallest. A tall one loses a little of its foot rather
## than going down a size. One and a half is for stalls at 1080p, which would look lost
## beside a lantern at two: the full pictures have enough detail to be shrunk to that.
func _fit_pictures() -> void:
	var window_pixels := get_viewport().get_final_transform().get_scale().x
	for picture in _pictures:
		var button: Button = picture.get_parent()
		var small := ItemArt.picture(picture.get_meta(&"id"), Facing.DOWN_LEFT, true)
		# Without the empty edge around it.
		var whole := Rect2(small.image.get_used_rect())
		var room := Vector2(button.custom_minimum_size.x - 2, PICTURE_HEIGHT) * window_pixels
		var times := minf(room.x / whole.size.x, room.y / (whole.size.y * (1.0 - MAY_LOSE)))
		if times >= 0.5:
			# In a small window a bench at 2× would tower over the stalls.
			times = clampf(floorf(times * 2.0) / 2.0, 1.0, clampf(window_pixels - 1.0, 1.0, 2.0)) if times >= 1.0 else 0.5
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if times >= 1.0 and times != 1.5 else CanvasItem.TEXTURE_FILTER_LINEAR
		var seen := Vector2(whole.size.x, minf(whole.size.y, floorf(room.y / times)))
		var shown := seen * times
		var art := ItemArt.picture(picture.get_meta(&"id"), Facing.DOWN_LEFT, times < 1.5)
		# The two sets may differ by a little in where they start.
		var from := whole.position + small.offset - art.offset
		(picture.texture as AtlasTexture).atlas = art.texture
		(picture.texture as AtlasTexture).region = Rect2(from * art.detail, seen * art.detail)
		picture.size = shown / window_pixels
		picture.position = ((room - shown) / 2.0 + Vector2.ONE * window_pixels).floor() / window_pixels


func _line(text: String, area: Rect2, alignment: HorizontalAlignment, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = area.position
	# Not before the theme applies: at the larger default font it would outgrow
	# its area, and labels don't shrink back.
	label.ready.connect(label.set_size.bind(area.size))
	label.horizontal_alignment = alignment
	label.add_theme_color_override("font_color", color)
	# Some pictures reach behind the number or the cost.
	label.add_theme_color_override("font_outline_color", PANEL)
	label.add_theme_constant_override("outline_size", 4)
	return label


static func action_button(text: String, width := ACTION_SIZE.x) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, ACTION_SIZE.y)
	return button


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	theme.set_stylebox("panel", "PanelContainer", _box(PANEL, 4, RAISED.lightened(0.15)))
	theme.set_stylebox("normal", "Button", _box(RAISED, 2))
	theme.set_stylebox("hover", "Button", _box(RAISED.lightened(0.15), 2))
	theme.set_stylebox("pressed", "Button", _box(RAISED.lightened(0.1), 2, ACCENT))
	theme.set_stylebox("hover_pressed", "Button", _box(RAISED.lightened(0.2), 2, ACCENT))
	theme.set_stylebox("disabled", "Button", _box(PANEL, 2, RAISED))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", TEXT.darkened(0.45))
	theme.set_color("font_color", "Label", TEXT)
	theme.set_constant("line_spacing", "Label", 0)
	for container: String in ["HBoxContainer", "VBoxContainer"]:
		theme.set_constant("separation", container, 4)
	return theme


static func _box(color: Color, padding: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(padding)
	box.set_corner_radius_all(2)
	box.anti_aliasing = false
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	return box
