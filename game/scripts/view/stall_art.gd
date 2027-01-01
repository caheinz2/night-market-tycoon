class_name StallArt
extends RefCounted
## The stalls. Each is 64 wide and 32 deep, with its front at the largest y.
##
## The roofs end well before the counters do. Seen from above, a cloth at the
## very front would hide whoever stands behind the counter.

const WOOD := ItemArt.WOOD
const DARK_WOOD := ItemArt.DARK_WOOD
const CREAM := ItemArt.CREAM
const RED := ItemArt.RED
const NAVY := ItemArt.NAVY
const IRON := ItemArt.IRON
const LANTERN_RED := Color("ff5a3a")
## What the price boards say, which has to be what the Catalogue asks.
const PRICES: Dictionary[StringName, String] = {&"yakitori": "三十円", &"ramen": "五十円"}
const PRICE_INKS: Dictionary[String, Color] = {SignArt.INK: Color("2b2130")}
## Brighter than white, as the dusk in every picture takes some away.
const ON_DARK: Dictionary[String, Color] = {SignArt.INK: Color(1.4, 1.35, 1.1)}

## A grilled skewer, for the sign that whoever walks behind can read.
const SKEWER_POSTER: Array[String] = [
	"rrrrrrrrrrrrr", "r...........r", "r...bb..bb..r", "r..bbb.bbb..r", "r...gg..gg..r", "r...gg..gg..r",
	"r..bbb.bbb..r", "r...bb..bb..r", "r...gg..gg..r", "r..bbb.bbb..r", "r...bb..bb..r", "r....k...k..r",
	"r....k...k..r", "r...........r", "rrrrrrrrrrrrr",
]
const POSTER_INKS: Dictionary[String, Color] = {
	"r": RED, "b": Color("8a4a22"), "g": Color("7d9a4e"), "k": Color("2b2130"),
}
const RAMUNE: Array[String] = [".w.", ".b.", "bbb", "bwb", "bbb", "bbb"]
const RAMUNE_INKS: Dictionary[String, Color] = {"b": Color("7fd0c8"), "w": Color("d8f5ee")}
const BOWL: Array[String] = ["ynynyny", "rrrrrrr", "wwwwwww", ".wwwww.", "..www.."]
const BOWL_INKS: Dictionary[String, Color] = {
	"y": Color("f0cf6a"), "n": Color("7d9a4e"), "r": RED, "w": Color("f4efe6"),
}
const FISH_BAG: Array[String] = [
	"...r...", "...r...", "..www..", "..wgw..", ".wgggw.", "wgggggw", "wgoogow", "wgooogw", "wggogow", ".wgggw.", "..www..",
]
const FISH_BAG_INKS: Dictionary[String, Color] = {
	"r": RED, "w": Color("eafaff"), "g": Color("a5dcf0"), "o": Color("ff6a2a"),
}
## A hoop with thin paper in it, to scoop fish with until it tears.
const NET: Array[String] = ["..pppp......", "ppwwwwpp....", "pwwwwwwp....", "ppwwwwpphh..", "..pppp..hhhh"]
const NET_INKS: Dictionary[String, Color] = {"p": Color("8a5a3a"), "w": Color("fffaf0"), "h": Color("8a5a3a")}


