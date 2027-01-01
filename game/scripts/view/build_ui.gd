class_name BuildUi
extends CanvasLayer
## The toolbar, the panel for what is selected or in hand, and the note beside
## the mouse that says why something doesn't fit.

const MARGIN := 6
const FONT_SIZE := 9
const PANEL := Color("17142b")
const RAISED := Color("2c2850")
const TEXT := ItemArt.CREAM
const ACCENT := ItemView.SELECTED_COLOR
const TOO_MUCH := Color("ff7a6a")
const TOOL_SIZE := Vector2(92, 62)
## The room for a picture in a tool button, and its middle.
const PICTURE_ROOM := Vector2(50, 38)
const PICTURE_MIDDLE := Vector2(46, 18.5)
const ACTION_SIZE := Vector2(72, 20)

var builder: Builder
var input: BuildInput
var evenings: Evenings

var toolbar := PanelContainer.new()
var panel := PanelContainer.new()
var note := PanelContainer.new()
## What to do first. Lets the mouse through, as it only tells.
var advice := PanelContainer.new()
## Another panel, at the top of the window, that the note must not end up under.
var top_panel: Control
var tools: Dictionary[StringName, Button] = {}
var costs: Dictionary[StringName, Label] = {}
var move_button := action_button("Move (M)")
var turn_button := action_button("Turn (R)")
var remove_button := action_button("Remove (Del)")

var _pictures: Array[TextureRect] = []
var _screen := Control.new()
var _title := Label.new()
var _hint := Label.new()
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

	# As wide as the toolbar, so that the panel lines up with its left end.
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, MARGIN)
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_screen.add_child(stack)
	_fill_panel()
	stack.add_child(panel)
	advice.add_child(_advice_text)
	advice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	advice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stack.add_child(advice)
	_fill_toolbar()
	stack.add_child(toolbar)

	note.add_child(_note_text)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(note)

	move_button.pressed.connect(builder.start_move)
	turn_button.pressed.connect(builder.turn)
	remove_button.pressed.connect(builder.remove_selected)
	builder.changed.connect(refresh)
	refresh()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_pictures)
	_fit_pictures()


func _process(_delta: float) -> void:
	_show_advice()
	_place_note()


func refresh() -> void:
	for id in tools:
		tools[id].set_pressed_no_signal(builder.tool != null and builder.tool.id == id)
		var affordable := builder.purse.can_afford(Catalogue.find(id).cost)
		costs[id].add_theme_color_override("font_color", ACCENT if affordable else TOO_MUCH)
		tools[id].get_child(0).modulate = Color.WHITE if affordable else Color(1, 1, 1, 0.35)
	var item := builder.layout.find(builder.selected)
	panel.visible = builder.tool != null or item != null
	_actions.visible = item != null and not builder.moving
	_hint.visible = not _actions.visible
	turn_button.disabled = not builder.can_turn()
	if builder.tool != null:
		_title.text = "Placing: %s  ·  %s" % [builder.tool.name, Purse.yen(builder.tool.cost)]
		_hint.text = "Hold and drag to paint" if builder.tool.is_ground() else "Click to place"
		if builder.tool.has_front():
			_hint.text += "  ·  R turns it"
		if not builder.purse.can_afford(builder.tool.cost):
			_hint.text = "You can't afford it now. Removing something gives all its money back"
		_hint.text += "\nRight click or Esc to stop"
	elif builder.moving:
		_title.text = "Moving: %s" % item.type.name
		_hint.text = "Click to put it down" + ("  ·  R turns it" if builder.can_turn() else "")
		_hint.text += "\nRight click or Esc to leave it where it was"
	elif item != null:
		_title.text = "%s  ·  removing it gives %s back" % [item.type.name, Purse.yen(item.type.cost)]
		if builder.behind():
			_title.text += "  ·  click again for: %s" % builder.layout.find(builder.behind()).type.name
	_note_text.text = builder.reason()
	note.visible = _note_text.text != ""
	_place_note()


