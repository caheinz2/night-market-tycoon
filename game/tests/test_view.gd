extends RefCounted

const Main := preload("res://scripts/main.gd")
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


func test_the_lot_uses_that_order() -> String:
	var lot := LotView.new()
	var problem := "" if lot.things.y_sort_enabled else "the lot doesn't sort what stands on it"
	for facing in 4:
		var view := lot.add_item(&"ramen", Vector2i(5, 7), facing)
		if not is_equal_approx(view.position.y, ItemView.sort_y(view.type.cells(view.cell, facing))):
			problem = "a stall facing %d ignores sort_y" % facing
	lot.free()
	return problem


## On the ground and not over the picture, where it would cross what is sold.
func test_an_arrow_points_out_of_the_front() -> String:
	var view := ItemView.new()
	var problem := ""
	for id: StringName in [&"ramen", &"bench", &"lantern"]:
		for facing in 4:
			view.show_item(id, Vector2i(5, 5), facing, ItemView.Preview.FITS)
			if view.shows_front() != (id != &"lantern"):
				problem = "a %s %s its front" % [id, "shows" if view.shows_front() else "doesn't show"]
			view.show_item(id, Vector2i(5, 5), facing)
			if view.shows_front():
				problem = "a placed %s shows its front before it is selected" % id
			if id == &"lantern":
				continue
			var outline := view.front_arrow()
			var tip := IsoGrid.screen_to_cell(outline[3] + view.position)
			if not tip - Facing.ahead(facing) * (2 if id == &"ramen" else 1) in view.type.cells(view.cell, facing):
				problem = "the arrow of a %s facing %d points at %s" % [id, facing, tip]
	view.free()
	return problem


func test_a_preview_lies_over_what_is_in_the_way() -> String:
	var lot := LotView.new()
	var stall := lot.add_item(&"ramen", Vector2i(9, 1), Facing.DOWN_LEFT)
	var problem := ""
	for id: StringName in [&"bench", &"path"]:
		for preview: ItemView.Preview in [ItemView.Preview.FITS, ItemView.Preview.BLOCKED]:
			var view := lot.add_item(id, Vector2i(9, 1), 0, preview)
			if view.z_index <= stall.z_index:
				problem = "a stall hides the preview of a %s" % id
			view.show_item(id, Vector2i(9, 1))
			if view.z_index != stall.z_index:
				problem = "a %s stays on top once placed" % id
	lot.free()
	return problem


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


func test_an_item_stays_on_whole_pixels_and_where_it_is() -> String:
	var view := ItemView.new()
	var problem := ""
	for type in Catalogue.all():
		for facing in 4:
			for small: bool in [false, true]:
				view.small = small
				view.show_item(type.id, Vector2i(7, 3), facing)
				var sprite := view.get_child(0) as Sprite2D
				var corner := view.position + sprite.offset * sprite.scale
				if not corner.is_equal_approx(corner.round()):
					problem = "%s facing %d starts at %s" % [type.id, facing, corner]
				var shown := Rect2(corner, sprite.texture.get_size() * sprite.scale)
				if not shown.is_equal_approx(view.picture_rect()):
					problem = "%s is drawn at %s, but says %s" % [type.id, shown, view.picture_rect()]
	view.free()
	return problem


## A click or a cell that fits one set has to fit the other.
func test_both_sets_of_pictures_cover_the_same_spots() -> String:
	for type in Catalogue.all():
		var id := type.id
		for facing in 4:
			var full := ItemArt.picture(id, facing)
			var small := ItemArt.picture(id, facing, true)
			if full.detail != 2 or small.detail != 1:
				return "%s has %d and %d pixels to a unit" % [id, full.detail, small.detail]
			var shared := _shared_outline(full, small)
			if shared < 0.8:
				return "%s facing %d: the sets share only %d%% of their shape" % [id, facing, shared * 100]
	return ""


## Only what cooks smokes, from the same spot in both sets, and not from thin air.
func test_smoke_leaves_the_picture() -> String:
	for type in Catalogue.all().filter(func(type: ItemType) -> bool: return type.is_stall()):
		for facing in 4:
			for small: bool in [false, true]:
				var art := ItemArt.picture(type.id, facing, small)
				if not ItemView.SMOKE.has(type.id):
					if art.vent != Vector2.ZERO:
						return "%s has a place for smoke" % type.id
				elif not Rect2(art.offset, art.size()).grow(1.0).has_point(art.vent):
					return "the smoke of %s facing %d starts at %s, outside its picture" % [type.id, facing, art.vent]
	return ""


