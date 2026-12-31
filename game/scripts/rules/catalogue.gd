class_name Catalogue
extends RefCounted
## Everything the player can place, in the order to show it.

static var _all: Array[ItemType] = [
	ItemType.new(&"yakitori", "Yakitori stall", ItemType.Kind.FOOD_STALL, 2, 600, 30),
	ItemType.new(&"ramen", "Ramen cart", ItemType.Kind.FOOD_STALL, 2, 1000, 50),
	ItemType.new(&"goldfish", "Goldfish scooping", ItemType.Kind.GAME_STALL, 2, 500, 20, "goldfish stall"),
	ItemType.new(&"lantern", "Lantern", ItemType.Kind.LIGHT, 1, 100),
	ItemType.new(&"bench", "Bench", ItemType.Kind.SEAT, 1, 80),
	ItemType.new(&"path", "Path", ItemType.Kind.GROUND, 1, 10),
]


static func all() -> Array[ItemType]:
	return _all.duplicate()


## The type with this id, or null if there is none.
static func find(id: StringName) -> ItemType:
	for type in _all:
		if type.id == id:
			return type
	return null
