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


	func _init(p_name: String, p_watch: StringName, items: Array, size := Land.SMALLEST) -> void:
		layout.grow(size)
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


## The last two stalls, each where it is meant to be and where not: shaved ice at the gate or at the far
## end of a long lane, and plants on the busy lane or on a quiet one beside it. Both spots
## have a lantern and a path in front.
static func quiet_stalls() -> Array[Sample]:
	var lane := _long_lane()
	var quiet := _side_lane()
	var samples: Array[Sample] = [
		Sample.new("ice by the gate", &"", lane + [[&"ice", 2, 3, DOWN]], Land.LARGEST),
		Sample.new("ice at the far end", &"ice", lane + [[&"ice", 16, 3, DOWN]], Land.LARGEST),
		Sample.new("plants on the busy lane", &"", quiet + [[&"plants", 5, 8, UP]], Land.LARGEST),
		Sample.new("plants on a quiet lane", &"plants", quiet + [[&"plants", 12, 13, DOWN]], Land.LARGEST),
	]
	samples[3].against = 2
	return samples


## The same two where they are meant to be, with a decoration that might suit them or not.
static func quiet_and_decorated() -> Array[Sample]:
	var end := _long_lane() + [[&"ice", 16, 3, DOWN]]
	var quiet := _side_lane() + [[&"plants", 12, 13, DOWN]]
	var samples: Array[Sample] = [
		Sample.new("ice at the far end", &"", end, Land.LARGEST),
		Sample.new("the same, tub", &"ice", end + [[&"tub", 14, 6]], Land.LARGEST),
		Sample.new("the same, banner", &"ice", end + [[&"banner", 16, 2]], Land.LARGEST),
		Sample.new("the same, chimes", &"ice", end + [[&"chimes", 17, 7]], Land.LARGEST),
		Sample.new("plants on a quiet lane", &"", quiet, Land.LARGEST),
		Sample.new("the same, chimes", &"plants", quiet + [[&"chimes", 13, 16]], Land.LARGEST),
		Sample.new("the same, banner", &"plants", quiet + [[&"banner", 12, 12]], Land.LARGEST),
	]
	samples[5].against = 4
	samples[6].against = 4
	return samples


## All along one side of the largest lot, with food and a game in the middle.
static func _long_lane() -> Array:
	return _paths(0, 19, 5) + [
		[&"yakitori", 5, 3, DOWN], [&"goldfish", 9, 3, DOWN], [&"ramen", 13, 3, DOWN],
		[&"lantern", 1, 3], [&"lantern", 4, 3], [&"lantern", 8, 3], [&"lantern", 12, 3], [&"lantern", 15, 3], [&"lantern", 18, 3],
		[&"bench", 6, 7, UP], [&"bench", 13, 7, UP],
	]


## A busy lane from the gate, and a quiet one that leads off it to nothing else.
static func _side_lane() -> Array:
	var lanes := _paths(0, 12, 5) + _paths(0, 12, 6) + _paths(10, 17, 15)
	for y in range(7, 15):
		lanes.append([&"path", 10, y])
	return lanes + [
		[&"yakitori", 2, 3, DOWN], [&"goldfish", 5, 3, DOWN], [&"ramen", 8, 3, DOWN], [&"taiyaki", 2, 8, UP],
		[&"lantern", 4, 3], [&"lantern", 7, 3], [&"lantern", 4, 8], [&"lantern", 7, 8], [&"lantern", 9, 9], [&"lantern", 11, 13], [&"lantern", 14, 13],
		[&"bench", 8, 8, UP], [&"bench", 1, 8, UP],
	]