## On the first evening, and whenever nothing on the lot could earn a thing.
func _show_advice() -> void:
	var has_stall := builder.layout.items().any(func(item: PlacedItem) -> bool: return item.type.is_stall())
	advice.visible = not panel.visible and evenings.is_arranging() and (evenings.number == 1 or not has_stall)
	if not has_stall:
		_advice_text.text = "Pick a stall below and place it near the gate, where people come in.\nThe market gets %d%% of what it sells." % Purse.SHARE_PERCENT
	else:
		_advice_text.text = "Lanterns help people notice a stall, and benches let them sit down to eat.\nReady? Open the market, at the top right."


## Beside the mouse, but always in the window and clear of the panels.
func _place_note() -> void:
	if not note.visible or not note.is_inside_tree():
		return
	note.reset_size()
	var floor_y := (panel if panel.visible else toolbar).get_global_rect().position.y
	var room := Vector2(_screen.size.x, floor_y) - note.size - Vector2(MARGIN, MARGIN)
	note.position = (input.pointer + Vector2(14, 10)).min(room).max(Vector2(MARGIN, MARGIN)).round()
	if top_panel and top_panel.get_global_rect().intersects(note.get_global_rect()):
		note.position.y = top_panel.get_global_rect().end.y + MARGIN


func _fill_panel() -> void:
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	_title.add_theme_color_override("font_color", ACCENT)
	rows.add_child(_title)
	rows.add_child(_hint)
	for button: Button in [move_button, turn_button, remove_button]:
		_actions.add_child(button)
	rows.add_child(_actions)


func _fill_toolbar() -> void:
	var row := HBoxContainer.new()
	toolbar.add_child(row)
	var types := Catalogue.all()
	for i in types.size():
		var button := _tool_button(types[i], i + 1)
		button.pressed.connect(builder.pick_up.bind(types[i].id))
		tools[types[i].id] = button
		row.add_child(button)


func _tool_button(type: ItemType, number: int) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = TOOL_SIZE

	var picture := TextureRect.new()
	var art := ItemArt.picture(type.id, Facing.DOWN_LEFT)
	# Without the empty edge that a glow leaves around it.
	var drawn := AtlasTexture.new()
	drawn.atlas = art.texture
	drawn.region = art.image.get_used_rect()
	picture.texture = drawn
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	_pictures.append(picture)
	button.add_child(picture)

	button.add_child(_line(str(number), Rect2(5, 1, 20, 13), HORIZONTAL_ALIGNMENT_LEFT, ACCENT))
	button.add_child(_line(type.name, Rect2(0, 35, TOOL_SIZE.x, 13), HORIZONTAL_ALIGNMENT_CENTER, TEXT))
	costs[type.id] = _line(Purse.yen(type.cost), Rect2(0, 47, TOOL_SIZE.x, 13), HORIZONTAL_ALIGNMENT_CENTER, ACCENT)
	button.add_child(costs[type.id])
	for child: Control in button.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


## Shows the tools with one or two whole window pixels for each art pixel. Tall
## ones go at half size in a small window, and only the smallest shrinks them further.
func _fit_pictures() -> void:
	var window_pixels := get_viewport().get_final_transform().get_scale().x
	for picture in _pictures:
		var size := picture.texture.get_size()
		var room := PICTURE_ROOM * window_pixels / size
		var times := minf(room.x, room.y)
		if times >= 0.5:
			times = minf(2.0, floorf(times)) if times >= 1.0 else 0.5
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if times >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
		var shown := size * times
		picture.size = shown / window_pixels
		picture.position = (PICTURE_MIDDLE * window_pixels - shown / 2.0).floor() / window_pixels


func _line(text: String, area: Rect2, alignment: HorizontalAlignment, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = area.position
	# Not before the theme applies: at the larger default font it would outgrow
	# its area, and labels don't shrink back.
	label.ready.connect(label.set_size.bind(area.size))
	label.horizontal_alignment = alignment
	label.add_theme_color_override("font_color", color)
	return label


static func action_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = ACTION_SIZE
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
