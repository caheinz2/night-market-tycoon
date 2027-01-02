class_name Catalogue
extends RefCounted
## Everything the player can place, in the order to show it.

static var _all: Array[ItemType] = [
	ItemType.new(&"yakitori", "Yakitori stall", ItemType.Kind.FOOD_STALL, 2, 600,
			"Cheaper than ramen. Its smell draws hungry people, who like a seat too.", 30),
	ItemType.new(&"ramen", "Ramen cart", ItemType.Kind.FOOD_STALL, 2, 1000,
			"Earns more a meal. Its smell draws hungry people, who like a seat too.", 50),
	ItemType.new(&"goldfish", "Goldfish scooping", ItemType.Kind.GAME_STALL, 2, 500,
			"A game for people who want some fun. Nobody needs a seat for it.", 20, "goldfish stall"),
	ItemType.new(&"taiyaki", "Taiyaki stall", ItemType.Kind.FOOD_STALL, 2, 400,
			"Fish-shaped cakes, quick to buy and eaten on the go. Nobody needs a seat.", 20).served_in(1.5).as_snack(0.35),
	ItemType.new(&"shooting", "Shooting gallery", ItemType.Kind.GAME_STALL, 2, 1200,
			"Seen from far off, even in a corner. Turns are slow: keep room in front.", 50
			).served_in(7.0).seen_from_afar(2.0).queues_in_the_open(1.0),
	ItemType.new(&"toys", "Toys and masks", ItemType.Kind.GOODS_STALL, 2, 700,
			"People buy once they have eaten or played, even on their way home.", 25, "toy stall").served_in(3.0),
	ItemType.new(&"lantern", "Lantern", ItemType.Kind.LIGHT, 1, 100,
			"Makes stalls near it easier to notice. People linger in its light."),
	ItemType.new(&"bench", "Bench", ItemType.Kind.SEAT, 1, 80,
			"People sit down near where they bought food, or to rest their feet."),
	ItemType.new(&"path", "Path", ItemType.Kind.GROUND, 1, 10,
			"People out for a stroll keep to paths, so lead them past your stalls."),
	ItemType.new(&"banner", "Striped banner", ItemType.Kind.DECORATION, 1, 100,
			"Lets people spot a stall right beside it from far off. Nobody lingers.", 0, "banner").showing_off(2.5),
	ItemType.new(&"chimes", "Wind chimes", ItemType.Kind.DECORATION, 1, 100,
			"Strollers who hear them come over, even from behind things. They give no light.").heard_within(9.0),
	ItemType.new(&"glories", "Morning glories", ItemType.Kind.DECORATION, 1, 80,
			"Cheer up whoever strolls past, once an evening. They draw nobody.").cheering(0.07, 1.5),
	ItemType.new(&"tub", "Tub of cold water", ItemType.Kind.DECORATION, 1, 80,
			"People who have walked a while cool off here, once, and stay longer.", 0, "tub").refreshing(30.0, 4.0),
]


static func all() -> Array[ItemType]:
	return _all.duplicate()


## The type with this id, or null if there is none.
static func find(id: StringName) -> ItemType:
	for type in _all:
		if type.id == id:
			return type
	return null
