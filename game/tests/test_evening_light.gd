extends RefCounted

const LOT := Vector2i(12, 12)


## What looks bright must be bright for visitors, and the other way round.
func test_the_light_on_screen_follows_the_rules() -> String:
	var layout := _market()
	var senses := MarketSenses.new(layout)
	var map := EveningLight.light_map(LOT, senses)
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
	var map := EveningLight.light_map(LOT, MarketSenses.new(layout))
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
