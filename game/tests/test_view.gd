extends RefCounted

const LOT := Vector2i(12, 12)


func test_every_item_has_a_picture() -> String:
	for type in Catalogue.all():
		var seen: Array[PackedByteArray] = []
		for facing in 4:
			var data := ItemArt.picture(type.id, facing).image.get_data()
			if type.has_front() and data in seen:
				return "%s looks the same in two facings" % type.id
			seen.append(data)
	return ""


## By outline alone, so that colour can't be what tells them apart.
func test_stalls_differ_in_shape() -> String:
	var stalls := Catalogue.all().filter(func(type: ItemType) -> bool: return type.is_stall())
	for facing in 4:
		for a: ItemType in stalls:
			for b: ItemType in stalls:
				if a != b:
					var shared := _shared_outline(ItemArt.picture(a.id, facing), ItemArt.picture(b.id, facing))
					if shared > 0.85:
						return "%s and %s share %d%% of their shape, facing %d" % [a.id, b.id, shared * 100, facing]
	return ""


func test_nearer_things_cover_farther_ones() -> String:
	var middle := Vector2i(5, 5)
	for a: ItemType in [Catalogue.find(&"ramen"), Catalogue.find(&"lantern")]:
		for b: ItemType in [Catalogue.find(&"ramen"), Catalogue.find(&"lantern")]:
			for turns in 16:
				var a_cells := a.cells(middle, turns % 4)
				for x in range(1, 10):
					for y in range(1, 10):
						var b_cells := b.cells(Vector2i(x, y), turns / 4)
						var expected := _order(a_cells, b_cells)
						var got := signf(ItemView.sort_y(b_cells) - ItemView.sort_y(a_cells))
						if expected != 0 and got != expected:
							return "%s and %s are drawn in the wrong order" % [a_cells, b_cells]
	return ""


func test_people_sort_among_stalls() -> String:
	for facing in 4:
		var stall := Catalogue.find(&"ramen").cells(Vector2i(5, 5), facing)
		for x in range(3, 9):
			for y in range(3, 9):
				var person: Array[Vector2i] = [Vector2i(x, y)]
				var expected := _order(stall, person)
				var got := signf(IsoGrid.cell_to_screen(person[0]).y - ItemView.sort_y(stall))
				if expected != 0 and got != expected:
					return "a person at %s is on the wrong side of %s" % [person, stall]
	return ""


func test_an_item_stays_on_whole_pixels() -> String:
	var view := ItemView.new()
	for type in Catalogue.all():
		for facing in 4:
			view.show_item(type.id, Vector2i(7, 3), facing)
			var corner: Vector2 = view.position + (view.get_child(0) as Node2D).position
			if not corner.is_equal_approx(corner.round()):
				view.free()
				return "%s facing %d starts at %s" % [type.id, facing, corner]
	view.free()
	return ""


func test_paths_lie_under_everything() -> String:
	var lot := LotView.new()
	var path := lot.add_item(&"path", Vector2i(9, 9))
	var bench := lot.add_item(&"bench", Vector2i(1, 1))
	var ok := path.get_parent() == lot.ground and bench.get_parent() == lot.things \
			and lot.ground.get_index() < lot.things.get_index()
	lot.free()
	return "" if ok else "a path could cover a bench"


func test_the_view_stays_on_the_lot() -> String:
	var inside := IsoGrid.point_to_screen(Vector2(3, 8))
	if not ViewCamera.keep_on_lot(inside, LOT).is_equal_approx(inside):
		return "a view on the lot was moved"
	for far: Vector2 in [Vector2(9999, 0), Vector2(-9999, 50), Vector2(0, 9999), Vector2(300, -9999)]:
		var cell := IsoGrid.screen_to_cell(ViewCamera.keep_on_lot(far, LOT))
		if not Rect2i(Vector2i.ZERO, LOT).has_point(cell):
			return "%s ended up over cell %s" % [far, cell]
	return ""


func test_art_starts_on_whole_window_pixels() -> String:
	for window: Vector2 in [Vector2(1280, 720), Vector2(1367, 769)]:
		for scale: float in [1, 2, 3, 8]:
			var point := Vector2(12.34, 56.78)
			var snapped := ViewCamera.snap(point, window, scale)
			var corner := window / 2.0 - snapped * scale
			if not corner.is_equal_approx(corner.round()):
				return "at %s ×%s the art starts at %s" % [window, scale, corner]
			if snapped.distance_to(point) > 1.0:
				return "snapping moved the view from %s to %s" % [point, snapped]
	return ""


func test_the_window_scales_by_whole_numbers() -> String:
	var expected := {
		Vector2i(640, 360): 1, Vector2i(1279, 720): 1, Vector2i(1280, 720): 2,
		Vector2i(1366, 768): 2, Vector2i(1920, 1080): 3, Vector2i(3440, 1440): 4, Vector2i(300, 200): 1,
	}
	var main := preload("res://scripts/main.gd")
	for window: Vector2i in expected:
		if main.window_scale(window) != expected[window]:
			return "%s scales by %d" % [window, main.window_scale(window)]
	return ""


## 1 if b is in front of a, -1 if behind, 0 if they can't cover each other.
func _order(a: Array[Vector2i], b: Array[Vector2i]) -> int:
	# Things side by side on screen never overlap, so their order is free.
	if _left(b) >= _right(a) or _left(a) >= _right(b):
		return 0
	if b[0].x > a[-1].x or b[0].y > a[-1].y:
		return 1
	if a[0].x > b[-1].x or a[0].y > b[-1].y:
		return -1
	return 0  # Overlapping on the ground, which the layout rules forbid.


## Left and right end on screen, counted in half tiles.
func _left(cells: Array[Vector2i]) -> int:
	return cells[0].x - cells[-1].y - 1


func _right(cells: Array[Vector2i]) -> int:
	return cells[-1].x - cells[0].y + 1


func _shared_outline(a: SolidModel.Picture, b: SolidModel.Picture) -> float:
	var both := 0
	var either := 0
	for x in range(-50, 50):
		for y in range(-60, 40):
			var in_a := _is_solid(a, x, y)
			var in_b := _is_solid(b, x, y)
			both += int(in_a and in_b)
			either += int(in_a or in_b)
	return float(both) / either


func _is_solid(art: SolidModel.Picture, x: int, y: int) -> bool:
	var at := Vector2i(x, y) - Vector2i(art.offset)
	return Rect2i(Vector2i.ZERO, art.image.get_size()).has_point(at) and art.image.get_pixelv(at).a == 1.0
