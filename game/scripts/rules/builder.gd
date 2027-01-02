class_name Builder
extends RefCounted
## Turns pointing, clicking and dragging into changes to a MarketLayout.
##
## It is always in one of three states: placing a new item (`tool` is set),
## moving a placed one (`moving`), or neither, when a click selects. It
## pays for what it places, and gets the money back for what it removes. It
## knows nothing about the screen: the caller says which cell and which drawn
## items the pointer is over.

## Something the player can see has changed: the layout, the preview or the selection.
signal changed

var layout: MarketLayout
var purse: Purse
## What is being placed, or null.
var tool: ItemType
## The id of the selected item, or 0. Kept while it is being moved.
var selected := 0
var moving := false

# Kept from one tool to the next, so a row of different stalls lines up.
var _tool_facing := Facing.DOWN_LEFT
var _move_facing := 0
var _on_lot := false
var _cell: Vector2i
var _under: Array[int] = []
# While a path is being painted, the cell it has reached.
var _painting := false
var _painted_to: Vector2i
# Without this, every item placed would at once be reported as in the way.
var _just_placed := false
# The last effect worked out, and what it was worked out for.
var _effect: ThingEffect
var _effect_for := []


func _init(p_layout: MarketLayout, p_purse := Purse.new()) -> void:
	layout = p_layout
	purse = p_purse
	# What fits the purse is part of what the player sees.
	purse.changed.connect(changed.emit)


## Picks up a new item to place. The one already in hand is put down instead.
func pick_up(type_id: StringName) -> void:
	var type := Catalogue.find(type_id)
	tool = null if type == tool else type
	selected = 0
	moving = false
	_painting = false
	_just_placed = false
	changed.emit()


## Backs out one step: the tool or the move first, then the selection.
func cancel() -> void:
	if tool != null:
		tool = null
	elif moving:
		moving = false
	else:
		selected = 0
	_painting = false
	_just_placed = false
	changed.emit()


## Puts down and forgets everything, for when the lot is about to change as a whole.
func let_go() -> void:
	tool = null
	moving = false
	selected = 0
	_painting = false
	_just_placed = false
	_on_lot = false
	_under.clear()
	changed.emit()


## The pointer is over a cell, which may be off the lot. `under` holds the ids
## of the items drawn there, nearest first.
func point_at(cell: Vector2i, under: Array[int] = []) -> void:
	if _on_lot and cell == _cell and under == _under:
		return
	if cell != _cell:
		_just_placed = false
	_on_lot = true
	_cell = cell
	_under = under.duplicate()
	if _painting:
		_paint_to(cell)
	changed.emit()


## The pointer is over something else, such as the toolbar.
func point_away() -> void:
	if not _on_lot:
		return
	_on_lot = false
	_under.clear()
	changed.emit()


## The main button went down where the pointer is.
func press() -> void:
	if not _on_lot:
		return
	if tool != null:
		if _buy(_cell, _tool_facing):
			_just_placed = true
		if tool.is_ground() and purse.can_afford(tool.cost):
			_painting = true
			_painted_to = _cell
	elif moving:
		moving = layout.move(selected, _cell, _move_facing) != ""
	else:
		# Pressing again reaches what the selected item hides.
		selected = _next_under()
	changed.emit()


## The main button came up, wherever the pointer is by now.
func release() -> void:
	if _painting:
		_painting = false
		_just_placed = true
		changed.emit()


## Turns whatever is in hand, or else the selected item, clockwise.
func turn() -> void:
	if tool != null:
		if tool.has_front():
			_tool_facing = Facing.normalized(_tool_facing + 1)
			_just_placed = false
	elif moving:
		_move_facing = Facing.normalized(_move_facing + 1)
	elif can_turn():
		# A quarter turn may not fit, but a half turn covers the same cells.
		var item := layout.find(selected)
		for quarters in [1, 2]:
			if layout.move(selected, item.cell, item.facing + quarters) == "":
				break
	changed.emit()


func start_move() -> void:
	var item := layout.find(selected)
	# Starting again would forget how far it has been turned.
	if item != null and not moving:
		moving = true
		_just_placed = false
		_move_facing = item.facing
		changed.emit()


func remove_selected() -> void:
	var item := layout.find(selected)
	if item != null:
		layout.remove(selected)
		_under.erase(selected)
		selected = 0
		moving = false
		purse.add(item.type.cost)
		changed.emit()


