extends RefCounted
## A sample arrangement for screenshots: every item in every facing, stalls
## packed side by side, and previews.

const PREVIEW := ItemView.Preview


static func fill(layout: MarketLayout, lot: LotView, stalls: Array[StringName] = [&"yakitori", &"ramen", &"goldfish"]) -> void:
	for x in 8:
		layout.place(&"path", Vector2i(x, 5))
		layout.place(&"path", Vector2i(x, 6))
	for facing in 3:
		layout.place(&"bench", Vector2i(1 + facing * 2, 6), facing)
	layout.place(&"bench", Vector2i(5, 11), Facing.UP_RIGHT)
	for i in 3:
		layout.place(stalls[i], Vector2i(i * 2, 1), Facing.DOWN_LEFT)
		layout.place(stalls[i], Vector2i(i * 2 + 1, 3), Facing.UP_RIGHT)
		layout.place(stalls[i], Vector2i(8, i * 2), Facing.DOWN_RIGHT)
		layout.place(stalls[i], Vector2i(11, i * 2 + 1), Facing.UP_LEFT)
	# Back to back and one cell apart: the hard case for what covers what.
	layout.place(stalls[1], Vector2i(1, 8), Facing.UP_RIGHT)
	layout.place(stalls[2], Vector2i(3, 8), Facing.UP_RIGHT)
	layout.place(stalls[0], Vector2i(2, 9), Facing.DOWN_LEFT)
	layout.place(stalls[0], Vector2i(8, 9), Facing.UP_LEFT)
	layout.place(stalls[1], Vector2i(9, 8), Facing.DOWN_RIGHT)
	for cell: Vector2i in [Vector2i(0, 4), Vector2i(0, 7), Vector2i(7, 4), Vector2i(5, 9)]:
		layout.place(&"lantern", cell)
	lot.show_layout(layout)


## A market someone might really build, for looking at a night. The stalls on
## the near side of the path face away, so that their queues are behind them.
static func fill_market(layout: MarketLayout, lot: LotView) -> void:
	for x in 10:
		layout.place(&"path", Vector2i(x, 5))
		layout.place(&"path", Vector2i(x, 6))
	layout.place(&"yakitori", Vector2i(2, 3), Facing.DOWN_LEFT)
	layout.place(&"goldfish", Vector2i(6, 3), Facing.DOWN_LEFT)
	layout.place(&"ramen", Vector2i(3, 9), Facing.UP_RIGHT)
	layout.place(&"taiyaki", Vector2i(7, 9), Facing.UP_RIGHT)
	layout.place(&"toys", Vector2i(8, 3), Facing.DOWN_LEFT)
	layout.place(&"shooting", Vector2i(10, 5), Facing.UP_LEFT)
	for cell: Vector2i in [Vector2i(1, 4), Vector2i(5, 4), Vector2i(2, 7), Vector2i(6, 8), Vector2i(9, 4), Vector2i(9, 9)]:
		layout.place(&"lantern", cell)
	layout.place(&"bench", Vector2i(4, 2), Facing.DOWN_LEFT)
	layout.place(&"bench", Vector2i(9, 2), Facing.DOWN_LEFT)
	layout.place(&"bench", Vector2i(1, 9), Facing.UP_RIGHT)
	layout.place(&"bench", Vector2i(5, 9), Facing.DOWN_RIGHT)
	lot.show_layout(layout)


## All eight stalls on the largest lot: three busy lanes, with ice at the far end of one
## and plants on a quiet one.
static func fill_eight(layout: MarketLayout, lot: LotView) -> void:
	for x in 19:
		layout.place(&"path", Vector2i(x, 5))
		layout.place(&"path", Vector2i(x, 6))
	for y in range(7, 19):
		layout.place(&"path", Vector2i(10, y))
	for x in range(3, 18):
		layout.place(&"path", Vector2i(x, 15))
	for stall: Array in [[&"yakitori", 2, 3, 1], [&"ramen", 6, 3, 1], [&"toys", 9, 3, 1], [&"shooting", 13, 2, 1], [&"ice", 17, 3, 1],
			[&"goldfish", 3, 8, 3], [&"taiyaki", 7, 8, 3], [&"ramen", 13, 8, 3], [&"ice", 16, 17, 3], [&"plants", 13, 13, 1], [&"plants", 5, 13, 1], [&"goldfish", 6, 17, 3]]:
		layout.place(stall[0], Vector2i(stall[1], stall[2]), stall[3])
	for cell: Vector2i in [Vector2i(1, 4), Vector2i(5, 4), Vector2i(8, 4), Vector2i(12, 4), Vector2i(16, 4), Vector2i(19, 4), Vector2i(5, 8), Vector2i(9, 9),
			Vector2i(15, 8), Vector2i(11, 12), Vector2i(12, 14), Vector2i(7, 14), Vector2i(8, 17), Vector2i(15, 17)]:
		layout.place(&"lantern", cell)
	for cell: Vector2i in [Vector2i(1, 8), Vector2i(2, 8), Vector2i(12, 8), Vector2i(17, 8), Vector2i(18, 8), Vector2i(13, 17)]:
		layout.place(&"bench", cell, Facing.UP_RIGHT)
	for thing: Array in [[&"banner", 15, 13], [&"chimes", 18, 14], [&"glories", 4, 13], [&"glories", 11, 7], [&"tub", 15, 7]]:
		layout.place(thing[0], Vector2i(thing[1], thing[2]))
	lot.show_layout(layout)


## What fill_market() builds, with every decoration about where it is meant to be.
static func decorate(layout: MarketLayout, lot: LotView) -> void:
	for thing: Array in [[&"banner", 8, 2], [&"banner", 11, 4], [&"chimes", 5, 11], [&"chimes", 10, 1],
			[&"glories", 3, 7], [&"glories", 7, 7], [&"glories", 0, 4], [&"tub", 5, 7], [&"tub", 4, 4]]:
		layout.place(thing[0], Vector2i(thing[1], thing[2]))
	lot.show_layout(layout)


static func add_previews(lot: LotView) -> void:
	lot.add_item(&"yakitori", Vector2i(0, 11), Facing.DOWN_LEFT, PREVIEW.FITS)
	lot.add_item(&"ramen", Vector2i(3, 11), Facing.DOWN_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"path", Vector2i(6, 11), 0, PREVIEW.FITS)
	lot.add_item(&"lantern", Vector2i(7, 10), 0, PREVIEW.FITS)
	lot.add_item(&"bench", Vector2i(10, 11), Facing.UP_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"goldfish", Vector2i(11, 8), Facing.UP_LEFT, PREVIEW.FITS)
	# On top of something: a farther cell, which sorts behind what's there.
	lot.add_item(&"bench", Vector2i(11, 3), Facing.UP_LEFT, PREVIEW.BLOCKED)
	lot.add_item(&"path", Vector2i(8, 2), 0, PREVIEW.FITS)