## A charcoal grill under a striped awning, with やきとり on the cloth.
static func yakitori() -> SolidModel:
	var m := SolidModel.new(Vector2(64, 32))
	# A low wall at the back, for whoever walks behind: a poster, and a crate of ramune.
	m.box(Vector3(4, 3, 0), Vector3(56, 2, 20), DARK_WOOD.lightened(0.06)).lined(DARK_WOOD.darkened(0.25), 0, 7)
	m.box(Vector3(3, 2, 20), Vector3(58, 3, 2), DARK_WOOD.darkened(0.15))
	m.box(Vector3(36, 2, 3), Vector3(13, 1, 15), CREAM).drawn(SKEWER_POSTER, POSTER_INKS, SolidModel.BACK)
	_crate(m, Vector3(8, 0, 0))
	for x: float in [2, 60]:
		m.box(Vector3(x, 1, 0), Vector3(2, 2, 62), DARK_WOOD)
		m.box(Vector3(x, 20, 0), Vector3(2, 2, 57), DARK_WOOD)
	# The counter, with what a skewer costs.
	m.box(Vector3(4, 17, 0), Vector3(56, 12, 16), WOOD).lined(WOOD.darkened(0.25), 0, 7)
	m.box(Vector3(4, 29, 0), Vector3(56, 0.5, 3), DARK_WOOD)
	_price(m, PRICES[&"yakitori"], Vector3(8, 29, 2))
	m.box(Vector3(3, 16, 16), Vector3(58, 15, 2), WOOD.lightened(0.22)).lined(WOOD, 1, 5)
	# The grill, its coals, and skewers of meat with spring onion between.
	m.box(Vector3(5, 19, 18), Vector3(33, 10, 3), IRON).lined(IRON.darkened(0.3), 0, 6)
	m.box(Vector3(6, 20, 21), Vector3(31, 8, 0.5), Color("ff8a30")).glow().lined(Color("c8391a"), 0, 4, 2)
	for x in range(7, 36, 5):
		m.box(Vector3(x, 19, 22), Vector3(3, 9, 2), Color("b8662e")).lined(Color("b9c86a"), 1, 3)
		m.box(Vector3(x + 1, 28, 22), Vector3(1, 3, 1), Color("f0d9a0"))
	# A pot of sauce with its brush, and a stack of plates.
	_round(m, Vector3(45, 23, 18), 3.5, 6, Color("6b3a2a")).lined(Color("8f5238"), 2, 6, 2)
	_round(m, Vector3(45, 23, 24), 2.5, 0.5, Color("33190f"))
	m.box(Vector3(45, 22, 24), Vector3(1, 1, 5), CREAM)
	_round(m, Vector3(54, 23, 18), 3.5, 4, Color("e9ecf2")).lined(Color("8fa0bd"), 2, 2)
	m.box(Vector3(22, 7, 0), Vector3(18, 9, 3), DARK_WOOD)
	VendorArt.add(m, Vector3(31, 12, 3), [VendorArt.BAND, VendorArt.BAND_BACK], Color("2b2530"), Color("3f5fa8"), CREAM, Color("fff6e8"))
	m.awning(Vector2(0, 0), Vector2(64, 23), 67, 58, RED).lined(RED.darkened(0.2), 0, 8) \
			.striped(CREAM, 0, 8).lined(CREAM.darkened(0.14), 0, 16)
	var cloth := SignArt.scalloped(SignArt.board("やきとり", Vector2i(64, 14)), 8)
	m.box(Vector3(0, 22, 42), Vector3(64, 1, 16), Color("b8301f")).drawn(cloth, ON_DARK)
	for x: float in [3, 61]:
		_paper_lantern(m, Vector3(x, 25, 36))
	# Out from under the front of the awning, above the grill.
	m.vent = Vector3(20, 25, 54)
	return m