## Each decoration where it is meant to be, and then where it isn't, both times against
## nothing and against a lantern or a bench for the same money. The groups are by type id.
static func decorations() -> Dictionary[StringName, Array]:
	var food := [[&"yakitori", 2, 3, DOWN], [&"ramen", 5, 3, DOWN], [&"lantern", 4, 3], [&"bench", 3, 7, UP], [&"bench", 4, 7, UP]]
	var long := _paths(0, 19, 5) + food
	var short := _paths(0, 12, 5) + food
	var far_lit := long + [[&"goldfish", 6, 13, UP], [&"lantern", 5, 13]]
	var facing_away := long + [[&"goldfish", 6, 10, DOWN], [&"lantern", 5, 10]]
	var dark := short + [[&"goldfish", 7, 9, UP]]
	var far_dark := short + [[&"goldfish", 9, 10, UP]]
	var snacks := _paths(0, 12, 5) + [
		[&"taiyaki", 3, 3, DOWN], [&"goldfish", 6, 3, DOWN], [&"lantern", 5, 3], [&"lantern", 8, 3], [&"shooting", 9, 2, DOWN]]
	var meals := _paths(0, 12, 5) + [[&"yakitori", 3, 3, DOWN], [&"ramen", 6, 3, DOWN], [&"lantern", 5, 3], [&"lantern", 8, 3]]
	var seated := meals + [[&"bench", 2, 7, UP], [&"bench", 4, 7, UP], [&"bench", 6, 7, UP], [&"bench", 8, 7, UP]]
	return {
		&"banner": _against(&"goldfish", "far off, lit", far_lit, [&"banner", 8, 13], [&"lantern", 8, 13], Land.LARGEST)
				+ _against(&"goldfish", "dark, by the street", dark, [&"banner", 6, 9], [&"lantern", 6, 9]),
		&"chimes": _against(&"goldfish", "faces away, lit", facing_away, [&"chimes", 6, 12], [&"lantern", 8, 10], Land.LARGEST)
				+ _against(&"goldfish", "far dark corner", far_dark, [&"chimes", 8, 9], [&"lantern", 8, 10]),
		&"glories": _against(&"mood", "busy lane, enough seats", seated, [&"glories", 5, 6], [&"bench", 5, 7, UP])
				+ _against(&"mood", "meals, off the lane", meals, [&"glories", 5, 8], [&"bench", 5, 8, UP]),
		&"tub": _against(&"stay", "busy lane, no meals", snacks, [&"tub", 5, 6], [&"bench", 5, 6, UP])
				+ _against(&"mood", "meals, no seats", meals, [&"tub", 4, 6], [&"bench", 4, 6, UP]),
	}


## A market as it is, with a decoration, and with something else instead.
static func _against(watch: StringName, name: String, market: Array, decoration: Array, other: Array, size := Land.SMALLEST) -> Array[Sample]:
	return [
		Sample.new(name, watch, market, size),
		Sample.new("the same, %s" % decoration[0], watch, market + [decoration], size),
		Sample.new("the same, %s" % other[0], watch, market + [other], size),
	]


## The street, and the same with ten of one decoration in one place, or the money for
## lanterns and benches spent on decorations.
static func ten_of_a_kind() -> Array[Sample]:
	var street := []
	for item in whole_markets()[0].layout.items():
		street.append([item.type.id, item.cell.x, item.cell.y, item.facing])
	var samples: Array[Sample] = [Sample.new("street", &"", street)]
	for id: StringName in [&"banner", &"chimes", &"glories", &"tub"]:
		for count: int in [1, 10]:
			var more := []
			for i in count:
				@warning_ignore("integer_division")
				more.append([id, 7 + i % 5, 9 + i / 5])
			samples.append(Sample.new("%d × %s" % [count, id], &"takings", street + more))
			if count == 10:
				samples[-1].against = samples.size() - 2
	return samples


## By name: what is there already, where one more stall goes, and how large the lot is.
static func spots() -> Dictionary[String, Array]:
	var market := _room_for_one()
	return {
		"on the street, no seats": [market, [3, 3, DOWN]],
		"on the street, seats near": [market + SEATS, [3, 3, DOWN]],
		"dim spot by the gate": [market, [1, 8, UP]],
		"far dark corner": [market, [9, 10, UP]],
		"far end of a long lane": [_long_lane(), [16, 3, DOWN], Land.LARGEST],
		"quiet lane, lit": [_side_lane(), [12, 13, DOWN], Land.LARGEST],
		"street, decorated": [market + [[&"banner", 2, 3], [&"tub", 4, 6], [&"chimes", 1, 7]], [3, 3, DOWN]],
		"far end, decorated": [_long_lane() + [[&"banner", 16, 2], [&"tub", 14, 6], [&"chimes", 18, 7]], [16, 3, DOWN], Land.LARGEST],
	}


