extends RefCounted
## Layouts for replayed nights. Each group starts with the one that the others
## are compared with, unless they say otherwise.


class Sample:
	var name: String
	## What to compare: a stall's customers by type id, or &"takings", &"mood" or &"seats".
	var watch: StringName
	## Which sample of its group to compare it with.
	var against := 0
	var layout := MarketLayout.new()


	func _init(p_name: String, p_watch: StringName, items: Array) -> void:
		name = p_name
		watch = p_watch
		for item: Array in items:
			var facing: int = item[3] if item.size() > 3 else 0
			var id := layout.place(item[0], Vector2i(item[1], item[2]), facing)
			assert(id != 0, "%s: %s doesn't fit" % [name, item])


	func cost() -> int:
		var total := 0
		for item in layout.items():
			total += item.type.cost
		return total


const UP := Facing.UP_RIGHT # towards smaller y
const DOWN := Facing.DOWN_LEFT # towards larger y


## Two food stalls on a lit street, which most groups add to.
static func _street() -> Array:
	return _paths(0, 8, 5) + [
		[&"yakitori", 3, 3, DOWN], [&"ramen", 6, 3, DOWN], [&"lantern", 5, 3],
	]


static func lantern() -> Array[Sample]:
	var market := _street() + [[&"goldfish", 7, 9, UP], [&"bench", 4, 8, UP]]
	return [
		Sample.new("lantern in an empty corner", &"goldfish", market + [[&"lantern", 11, 0]]),
		Sample.new("lantern beside the goldfish", &"goldfish", market + [[&"lantern", 6, 9]]),
	]


static func far_corner() -> Array[Sample]:
	var market := _street() + [[&"bench", 4, 8, UP]]
	var far := market + [[&"goldfish", 9, 10, UP]]
	var lit := Sample.new("the same, with the way lit", &"goldfish", far + [[&"lantern", 7, 7], [&"lantern", 8, 10]])
	lit.against = 1
	return [
		Sample.new("goldfish near the gate", &"goldfish", market + [[&"goldfish", 2, 8, UP]]),
		Sample.new("goldfish in a far dark corner", &"goldfish", far),
		lit,
	]


static func facing() -> Array[Sample]:
	var market := _paths(0, 8, 5) + [
		[&"yakitori", 3, 3, DOWN], [&"goldfish", 3, 8, UP],
		[&"lantern", 5, 3], [&"lantern", 5, 8], [&"bench", 2, 8, UP],
	]
	return [
		Sample.new("ramen faces the street", &"ramen", market + [[&"ramen", 6, 3, DOWN]]),
		Sample.new("ramen faces away", &"ramen", market + [[&"ramen", 6, 3, UP]]),
	]


static func benches() -> Array[Sample]:
	var market := _street() + [[&"goldfish", 6, 8, UP], [&"lantern", 5, 8]]
	return [
		Sample.new("benches in a far corner", &"seats", market + [
			[&"bench", 11, 9, Facing.UP_LEFT], [&"bench", 11, 10, Facing.UP_LEFT], [&"bench", 11, 11, Facing.UP_LEFT]]),
		Sample.new("benches near the food", &"seats", market + [
			[&"bench", 3, 7, UP], [&"bench", 4, 7, UP], [&"bench", 5, 7, UP]]),
	]


static func piled_lanterns() -> Array[Sample]:
	var market := _paths(0, 8, 5) + [
		[&"yakitori", 3, 3, DOWN], [&"ramen", 7, 3, DOWN], [&"goldfish", 6, 8, UP], [&"bench", 4, 8, UP],
	]
	return [
		Sample.new("five lanterns on one spot", &"takings", market + [
			[&"lantern", 2, 9], [&"lantern", 1, 9], [&"lantern", 2, 10], [&"lantern", 1, 10], [&"lantern", 3, 9]]),
		Sample.new("five lanterns spread out", &"takings", market + [
			[&"lantern", 2, 3], [&"lantern", 5, 3], [&"lantern", 9, 3], [&"lantern", 5, 8], [&"lantern", 8, 8]]),
	]


## Three sensible ideas of a market, each for 3000.
static func whole_markets() -> Array[Sample]:
	return [
		# Everything along one paved street from the gate.
		Sample.new("street", &"takings", _paths(0, 12, 5) + _paths(0, 12, 6) + _paths(3, 4, 7) + _paths(8, 9, 7) + [
			[&"yakitori", 2, 4, DOWN], [&"ramen", 5, 4, DOWN], [&"goldfish", 5, 8, UP],
			[&"lantern", 4, 4], [&"lantern", 7, 4], [&"lantern", 4, 8], [&"lantern", 7, 8],
			[&"bench", 2, 8, UP], [&"bench", 3, 8, UP], [&"bench", 8, 8, UP],
		]),
		# Bright, hardly paved: stalls around an open square with benches in it.
		Sample.new("square", &"takings", _paths(0, 6, 5) + [
			[&"yakitori", 5, 2, DOWN], [&"ramen", 9, 5, Facing.UP_LEFT], [&"goldfish", 5, 9, UP],
			[&"lantern", 4, 2], [&"lantern", 7, 2], [&"lantern", 9, 4],
			[&"lantern", 9, 7], [&"lantern", 4, 9], [&"lantern", 7, 9],
			[&"bench", 6, 5, UP], [&"bench", 5, 6, DOWN], [&"bench", 6, 6, DOWN],
		]),
		# Two dim corners joined by paths, with plenty of seats.
		Sample.new("two corners", &"takings", _paths(0, 11, 5) + _paths(0, 11, 6) + _paths(4, 8, 7) + _paths(4, 8, 4) + [
			[&"yakitori", 2, 2, DOWN], [&"ramen", 8, 2, DOWN], [&"goldfish", 8, 9, UP],
			[&"lantern", 4, 2], [&"lantern", 7, 9],
			[&"bench", 5, 2, DOWN], [&"bench", 6, 2, DOWN], [&"bench", 7, 2, DOWN],
			[&"bench", 2, 8, UP], [&"bench", 3, 8, UP],
		]),
	]


