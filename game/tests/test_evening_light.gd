extends RefCounted

const LOT := Vector2i(12, 12)


## What looks bright must be bright for visitors, and the other way round.
func test_the_light_on_screen_follows_the_rules() -> String:
	var layout := _market()
	var senses := MarketSenses.new(layout)
	var map := EveningLight.light_map(layout)
	for y in LOT.y:
		for x in LOT.x:
			var cell := Vector2i(x, y)
			var shown := pow(_shown(map, cell), 1.0 / EveningLight.POOLS)
			if absf(shown - senses.light_at(cell)) > 0.09:
				return "%s shows a light of %.2f, but visitors find %.2f" % [cell, shown, senses.light_at(cell)]
	return ""


func test_light_ends_a_little_outside_the_lot() -> String:
	var layout := MarketLayout.new(LOT)
	layout.place(&"lantern", Vector2i(0, 0))
	var map := EveningLight.light_map(layout)
	var lights: Array[float] = []
	for out in EveningLight.SPILL + 1:
		lights.append(_shown(map, Vector2i(-out, 0)))
	for i in EveningLight.SPILL:
		if lights[i + 1] >= lights[i]:
			return "going out, the light is %s" % [lights]
	# The edge of the map is repeated for everything beyond it.
	return "" if map.get_pixel(0, map.get_height() / 2).r == 0.0 else "the light never ends"


func test_the_sky_darkens_and_lamps_outshine_it() -> String:
	var before := INF
	var colors: Dictionary[GroundArt.Kind, Color] = {}
	for kind: GroundArt.Kind in GroundArt.Kind.values():
		var tile := GroundArt.sheet(true).get_region(Rect2i(GroundArt.tile(kind, Vector2i.ZERO) * GroundArt.SIZE, GroundArt.SIZE))
		tile.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		colors[kind] = tile.get_pixel(0, 0)
	for i in 21:
		var sky := EveningLight.sky_at(i / 20.0)
		if sky.get_luminance() >= before:
			return "the sky gets no darker at %d%% of the evening" % (i * 5)
		before = sky.get_luminance()
		for ground in colors:
			var color := colors[ground]
			if (color * EveningLight.LAMP).get_luminance() <= (color * sky).get_luminance():
				return "light makes ground %d darker at %d%% of the evening" % [ground, i * 5]
	return ""


func test_a_moved_lantern_takes_its_light_along_at_once() -> String:
	var layout := MarketLayout.new(LOT)
	var id := layout.place(&"lantern", Vector2i(2, 2))
	var lot := LotView.new()
	lot.show_layout(layout)
	var before := [_lit(Vector2i(2, 2)), _lit(Vector2i(9, 9))]
	layout.move(id, Vector2i(9, 9), 0)
	lot.show_layout(layout)
	var after := [_lit(Vector2i(2, 2)), _lit(Vector2i(9, 9))]
	lot.free()
	if before[0] < 0.3 or before[1] > 0.0 or after[0] > 0.0 or after[1] < 0.3:
		return "the light where it was and where it went: %s, then %s" % [before, after]
	return ""


func test_light_comes_from_the_lanterns_around() -> String:
	var layout := MarketLayout.new(LOT)
	layout.place(&"lantern", Vector2i(2, 5))
	var beside := LampWays.new(layout).at(Vector2(4, 5))
	if beside.x > -0.5 or absf(beside.y) > 0.001 or beside.z <= 0.0:
		return "two cells from a lantern, light comes along %s" % beside
	if LampWays.new(layout).at(Vector2(2, 5)).distance_to(Vector3(0, 0, 1)) > 0.001:
		return "right under a lantern, light doesn't come from above"
	layout.place(&"lantern", Vector2i(6, 5))
	var between := LampWays.new(layout).at(Vector2(4, 5))
	if Vector2(between.x, between.y).length() > 0.001 or between.length() > 0.7:
		return "halfway between two lanterns, light comes along %s" % between
	return ""


## The map is made in one go for all cells, and shows ways in the directions of the screen.
func test_the_map_shows_the_same_ways() -> String:
	var layout := _market()
	var ways := LampWays.new(layout)
	var area := Rect2i(Vector2i(-2, -1), LOT + Vector2i(4, 3))
	var all := ways.over(area)
	for i in all.size():
		var cell := area.position + Vector2i(i % area.size.x, i / area.size.x)
		if all[i].distance_to(ways.at(cell)) > 0.001:
			return "%s gets light along %s in the map, and %s by itself" % [cell, all[i], ways.at(cell)]
	# To the right on screen is along x and against y, and the viewer looks down on all three.
	var right := EveningLight.as_seen(Vector3(1, -1, 0).normalized())
	var viewer := EveningLight.as_seen(Vector3.ONE.normalized())
	var above := EveningLight.as_seen(Vector3(0, 0, 1))
	if right.distance_to(Vector3(1, 0, 0)) > 0.001 or viewer.distance_to(Vector3(0, 0, 1)) > 0.001 or above.y < 0.8 or absf(above.x) > 0.001:
		return "right, to the viewer and up are %s, %s and %s on screen" % [right, viewer, above]
	return ""


func test_everything_that_stands_has_its_sides_painted() -> String:
	for small: bool in [false, true]:
		for type in Catalogue.all():
			for facing in (4 if not type.is_ground() else 0):
				var art := ItemArt.picture(type.id, facing, small)
				var both := art.sided as CanvasTexture
				if both == null or both.normal_texture.get_size() != both.diffuse_texture.get_size():
					return "%s, facing %d, has no sides that fit" % [type.id, facing]
	# The painter and EveningLight have to mean the same by them: a lantern's round paper
	# faces left on its left and right on its right.
	var paper := PaintedArt.image("sides/lantern", false)
	var middle := Vector2i((ItemArt.LANTERN_PAPER - PaintedArt.picture("lantern", false).offset) * PaintedArt.FULL_DETAIL)
	var left := paper.get_pixelv(middle - Vector2i(14, 0)).r
	var right := paper.get_pixelv(middle + Vector2i(14, 0)).r
	return "" if left < 0.35 and right > 0.65 else "the sides of a lantern face %.2f and %.2f" % [left, right]


