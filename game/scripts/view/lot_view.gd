class_name LotView
extends Node2D
## The lot and what stands on it. Cell (0, 0) is centred on this node.

## Paths go here, under everything that stands.
var ground := Node2D.new()
## Items and, later, people: children are drawn from the back to the front by
## their y position, which is where they touch the ground.
var things := Node2D.new()


func _init() -> void:
	things.y_sort_enabled = true
	add_child(ground)
	add_child(things)


## Adds an item. Change it later with show_item; free it to remove it.
func add_item(id: StringName, cell: Vector2i, facing := 0, preview := ItemView.Preview.NONE) -> ItemView:
	var view := ItemView.new()
	view.show_item(id, cell, facing, preview)
	(ground if view.type.is_ground() else things).add_child(view)
	return view
