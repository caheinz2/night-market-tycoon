extends RefCounted
## A sample arrangement for screenshots: every item in every facing, stalls
## packed side by side, and previews.

const PREVIEW := ItemView.Preview


static func fill(lot: LotView) -> void:
	var layout := MarketLayout.new()
	for x in 8:
		layout.place(&"path", Vector2i(x, 5))
		layout.place(&"path", Vector2i(x, 6))
	for facing in 3:
		layout.place(&"bench", Vector2i(1 + facing * 2, 6), facing)
	layout.place(&"bench", Vector2i(5, 11), Facing.UP_RIGHT)
	var stalls: Array[StringName] = [&"yakitori", &"ramen", &"goldfish"]
	for i in 3:
		layout.place(stalls[i], Vector2i(i * 2, 1), Facing.DOWN_LEFT)
		layout.place(stalls[i], Vector2i(i * 2 + 1, 3), Facing.UP_RIGHT)
		layout.place(stalls[i], Vector2i(8, i * 2), Facing.DOWN_RIGHT)
		layout.place(stalls[i], Vector2i(11, i * 2 + 1), Facing.UP_LEFT)
	# Back to back and one cell apart: the hard case for what covers what.
	layout.place(&"ramen", Vector2i(1, 8), Facing.UP_RIGHT)
	layout.place(&"goldfish", Vector2i(3, 8), Facing.UP_RIGHT)
	layout.place(&"yakitori", Vector2i(2, 9), Facing.DOWN_LEFT)
	layout.place(&"yakitori", Vector2i(8, 9), Facing.UP_LEFT)
	layout.place(&"ramen", Vector2i(9, 8), Facing.DOWN_RIGHT)
	for cell: Vector2i in [Vector2i(0, 4), Vector2i(0, 7), Vector2i(7, 4), Vector2i(5, 9)]:
		layout.place(&"lantern", cell)
	for item in layout.items():
		lot.add_item(item.type.id, item.cell, item.facing)

	lot.add_item(&"yakitori", Vector2i(0, 11), Facing.DOWN_LEFT, PREVIEW.FITS)
	lot.add_item(&"ramen", Vector2i(3, 11), Facing.DOWN_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"path", Vector2i(6, 11), 0, PREVIEW.FITS)
	lot.add_item(&"lantern", Vector2i(7, 10), 0, PREVIEW.FITS)
	lot.add_item(&"bench", Vector2i(10, 11), Facing.UP_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"goldfish", Vector2i(11, 8), Facing.UP_LEFT, PREVIEW.FITS)
	# On top of something: a farther cell, which sorts behind what's there.
	lot.add_item(&"bench", Vector2i(11, 3), Facing.UP_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"path", Vector2i(8, 2), 0, PREVIEW.FITS)