## Halves that meet, with room for people to walk in between them.
func test_the_gate_is_whole_and_can_be_walked_through() -> String:
	var gate := GateView.new()
	var problem := "" if gate.y_sort_enabled else "nobody can walk through the gate"
	var right := gate.get_child(0) as Sprite2D
	var left := gate.get_child(1) as Sprite2D
	for small: bool in [true, false]:
		gate.show_detail(small)
		var art := PaintedArt.picture("gate-0", small)
		var area := Rect2(left.position + left.offset * left.scale, left.region_rect.size * left.scale)
		var other := Rect2(right.position + right.offset * right.scale, right.region_rect.size * right.scale)
		if not is_equal_approx(area.end.x, other.position.x) or not is_equal_approx(area.position.y, other.position.y) \
				or not area.merge(other).size.is_equal_approx(art.size()):
			problem = "the halves of the gate are at %s and %s" % [area, other]
		if area.position != area.position.round() or other.position != other.position.round():
			problem = "the gate isn't on whole pixels"
	# Someone in the middle of the gate is behind the near post and in front of the far one.
	var between := IsoGrid.point_to_screen((Vector2(MarketLayout.GATE[0]) + Vector2(MarketLayout.GATE[1])) / 2.0 - Vector2(0.5, 0)).y
	if not (right.position.y < between and between < left.position.y):
		problem = "someone in the gate isn't between its posts"
	gate.free()
	return problem


func test_the_view_picks_the_set_that_fits_its_pixels() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var before := root.size
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.size = Vector2i(1280, 720)
	root.add_child(main)
	var id := main.layout.place(&"bench", Vector2i(3, 3))
	main.lot.show_layout(main.layout)
	var bench := main.lot.view_of(id).get_child(0) as Sprite2D
	var problem := ""
	for size: int in [1, 2, 4, 2, 1]:
		main.camera.zoom_by(signi(size - main.camera.pixel_size), Vector2.ZERO)
		var times := bench.scale.x * size
		if main.camera.pixel_size != size or times != floorf(times) or (size <= 2 and times != 1.0):
			problem = "at %d×, a pixel of a bench covers %s" % [main.camera.pixel_size, times]
		var preview := main.lot.add_item(&"lantern", Vector2i(5, 5), 0, ItemView.Preview.FITS)
		if (preview.get_child(0) as Sprite2D).scale != bench.scale:
			problem = "what is added at %d× comes from the other set" % size
		preview.free()
	main.free()
	root.size = before
	return problem


## Each tile of the ground is in the sheet, full, and used by one kind only.
func test_every_cell_has_ground() -> String:
	for small: bool in [false, true]:
		var sheet := GroundArt.sheet(small)
		var size := GroundArt.SIZE * PaintedArt.detail(small)
		var used: Dictionary[Vector2i, GroundArt.Kind] = {}
		for kind: GroundArt.Kind in GroundArt.Kind.values():
			for x in range(-8, 8):
				for y in range(-8, 8):
					var at := GroundArt.tile(kind, Vector2i(x, y))
					if used.get(at, kind) != kind:
						return "%s is two kinds of ground" % at
					used[at] = kind
		for at in used:
			if sheet.get_region(Rect2i(at * size, size)).detect_alpha() != Image.ALPHA_NONE:
				return "there is a hole in tile %s" % at
		for side in 4:
			var at := GroundArt.grass_edge(side, Vector2i(-3, 7))
			if used.has(at) or not Rect2i(Vector2i.ZERO, sheet.get_size()).encloses(Rect2i(at * size, size)):
				return "the grass at side %d isn't in the sheet" % side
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


func test_the_camera_obeys_input_and_its_limits() -> String:
	var camera := ViewCamera.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(camera)
	var problem := _drive(camera)
	camera.free()
	return problem


func _drive(camera: ViewCamera) -> String:
	# The headless window is 1280×720, where a unit starts as one pixel.
	for size: int in [2, 4, 4]:
		_turn_wheel(camera, MOUSE_BUTTON_WHEEL_UP)
		if camera.pixel_size != size:
			return "zooming in gave %d, not %d" % [camera.pixel_size, size]
	var before := camera.position
	_drag(camera, Vector2(40, 0))
	if not is_equal_approx(camera.position.x, before.x - 40.0 / camera.zoom.x):
		return "dragging right by 40 at zoom 4 moved the view from %s to %s" % [before, camera.position]
	for size: int in [2, 1, 1]:
		_turn_wheel(camera, MOUSE_BUTTON_WHEEL_DOWN)
		if camera.pixel_size != size:
			return "zooming out gave %d, not %d" % [camera.pixel_size, size]
	for far: Vector2 in [Vector2(9999, 0), Vector2(-9999, 0), Vector2(0, 9999), Vector2(0, -9999)]:
		_drag(camera, far)
		if not Rect2i(Vector2i.ZERO, LOT).has_point(IsoGrid.screen_to_cell(camera.position)):
			return "dragging by %s lost the lot" % far
	return ""


