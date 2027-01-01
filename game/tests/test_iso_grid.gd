extends RefCounted


func test_cells_survive_a_round_trip() -> String:
	for x in range(-3, 13):
		for y in range(-3, 13):
			var cell := Vector2i(x, y)
			var back := IsoGrid.screen_to_cell(IsoGrid.cell_to_screen(cell))
			if back != cell:
				return "%s came back as %s" % [cell, back]
	return ""


func test_x_goes_right_and_down() -> String:
	var step := IsoGrid.cell_to_screen(Vector2i(1, 0))
	return "" if step == IsoGrid.TILE_SIZE / 2.0 else "got %s" % step