## The ground has no sides: lit as if it had, a selected path would be darker than the next one.
func test_what_lies_flat_gets_flat_light() -> String:
	for id: StringName in [&"path", &"bench"]:
		var view := ItemView.new()
		view.show_item(id, Vector2i(3, 3))
		for highlight: ItemView.Highlight in [ItemView.Highlight.NONE, ItemView.Highlight.SELECTED]:
			view.highlight = highlight
			var lit := view._picture.material as ShaderMaterial
			if (lit.get_shader_parameter("flat_light") == true) != view.type.is_ground():
				view.free()
				return "a %s has the wrong kind of light, highlighted as %d" % [id, highlight]
		view.free()
	return ""


func test_shadows_fall_away_from_the_light() -> String:
	var layout := MarketLayout.new(LOT)
	var shadows := ShadowView.new()
	layout.place(&"bench", Vector2i(5, 5))
	var id := layout.place(&"lantern", Vector2i(3, 5))
	shadows.show_layout(layout)
	var past := _farthest(shadows, Vector2(1, 0))
	layout.move(id, Vector2i(5, 7), 0)
	shadows.show_layout(layout)
	var past_when_moved := _farthest(shadows, Vector2(1, 0))
	var back := _farthest(shadows, Vector2(0, -1))
	shadows.free()
	if past < 5.8 or past_when_moved > 5.6 or back < -4.4:
		return "a bench's shadow reaches x %.2f, then x %.2f and y %.2f" % [past, past_when_moved, -back]
	return ""


## Otherwise a stall alone in the dark would have a long one.
func test_nothing_has_a_shadow_from_its_own_lamps() -> String:
	var layout := MarketLayout.new(LOT)
	layout.place(&"ramen", Vector2i(5, 5), Facing.DOWN_LEFT)
	var shadows := ShadowView.new()
	shadows.show_layout(layout)
	var past := maxf(_farthest(shadows, Vector2(0, 1)) - 5.0, _farthest(shadows, Vector2(0, -1)) + 5.0)
	shadows.free()
	return "" if past < 0.7 else "a lone stall's shadow reaches %.2f cells from its middle" % past


## How far along a way on the lot the shadows of things reach.
func _farthest(shadows: ShadowView, way: Vector2) -> float:
	var most := -INF
	for corner in shadows._corners:
		most = maxf(most, IsoGrid.screen_to_point(corner).dot(way))
	return most


func test_only_stalls_that_cook_smoke_and_only_while_open() -> String:
	var lot := LotView.new()
	lot.show_layout(_market())
	var problem := _watch_smoke(lot)
	var preview := lot.add_item(&"ramen", Vector2i(0, 10), 0, ItemView.Preview.FITS)
	if preview.smoke != null:
		problem = "a preview smokes"
	lot.free()
	return problem


func _watch_smoke(lot: LotView) -> String:
	_pass_time(lot, false)
	if _puffs(lot) != [0, 0]:
		return "there is smoke before opening: %s" % [_puffs(lot)]
	_pass_time(lot, true)
	if 0 in _puffs(lot):
		return "no smoke while open: %s" % [_puffs(lot)]
	var before := _puffs(lot)
	lot.show_detail(true)
	lot.show_detail(false)
	if _puffs(lot) != before:
		return "smoke vanishes when the view is zoomed"
	lot.show_evening(0.5, true, 0.0)
	if _puffs(lot) != before:
		return "smoke goes on in a pause"
	lot.show_evening(0.0, false, 0.05)
	if _puffs(lot) != [0, 0]:
		return "smoke is left over from the evening before"
	_pass_time(lot, true)
	_pass_time(lot, false)
	return "" if _puffs(lot) == [0, 0] else "there is smoke long after closing"


func _pass_time(lot: LotView, is_open: bool) -> void:
	for i in 100:
		lot.show_evening(0.5, is_open, 0.05)


## For each stall that can smoke: of the market below, those are two.
func _puffs(lot: LotView) -> Array[int]:
	var counts: Array[int] = []
	for stall in lot.stall_views():
		if stall.smoke != null:
			counts.append(stall.smoke.count())
	return counts


func _market() -> MarketLayout:
	var layout := MarketLayout.new(LOT)
	layout.place(&"yakitori", Vector2i(2, 3), Facing.DOWN_LEFT)
	layout.place(&"ramen", Vector2i(6, 3), Facing.DOWN_LEFT)
	layout.place(&"goldfish", Vector2i(6, 9), Facing.UP_RIGHT)
	layout.place(&"lantern", Vector2i(5, 4))
	layout.place(&"lantern", Vector2i(9, 9))
	return layout


func _lit(cell: Vector2i) -> float:
	return _shown(EveningLight._map.get_image(), cell)


## The light the screen shows in the middle of a cell.
func _shown(map: Image, cell: Vector2i) -> float:
	var middle := (cell + Vector2i.ONE * EveningLight.SPILL) * EveningLight.DETAIL + Vector2i.ONE * EveningLight.DETAIL / 2
	var light := 0.0
	# Four pixels meet there.
	for corner: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
		light += map.get_pixelv(middle + corner).r / 4.0
	return light
