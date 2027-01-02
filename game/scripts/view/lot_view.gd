class_name LotView
extends Node2D
## The lot and what stands on it. Cell (0, 0) is centred on this node.

## Paths go here, under everything that stands.
var ground := Node2D.new()
var shadows := ShadowView.new()
## What the thing in hand or selected does: on the paths, under what stands.
var effect := EffectView.new()
## Items and people: children are drawn from the back to the front by
## their y position, which is where they touch the ground.
var things := Node2D.new()

var _placed: Dictionary[int, ItemView] = {}
# Whether to use the pictures for small windows.
var _small := false


func _init() -> void:
	things.y_sort_enabled = true
	add_child(ground)
	add_child(shadows)
	add_child(effect)
	add_child(things)


## Adds an item. Change it later with show_item; free it to remove it.
func add_item(id: StringName, cell: Vector2i, facing := 0, preview := ItemView.Preview.NONE) -> ItemView:
	var view := ItemView.new()
	view.small = _small
	view.show_item(id, cell, facing, preview)
	(ground if view.type.is_ground() else things).add_child(view)
	return view


## Shows everything with the pictures for small windows, or with the full ones.
func show_detail(small: bool) -> void:
	if small == _small:
		return
	_small = small
	for child in ground.get_children() + things.get_children():
		var view := child as ItemView
		if view != null:
			view.small = small
			view.show_item(view.type.id, view.cell, view.facing, view.preview)


## Makes the pictures and the light match a layout, changing only what differs.
func show_layout(layout: MarketLayout) -> void:
	EveningLight.show_layout(layout)
	shadows.show_layout(layout)
	for id: int in _placed.keys():
		if layout.find(id) == null:
			_placed[id].free()
			_placed.erase(id)
	for item in layout.items():
		if not _placed.has(item.id):
			_placed[item.id] = add_item(item.type.id, item.cell, item.facing)
			continue
		var view := _placed[item.id]
		if view.cell != item.cell or view.facing != item.facing:
			view.show_item(item.type.id, item.cell, item.facing)


## Shows how late it is, `evening` going from 0 to 1, and whether the stalls are
## at work. `seconds` have passed since the last time.
func show_evening(evening: float, is_open: bool, seconds: float) -> void:
	EveningLight.show_sky(evening)
	for view: ItemView in _placed.values():
		if view.smoke != null:
			view.smoke.is_on = is_open
			view.smoke.pass_time(seconds)
			# A new evening begins with clear air, however soon it comes.
			if evening == 0.0 and not is_open:
				view.smoke.clear()


## The picture of a placed item, or null.
func view_of(id: int) -> ItemView:
	return _placed.get(id)


func stall_views() -> Array[ItemView]:
	return _placed.values().filter(func(view: ItemView) -> bool: return view.type.is_stall())


## The ids of the placed items drawn at a point of this node, nearest first,
## followed by what stands on the cell there if the point just misses it.
func ids_at(point: Vector2, layout: MarketLayout) -> Array[int]:
	var ids: Array[int] = []
	for id in _placed:
		if _placed[id].covers(point):
			ids.append(id)
	ids.sort_custom(_is_nearer)
	var standing := layout.standing_at(IsoGrid.screen_to_cell(point))
	if standing != null and not standing.id in ids:
		ids.append(standing.id)
	return ids


func _is_nearer(a: int, b: int) -> bool:
	var a_stands := not _placed[a].type.is_ground()
	var b_stands := not _placed[b].type.is_ground()
	if a_stands != b_stands:
		return a_stands
	return _placed[a].position.y > _placed[b].position.y
