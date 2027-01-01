class_name ToolShelf
extends RefCounted
## The things to choose from, in groups when there are too many for one row.

signal changed

## As many as fit side by side. Each has a number key.
const ROW := 8


class Group:
	var name: String
	var types: Array[ItemType] = []

	func _init(p_name: String) -> void:
		name = p_name


var groups: Array[Group] = []
## Which of the groups is shown.
var open := 0


func _init(types := Catalogue.all()) -> void:
	if types.size() <= ROW:
		groups = [Group.new("Everything")]
		groups[0].types = types
		return
	var stalls := Group.new("Stalls")
	var others := Group.new("Around them")
	for type in types:
		(stalls if type.is_stall() else others).types.append(type)
	for group: Group in [stalls, others]:
		if not group.types.is_empty():
			groups.append(group)


func shown() -> Array[ItemType]:
	return groups[open].types


## The thing with this number in the group that is shown, counting from 1, or null.
func numbered(number: int) -> ItemType:
	return shown()[number - 1] if number >= 1 and number <= shown().size() else null


## The group that show_next() would open.
func next() -> int:
	return (open + 1) % groups.size()


func show_next() -> void:
	show_group(next())


func show_group(index: int) -> void:
	open = index
	changed.emit()
