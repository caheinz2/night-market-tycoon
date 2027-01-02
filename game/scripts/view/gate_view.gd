class_name GateView
extends Node2D
## The gate, for LotView.things. It is cut in two halves, each sorted by itself,
## so that people can walk through between the posts.

## Where the picture's own first cell is: the gate stands across the edge of the lot.
const CORNER := Vector2(MarketLayout.GATE[0]) - Vector2(0.5, 0)

var _halves: Array[Sprite2D] = []


func _init() -> void:
	# Their places count among the things around them.
	y_sort_enabled = true
	for cell in MarketLayout.GATE:
		var half := Sprite2D.new()
		half.centered = false
		half.region_enabled = true
		half.material = EveningLight.standing_along_y()
		half.position = IsoGrid.point_to_screen(Vector2(cell) - Vector2(0.5, 0))
		_halves.append(half)
		add_child(half)
	show_detail(false)


## Uses the picture for small windows, or the full one.
func show_detail(small: bool) -> void:
	var art := PaintedArt.picture("gate-0", small)
	var size := Vector2(art.image.get_size())
	# Where the two cells meet, which is the same column all the way up.
	var seam := (-IsoGrid.TILE_SIZE.x / 4.0 - art.offset.x) * art.detail
	var areas: Array[Rect2] = [Rect2(seam, 0, size.x - seam, size.y), Rect2(0, 0, seam, size.y)]
	for i in _halves.size():
		var half := _halves[i]
		half.texture = art.texture
		half.region_rect = areas[i]
		half.scale = Vector2.ONE / art.detail
		# In the picture's own pixels, as the scale applies to it too.
		half.offset = areas[i].position + (art.offset + IsoGrid.point_to_screen(CORNER) - half.position) * art.detail