const EMPTY_CORNER := Rect2i(9, 8, 3, 4)


## The street above, and something added to the corner it leaves empty.
static func corner() -> Array[Sample]:
	var street := []
	for item in whole_markets()[0].layout.items():
		street.append([item.type.id, item.cell.x, item.cell.y, item.facing])
	var lane := []
	for y in range(7, 12):
		lane.append([&"path", 10, y])
	var lantern := [[&"lantern", 11, 9]]
	var bench := [[&"bench", 11, 10, Facing.UP_LEFT]]
	return [
		Sample.new("nothing", &"time there", street),
		Sample.new("a path into it", &"time there", street + lane),
		Sample.new("a lantern", &"time there", street + lantern),
		Sample.new("a path and a lantern", &"time there", street + lane + lantern),
		Sample.new("a path and three lanterns", &"time there", street + lane + lantern + [[&"lantern", 9, 8], [&"lantern", 9, 11]]),
		Sample.new("a bench", &"time there", street + bench),
		Sample.new("a path and a bench", &"time there", street + lane + bench),
	]


## What someone might build first with 3000, and a poor first try.
static func first_market() -> Sample:
	return whole_markets()[0]


static func dark_corner() -> Sample:
	return Sample.new("one dark corner", &"takings", [
		[&"goldfish", 9, 10, UP], [&"yakitori", 9, 1, UP],
	])


## The street above, then the same stalls with all the other money on one idea.
static func single_tricks() -> Array[Sample]:
	var stalls := [[&"yakitori", 2, 4, DOWN], [&"ramen", 5, 4, DOWN], [&"goldfish", 5, 8, UP]]
	var lanterns := []
	for cell: Vector2i in [Vector2i(1, 4), Vector2i(4, 4), Vector2i(7, 4), Vector2i(2, 8), Vector2i(4, 8), Vector2i(7, 8), Vector2i(9, 4), Vector2i(9, 8), Vector2i(10, 6)]:
		lanterns.append([&"lantern", cell.x, cell.y])
	var benches := []
	for x in [0, 1, 2, 3, 4, 7, 8]:
		benches.append([&"bench", x, 8, UP])
	for x in [4, 7, 8, 9]:
		benches.append([&"bench", x, 4, DOWN])
	return [
		whole_markets()[0],
		Sample.new("only lanterns", &"takings", stalls + lanterns),
		Sample.new("only benches", &"takings", stalls + benches + _paths(0, 2, 5)),
		Sample.new("only paths", &"takings", stalls + _paths(0, 12, 5) + _paths(0, 12, 6) + _paths(0, 12, 7)
				+ _paths(0, 12, 3) + _paths(0, 12, 9) + _paths(0, 12, 2) + _paths(0, 12, 10) + _paths(0, 6, 1)),
	]


## Ramen and goldfish on a lit street, with room for one more stall.
static func _room_for_one() -> Array:
	return _paths(0, 8, 5) + [
		[&"ramen", 6, 3, DOWN], [&"goldfish", 6, 8, UP], [&"lantern", 5, 3], [&"lantern", 5, 8],
	]


const SEATS := [[&"bench", 2, 7, UP], [&"bench", 3, 7, UP], [&"bench", 4, 7, UP]]


## Each of the three stalls that came later, where it is meant to be and where not,
## or beside one that came earlier.
static func later_stalls() -> Array[Sample]:
	var market := _room_for_one()
	var samples: Array[Sample] = [
		Sample.new("no seats, yakitori", &"mood", market + [[&"yakitori", 3, 3, DOWN]]),
		Sample.new("no seats, taiyaki", &"mood", market + [[&"taiyaki", 3, 3, DOWN]]),
		Sample.new("far corner, 2nd goldfish", &"takings", market + [[&"goldfish", 9, 10, UP]]),
		Sample.new("far corner, gallery", &"takings", market + [[&"shooting", 9, 10, UP]]),
		Sample.new("gallery on the street", &"", market + [[&"shooting", 3, 2, DOWN]]),
		Sample.new("the same, no room in front", &"shooting", market + [[&"shooting", 3, 2, DOWN], [&"lantern", 3, 4], [&"lantern", 4, 4]]),
		Sample.new("far corner, toys", &"toys", market + [[&"toys", 9, 10, UP]]),
		Sample.new("beside busy stalls, toys", &"toys", market + [[&"toys", 3, 3, DOWN]]),
	]
	samples[3].against = 2
	samples[5].against = 4
	samples[7].against = 6
	# Only there to compare with.
	samples[2].watch = &""
	samples[6].watch = &""
	return samples


## By name: what is there already, and where one more stall goes.
static func spots() -> Dictionary[String, Array]:
	var market := _room_for_one()
	return {
		"on the street, no seats": [market, [3, 3, DOWN]],
		"on the street, seats near": [market + SEATS, [3, 3, DOWN]],
		"dim spot by the gate": [market, [1, 8, UP]],
		"far dark corner": [market, [9, 10, UP]],
	}


## Left as they are for several evenings, to see what word of mouth does.
static func to_repeat() -> Array[Sample]:
	var tricks := single_tricks()
	return [tricks[0], tricks[1], tricks[2], dark_corner()]


static func _paths(from: int, to: int, y: int) -> Array:
	var paths := []
	for x in range(from, to):
		paths.append([&"path", x, y])
	return paths