## A cart on two wheels with a tiled roof, ラーメン on its curtain, and stools.
static func ramen() -> SolidModel:
	var m := SolidModel.new(Vector2(64, 32))
	var tiles := Color("4f6f6a")
	for right: bool in [false, true]:
		_wheel(m, right)
	# The cart: drawers below, a counter on top, and a shaft to pull it by.
	m.box(Vector3(6, 12, 7), Vector3(52, 14, 13), WOOD.lightened(0.05)).lined(WOOD.darkened(0.3), 0, 13) \
			.lined(WOOD.darkened(0.2), 2, 7)
	for x: float in [11, 24, 37, 50]:
		m.box(Vector3(x, 11.5, 10), Vector3(3, 0.5, 1), IRON)
		m.box(Vector3(x, 11.5, 16), Vector3(3, 0.5, 1), IRON)
	_price(m, PRICES[&"ramen"], Vector3(30, 28, 8))
	m.box(Vector3(4, 11, 20), Vector3(56, 17, 2), WOOD.lightened(0.25)).lined(WOOD, 1, 6)
	for x: float in [4, 58]:
		m.box(Vector3(x, 11, 22), Vector3(2, 2, 36), DARK_WOOD)
		m.box(Vector3(x, 19, 22), Vector3(2, 2, 36), DARK_WOOD)
	# Noodles to eat, bowls to fill, chopsticks, and the pot they come from.
	for x: float in [14, 25]:
		m.figure(Vector3(x, 25, 22), BOWL, BOWL_INKS)
	_round(m, Vector3(10, 16, 22), 3.5, 7, Color("f4efe6")).lined(RED, 2, 3)
	m.box(Vector3(34, 23, 22), Vector3(3, 3, 4), Color("7a3a2a"))
	m.box(Vector3(34, 24, 26), Vector3(3, 1, 3), Color("e0b878")).striped(Color("a8764a"), 0, 1)
	_round(m, Vector3(47, 18, 22), 6.5, 9, Color("a9b0bd")).lined(Color("80889a"), 2, 8, 2)
	_round(m, Vector3(47, 18, 31), 5, 0.5, Color("8a5a30"))
	m.box(Vector3(49, 18, 31), Vector3(1, 1, 7), Color("d9dde6"))
	m.box(Vector3(19, 3, 0), Vector3(16, 8, 2), DARK_WOOD.lightened(0.1))
	VendorArt.add(m, Vector3(27, 8, 2), [VendorArt.CAP, VendorArt.CAP_BACK], Color("77727c"), Color("e8e4dc"), Color("8fa6c8"), Color("fffaf0"))
	m.gable(Vector3(0, 0, 57), Vector3(64, 22, 13), tiles).lined(tiles.darkened(0.25), 0, 4) \
			.lined(tiles.lightened(0.15), 0, 8)
	m.box(Vector3(0, 9.5, 68), Vector3(64, 3, 3), tiles.darkened(0.2)).lined(tiles.darkened(0.4), 0, 8)
	m.box(Vector3(49, 4, 58), Vector3(4, 4, 22), IRON)
	m.box(Vector3(48, 3, 80), Vector3(6, 6, 2), IRON.lightened(0.15))
	var cloth := SignArt.slit(SignArt.board("ラーメン", Vector2i(56, 15)), 4, 13)
	m.box(Vector3(4, 21, 43), Vector3(56, 1, 15), NAVY).drawn(cloth, ON_DARK)
	# A plain board for whoever comes from behind, where the curtain can't be read.
	m.box(Vector3(6, 0, 40), Vector3(52, 1, 17), CREAM.lightened(0.3)) \
			.drawn(SignArt.board("ラーメン", Vector2i(52, 17)), PRICE_INKS, SolidModel.BACK)
	_paper_lantern(m, Vector3(61, 24, 37))
	for x: float in [8, 20]:  # Clear of the price.
		m.box(Vector3(x + 1, 28, 0), Vector3(1, 1, 7), DARK_WOOD)
		m.box(Vector3(x + 5, 28, 0), Vector3(1, 1, 7), DARK_WOOD)
		m.box(Vector3(x + 1, 31, 0), Vector3(1, 1, 7), DARK_WOOD)
		m.box(Vector3(x + 5, 31, 0), Vector3(1, 1, 7), DARK_WOOD)
		m.box(Vector3(x, 27, 7), Vector3(7, 5, 2), RED.lightened(0.1))
	m.vent = Vector3(51, 6, 82)
	return m


## A low tub of goldfish to scoop from, with 金魚すくい over it and the catch
## hanging in bags.
static func goldfish() -> SolidModel:
	var m := SolidModel.new(Vector2(64, 32))
	# The tub: planks with a broad rim, as they were before plastic.
	m.box(Vector3(1, 12, 0), Vector3(62, 19, 9), WOOD).lined(WOOD.darkened(0.3), 2, 5) \
			.lined(DARK_WOOD, 0, 20, 2)
	m.box(Vector3(0, 11, 9), Vector3(64, 21, 2), WOOD.lightened(0.3)).lined(WOOD, 0, 32)
	m.box(Vector3(3, 14, 11), Vector3(58, 15, 0.5), Color("3f9fdc")).glow().lined(Color("62b8ea"), 1, 5)
	var orange := Color("ff6a26")
	var fish: Array[Vector2] = [Vector2(8, 17), Vector2(17, 24), Vector2(25, 17), Vector2(32, 23), Vector2(40, 18),
			Vector2(47, 25), Vector2(53, 17), Vector2(7, 25), Vector2(23, 21)]
	for i in fish.size():
		var color := orange if i % 4 != 2 else Color("fff0e0")
		m.box(Vector3(fish[i].x, fish[i].y, 11.5), Vector3(4, 2, 0.5), color).glow()
		m.box(Vector3(fish[i].x - 2, fish[i].y - 0.5, 11.5), Vector3(1.5, 3, 0.5), color.darkened(0.1)).glow()
	# Nets to scoop with, and a bowl of water for the catch.
	for x: float in [23, 38, 53]:
		m.figure(Vector3(x, 31, 11), NET, NET_INKS)
	_round(m, Vector3(8, 28, 11), 4, 3, Color("f4efe6")).lined(RED, 2, 3)
	_round(m, Vector3(8, 28, 14), 3, 0.5, Color("8fd0ea"))
	# Behind it: a low bench for the boxes, and a crate of ramune.
	m.box(Vector3(3, 1, 0), Vector3(58, 2, 11), Color("5f86a8")).lined(Color("4a6c8c"), 0, 8)
	_crate(m, Vector3(41, 3, 0))
	for x: float in [1, 61]:
		m.box(Vector3(x, 1, 0), Vector3(2, 2, 55), CREAM.darkened(0.1))
		m.box(Vector3(x, 9, 0), Vector3(2, 2, 51), CREAM.darkened(0.1))
	VendorArt.add(m, Vector3(26, 7, 0), [VendorArt.SCARF, VendorArt.SCARF_BACK], Color("3a2c2c"), Color("c8607a"), Color("fffaf0"), Color("fffaf0"))
	m.awning(Vector2(0, 0), Vector2(64, 13), 58, 53, Color("58a6c8")).striped(CREAM, 0, 8)
	m.box(Vector3(0, 12, 36), Vector3(64, 1, 17), CREAM.lightened(0.3)) \
			.drawn(SignArt.board("金魚すくい", Vector2i(64, 17)), {SignArt.INK: Color("1c1f52")})
	for x: float in [6, 15, 46, 55]:
		m.figure(Vector3(x, 14, 25), FISH_BAG, FISH_BAG_INKS).glow()
	return m


