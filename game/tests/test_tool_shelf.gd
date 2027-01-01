extends RefCounted
## What the toolbar offers, and what it says about each thing.

const SampleCatalogue := preload("res://tests/sample_catalogue.gd")


func test_a_few_things_need_no_groups() -> String:
	var shelf := ToolShelf.new(Catalogue.all().slice(0, 6))
	if shelf.groups.size() != 1 or shelf.shown().size() != 6:
		return "six things make %d groups" % shelf.groups.size()
	shelf.show_next()
	return "" if shelf.open == 0 and shelf.numbered(0) == null and shelf.numbered(7) == null else "it went somewhere"


func test_sixteen_things_make_two_groups_of_eight() -> String:
	SampleCatalogue.use()
	var shelf := ToolShelf.new()
	SampleCatalogue.put_back()
	if shelf.groups.size() != 2:
		return "%d groups" % shelf.groups.size()
	for i in 2:
		if shelf.open != i or shelf.shown().size() != 8:
			return "group %d shows %d things" % [shelf.open, shelf.shown().size()]
		for number in range(1, 9):
			var type := shelf.numbered(number)
			if type != shelf.shown()[number - 1] or type.is_stall() != (i == 0):
				return "number %d in group %d is %s" % [number, i, type.name]
		shelf.show_next()
	return "" if shelf.open == 0 else "it doesn't come back to the first"


## More would have no number key, and no room.
func test_the_real_catalogue_fits() -> String:
	for group in ToolShelf.new().groups:
		if group.types.size() > ToolShelf.ROW:
			return "%s has %d things" % [group.name, group.types.size()]
	for type in Catalogue.all():
		if type.about == "":
			return "nothing says what a %s is for" % type.called
	return ""