## Two lanes and a way between them on all the land there is, and the same stalls,
## lanterns and benches crammed into the smallest lot. What is saved on paths isn't
## spent: there is no room for anything else.
static func large_and_crammed() -> Array[Sample]:
	var large := _paths(0, 19, 5) + _paths(0, 19, 6) + _paths(1, 19, 14) + _paths(1, 19, 15)
	for y in range(7, 14):
		large += _paths(9, 11, y)
	large += [
		[&"yakitori", 2, 4, DOWN], [&"goldfish", 7, 4, DOWN], [&"ramen", 13, 4, DOWN],
		[&"ramen", 4, 8, UP], [&"yakitori", 13, 8, UP],
		[&"goldfish", 3, 13, DOWN], [&"yakitori", 12, 13, DOWN],
		[&"ramen", 6, 17, UP], [&"goldfish", 13, 17, UP],
	]
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(9, 4), Vector2i(12, 4), Vector2i(3, 8), Vector2i(8, 8), Vector2i(15, 8), Vector2i(17, 4),
			Vector2i(8, 11), Vector2i(5, 13), Vector2i(14, 13), Vector2i(8, 17), Vector2i(12, 17), Vector2i(2, 17), Vector2i(17, 17)]:
		large.append([&"lantern", cell.x, cell.y])
	for cell: Vector2i in [Vector2i(5, 4), Vector2i(6, 4), Vector2i(11, 4), Vector2i(15, 4), Vector2i(16, 4), Vector2i(7, 13), Vector2i(8, 13), Vector2i(15, 13)]:
		large.append([&"bench", cell.x, cell.y, DOWN])
	for cell: Vector2i in [Vector2i(6, 8), Vector2i(7, 8), Vector2i(12, 8), Vector2i(16, 8), Vector2i(4, 17), Vector2i(5, 17), Vector2i(10, 17), Vector2i(11, 17)]:
		large.append([&"bench", cell.x, cell.y, UP])
	var crammed := _paths(0, 12, 5) + _paths(0, 12, 6) + _paths(3, 12, 10) + _paths(3, 12, 1) + [
		[&"yakitori", 1, 4, DOWN], [&"goldfish", 4, 4, DOWN], [&"ramen", 7, 4, DOWN],
		[&"ramen", 1, 8, UP], [&"goldfish", 4, 8, UP], [&"yakitori", 7, 8, UP],
		[&"yakitori", 4, 9, DOWN], [&"goldfish", 7, 9, DOWN], [&"ramen", 7, 2, UP],
	]
	for cell: Vector2i in [Vector2i(0, 4), Vector2i(3, 4), Vector2i(6, 4), Vector2i(9, 4), Vector2i(0, 8), Vector2i(3, 8), Vector2i(6, 8), Vector2i(9, 8),
			Vector2i(6, 9), Vector2i(9, 9), Vector2i(3, 11), Vector2i(8, 11), Vector2i(6, 2), Vector2i(9, 2)]:
		crammed.append([&"lantern", cell.x, cell.y])
	for cell: Vector2i in [Vector2i(10, 4), Vector2i(11, 4), Vector2i(3, 2), Vector2i(4, 2)]:
		crammed.append([&"bench", cell.x, cell.y, DOWN if cell.y == 4 else UP])
	for cell: Vector2i in [Vector2i(10, 8), Vector2i(11, 8), Vector2i(4, 11), Vector2i(5, 11), Vector2i(6, 11), Vector2i(7, 11), Vector2i(9, 11), Vector2i(10, 11),
			Vector2i(1, 9), Vector2i(2, 9), Vector2i(5, 2), Vector2i(10, 2)]:
		crammed.append([&"bench", cell.x, cell.y, DOWN if cell.y == 9 else UP])
	return [
		Sample.new("crammed into 12×12", &"takings", crammed),
		Sample.new("lanes on 20×20", &"takings", large, Land.LARGEST),
	]