## Something round that stands on `foot`, as eight sides.
static func _round(m: SolidModel, foot: Vector3, radius: float, height: float, color: Color) -> SolidModel.Solid:
	var solid := m.box(foot - Vector3(radius, radius, 0), Vector3(radius * 2.0, radius * 2.0, height), color)
	for x: float in [-1, 1]:
		for y: float in [-1, 1]:
			solid.cut(Vector3(x, y, 0), x * foot.x + y * foot.y + radius * 1.4)
	return solid


## A wheel with spokes, at one end of the cart.
static func _wheel(m: SolidModel, right: bool) -> void:
	const RADIUS := 11.0
	var x := 60.0 if right else 1.0
	var rows := PackedStringArray()
	for row in int(RADIUS * 2.0):
		var line := ""
		for column in int(RADIUS * 2.0):
			var at := Vector2(column + 0.5 - RADIUS, row + 0.5 - RADIUS)
			var away := at.length()
			var spoke := minf(minf(absf(at.x), absf(at.y)), minf(absf(at.x - at.y), absf(at.x + at.y)) * 0.7)
			if away > RADIUS:
				line += SolidModel.HOLE
			elif away > RADIUS - 2.5 or away < 2.5 or spoke < 1.0:
				line += "w"
			else:
				line += "d"
		rows.append(line)
	var wood: Dictionary[String, Color] = {"w": WOOD.lightened(0.1), "d": Color("2e2026")}
	m.box(Vector3(x, 8, 0), Vector3(3, RADIUS * 2.0, RADIUS * 2.0), DARK_WOOD) \
			.cut(Vector3(0, 1, 1), 19 + 11 + 15.5).cut(Vector3(0, -1, -1), -(19 + 11) + 15.5) \
			.cut(Vector3(0, 1, -1), 19 - 11 + 15.5).cut(Vector3(0, -1, 1), -19 + 11 + 15.5) \
			.drawn(rows, wood, SolidModel.RIGHT if right else SolidModel.LEFT)


static func _price(m: SolidModel, text: String, at: Vector3) -> void:
	m.box(at, Vector3(29, 0.5, 13), CREAM.lightened(0.3)).drawn(SignArt.board(text, Vector2i(29, 13), SignArt.SMALL), PRICE_INKS)


## Ramune, with a marble in the neck of every bottle.
static func _crate(m: SolidModel, at: Vector3) -> void:
	for x: float in [3, 7, 11, 15]:
		m.figure(at + Vector3(x, 1.5, 7), RAMUNE, RAMUNE_INKS).bare()
	m.box(at, Vector3(18, 3, 9), Color("c9a13c")).lined(Color("8a6a24"), 2, 4).lined(Color("8a6a24"), 0, 6)


## A small red one, hanging by its top.
static func _paper_lantern(m: SolidModel, middle: Vector3) -> void:
	m.box(middle + Vector3(-1.5, -1.5, 6), Vector3(3, 3, 2), SolidModel.OUTLINE)
	m.ball(middle, Vector3(4.5, 4.5, 6.5), LANTERN_RED).glow().lined(Color("d23a26"), 2, 3)
	m.box(middle + Vector3(-1.5, -1.5, -8), Vector3(3, 3, 2), SolidModel.OUTLINE)
