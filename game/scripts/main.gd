extends Node2D
## An empty lot at dusk: only enough to prove that the project runs and builds.

const LOT_SIZE := Vector2i(12, 12)
const DUSK := Color("1f1b3a")
const DIRT := [Color("6b5344"), Color("745b4a")]


func _ready() -> void:
	RenderingServer.set_default_clear_color(DUSK)
	position = Vector2(320, 92)


func _draw() -> void:
	var half := IsoGrid.TILE_SIZE / 2.0
	for x in LOT_SIZE.x:
		for y in LOT_SIZE.y:
			var center := IsoGrid.cell_to_screen(Vector2i(x, y))
			var corners := PackedVector2Array([
				center + Vector2(0, -half.y),
				center + Vector2(half.x, 0),
				center + Vector2(0, half.y),
				center + Vector2(-half.x, 0),
			])
			draw_colored_polygon(corners, DIRT[(x + y) % 2])