## A stall on the largest lot that can't be seen from the street with the others.
static func out_of_the_way() -> Array[Sample]:
	var market := _paths(0, 12, 5) + _paths(0, 12, 6) + [
		[&"yakitori", 3, 4, DOWN], [&"ramen", 7, 4, DOWN], [&"lantern", 5, 4], [&"lantern", 9, 4],
		[&"bench", 2, 4, DOWN], [&"bench", 6, 4, DOWN], [&"goldfish", 6, 17, UP],
	]
	var path := []
	for y in range(7, 17):
		path += _paths(6, 8, y)
	var at_stall := [[&"lantern", 5, 17]]
	var on_the_way := [[&"lantern", 5, 9], [&"lantern", 8, 13]]
	return [
		Sample.new("nothing leads there", &"goldfish", market, Land.LARGEST),
		Sample.new("a path to it", &"goldfish", market + path, Land.LARGEST),
		Sample.new("a lantern beside it", &"goldfish", market + at_stall, Land.LARGEST),
		Sample.new("three lanterns, no path", &"goldfish", market + at_stall + on_the_way, Land.LARGEST),
		Sample.new("a path and three lanterns", &"goldfish", market + path + at_stall + on_the_way, Land.LARGEST),
	]


## The same money twice: the street with the later stalls, and then a strip of land
## with a few more things on it, or only more things on the smallest lot.
static func land_or_more_stalls() -> Array[Sample]:
	var market := []
	for item in whole_markets()[0].layout.items():
		market.append([item.type.id, item.cell.x, item.cell.y, item.facing])
	market += [[&"taiyaki", 9, 8, UP], [&"toys", 8, 4, DOWN]]
	# For 4080, and 3340 for what stands on it.
	var strip := _paths(12, 16, 5) + _paths(12, 16, 6) + [
		[&"shooting", 14, 9, UP], [&"ramen", 12, 4, DOWN], [&"yakitori", 12, 8, UP],
		[&"lantern", 11, 4], [&"lantern", 14, 4], [&"lantern", 11, 8],
		[&"bench", 15, 4, DOWN], [&"bench", 15, 8, UP],
	]
	# For 7420 as well, on lanes behind the stalls of the street.
	var more := _paths(1, 10, 2) + _paths(1, 10, 10) + [
		[&"shooting", 9, 1, DOWN], [&"shooting", 9, 11, UP], [&"ramen", 1, 1, DOWN], [&"ramen", 3, 11, UP],
		[&"yakitori", 5, 1, DOWN], [&"goldfish", 6, 11, UP], [&"taiyaki", 0, 4, DOWN],
		[&"lantern", 3, 1], [&"lantern", 4, 1], [&"lantern", 7, 1], [&"lantern", 8, 1], [&"lantern", 5, 11], [&"lantern", 8, 11],
		[&"goldfish", 0, 11, UP],
		[&"bench", 0, 8, UP], [&"bench", 1, 8, UP], [&"bench", 11, 4, DOWN],
	]
	var samples: Array[Sample] = [
		Sample.new("more on 12×12", &"takings", market + more),
		Sample.new("one strip, filled", &"takings", market + strip, Vector2i(16, 12)),
		Sample.new("neither", &"takings", market),
	]
	return samples


## Left as they are for several evenings, to see what word of mouth does.
static func to_repeat() -> Array[Sample]:
	var tricks := single_tricks()
	return [tricks[0], tricks[1], tricks[2], dark_corner()]


static func _paths(from: int, to: int, y: int) -> Array:
	var paths := []
	for x in range(from, to):
		paths.append([&"path", x, y])
	return paths