## Buys a strip of land beside the lot. Returns false if it isn't for sale (any
## more), or costs more than there is.
func buy_land(offer: Land.Offer) -> bool:
	for current in Land.offers(layout.size):
		if current.size_then == offer.size_then and purse.can_afford(current.cost):
			# Paying tells everyone to look again, so the land has to be there by then.
			layout.grow(current.size_then)
			purse.pay(current.cost)
			return true
	return false


## Whether the selected item has a front to turn.
func can_turn() -> bool:
	var item := layout.find(selected)
	return item != null and item.type.has_front()


## What to show at preview_cell(), or null for no preview.
func preview_type() -> ItemType:
	if not _on_lot or _painting or _just_placed:
		return null
	return layout.find(selected).type if moving else tool


func preview_cell() -> Vector2i:
	return _cell


func preview_facing() -> int:
	return _move_facing if moving else _tool_facing


## Why the preview doesn't fit, or "" if it does or there is none.
func reason() -> String:
	var type := preview_type()
	if type == null:
		return ""
	if not moving and not purse.can_afford(type.cost):
		return "Costs %s, you have %s" % [Purse.yen(type.cost), Purse.yen(purse.money)]
	return layout.why_not(type.id, _cell, preview_facing(), selected if moving else 0)


## Why nobody could use the thing in hand where the pointer is, or the selected
## one where it stands, and what to do about it; "" if they can. It may be there
## all the same: the player may be about to clear the way.
func warning() -> String:
	var shown := effect()
	if shown == null:
		return ""
	if shown.only_queue > 0:
		return "Only %d can queue here. Keep %d cells clear in front" % [shown.only_queue, CrowdTuning.ROOM_TO_QUEUE]
	if shown.blocked == ThingEffect.Blocked.NO:
		return ""
	var type := preview_type() if preview_type() != null else layout.find(selected).type
	if type.kind == ItemType.Kind.DECORATION:
		return "Nobody can get to it here. Clear a way to it"
	var text := "Nobody can %s here: " % ("buy" if type.is_stall() else "sit")
	match shown.blocked:
		ThingEffect.Blocked.FACES_OUT:
			text += "it faces out of the lot."
		ThingEffect.Blocked.IN_FRONT:
			text += "something is in front."
		ThingEffect.Blocked.NO_WAY:
			text += "there is no way to its front."
	if shown.turning_helps:
		return text + " R turns it"
	return text + (" Clear a way to it" if shown.blocked == ThingEffect.Blocked.NO_WAY else " Make room around it")


## What the thing in hand would do where the pointer is, or what the selected one
## does; null if there is neither, or it doesn't fit there. A lack of money doesn't
## matter: it is worth seeing what to save for.
func effect() -> ThingEffect:
	var type := preview_type()
	var wanted := []
	if type != null:
		wanted = [layout.version, type.id, _cell, preview_facing(), selected]
	elif selected != 0 and not moving:
		wanted = [layout.version, selected]
	# The pointer often moves within a cell, and this takes some work.
	if wanted != _effect_for:
		_effect_for = wanted
		if type != null:
			_effect = ThingEffect.if_put(layout, type, _cell, preview_facing(), selected)
		else:
			_effect = ThingEffect.of_placed(layout, selected) if wanted else null
	return _effect


## The item a click would select, or 0. Not one hidden by the selected item:
## pointing at a thing shouldn't light up another.
func hovered() -> int:
	if tool != null or moving or _under.is_empty() or _under[0] == selected:
		return 0
	return _next_under()


## What another click on the selected item would select instead, or 0.
func behind() -> int:
	if moving or not selected in _under or _under.size() == 1:
		return 0
	return _next_under()


func _buy(cell: Vector2i, facing := 0) -> bool:
	if not purse.can_afford(tool.cost) or layout.place(tool.id, cell, facing) == 0:
		return false
	return purse.pay(tool.cost)


func _next_under() -> int:
	return _under[(_under.find(selected) + 1) % _under.size()] if _under else 0


## Fills in the cells a quick drag jumped over, always through their edges so
## that people can walk along the result.
func _paint_to(goal: Vector2i) -> void:
	while _painted_to != goal:
		var left := goal - _painted_to
		if absi(left.x) >= absi(left.y):
			_painted_to.x += signi(left.x)
		else:
			_painted_to.y += signi(left.y)
		_buy(_painted_to)