func _turn_wheel(camera: ViewCamera, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = camera.get_viewport_rect().size / 2.0
	camera._unhandled_input(event)


func _drag(camera: ViewCamera, by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	event.relative = by
	camera._input(event)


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


func test_the_interface_scales_by_whole_numbers() -> String:
	var expected := {
		Vector2i(640, 360): 1, Vector2i(1279, 720): 1, Vector2i(1280, 720): 2,
		Vector2i(1366, 768): 2, Vector2i(1920, 1080): 3, Vector2i(3440, 1440): 4, Vector2i(300, 200): 1,
	}
	for window: Vector2i in expected:
		if Main.interface_scale(window) != expected[window]:
			return "%s scales by %d" % [window, Main.interface_scale(window)]
	return ""


func test_the_picture_starts_at_a_size_that_suits_the_window() -> String:
	# The first, smallest and largest size of a unit.
	var expected := {
		Vector2(640, 360): [1, 1, 4], Vector2(1280, 720): [1, 1, 4], Vector2(1366, 768): [1, 1, 4],
		Vector2(1920, 970): [2, 1, 4], Vector2(1920, 1010): [2, 1, 6], Vector2(1920, 1080): [2, 1, 6],
		Vector2(2560, 1440): [2, 2, 8], Vector2(3840, 2160): [4, 2, 12],
	}
	for window: Vector2 in expected:
		var got := [ViewCamera.first_pixel_size(window), ViewCamera.smallest_pixel_size(window), ViewCamera.largest_pixel_size(window)]
		if got != expected[window]:
			return "%s gives %s, not %s" % [window, got, expected[window]]
	return ""


func test_art_pixels_stay_even_when_the_window_changes() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var before := root.size
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var problem := ""
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(1000, 600)]:
		root.size = size
		for steps: int in [0, 1, -1]:
			main.camera.zoom_by(steps, Vector2.ZERO)
			var seen := main.camera.zoom.x * root.get_final_transform().get_scale().x
			if not is_equal_approx(seen, main.camera.pixel_size):
				problem = "a unit covers %s window pixels at %s, not %d" % [seen, size, main.camera.pixel_size]
		if main.camera.pixel_size != ViewCamera.first_pixel_size(size) and problem == "":
			problem = "at %s it shows %d×" % [size, main.camera.pixel_size]
	main.free()
	root.size = before
	return problem


## A drawing reads from left to right on both sides that can be seen, and isn't
## on any other side.
func test_drawings_are_on_the_front_and_not_mirrored() -> String:
	var inks: Dictionary[String, Color] = {"r": Color.RED, "b": Color.BLUE}
	for facing in 4:
		var model := SolidModel.new(Vector2(32, 32))
		model.box(Vector3(0, 0, 0), Vector3(32, 32, 16), Color.WHITE).glow().drawn(["r" + "b".repeat(31)], inks)
		var image := model.face(facing).paint().image
		var red := _mean_x(image, func(c: Color) -> bool: return c.r > 0.5 and c.b < 0.3)
		var blue := _mean_x(image, func(c: Color) -> bool: return c.b > 0.5 and c.r < 0.3)
		var is_seen := facing == Facing.DOWN_LEFT or facing == Facing.DOWN_RIGHT
		if (red >= 0.0) != is_seen or (is_seen and red >= blue):
			return "facing %d has red at %s and blue at %s" % [facing, red, blue]
	return ""


## The middle of the pixels that fit, or -1 if there are none.
func _mean_x(image: Image, fits: Callable) -> float:
	var total := 0.0
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.5 and fits.call(color):
				total += x
				count += 1
	return total / count if count > 0 else -1.0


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
	for x in range(-100, 100, 2):
		for y in range(-120, 80, 2):
			var in_a := _is_solid(a, x, y)
			var in_b := _is_solid(b, x, y)
			both += int(in_a and in_b)
			either += int(in_a or in_b)
	return float(both) / either


func _is_solid(art: SolidModel.Picture, x: int, y: int) -> bool:
	return art.is_solid(Vector2(x, y) - art.offset)
