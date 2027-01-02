extends RefCounted
## Sixteen things to choose from, for trying out the toolbar. Only the real ones
## are in the game; the others borrow their pictures and make no sense.

static var _real: Array[ItemType] = []


## Until put_back(). Scenes read the catalogue when they are made.
static func use() -> void:
	_real = Catalogue.all()
	var types := Catalogue.all()
	var food := ItemType.Kind.FOOD_STALL
	var game := ItemType.Kind.GAME_STALL
	var light := ItemType.Kind.LIGHT
	var seat := ItemType.Kind.SEAT
	for extra: Array in [
		[&"taiyaki", "Taiyaki stall", food, 2, 700, 20, &"yakitori"],
		[&"shooting", "Shooting gallery", game, 2, 900, 30, &"goldfish"],
		[&"toys", "Toys and masks", game, 2, 400, 40, &"goldfish"],
		[&"ice", "Shaved ice", food, 2, 550, 10, &"ramen"],
		[&"candy", "Candy floss", food, 2, 450, 10, &"yakitori"],
		[&"banner", "Banner", light, 1, 150, 0, &"lantern"],
		[&"string", "String of lights", light, 1, 250, 0, &"lantern"],
		[&"chimes", "Wind chimes", light, 1, 120, 0, &"lantern"],
		[&"table", "Table", seat, 1, 200, 0, &"bench"],
		[&"gravel", "Gravel", ItemType.Kind.GROUND, 1, 5, 0, &"path"],
	]:
		var about := "Something that isn't in the game, made up to see whether there is room."
		var type := ItemType.new(extra[0], extra[1], extra[2], extra[3], extra[4], about, extra[5])
		types.append(type)
		for facing in 4:
			for small: bool in [false, true]:
				var name := "%s-%d" % [type.id, facing] if type.has_front() else str(type.id)
				PaintedArt._pictures[PaintedArt.file(name, small)] = ItemArt.picture(extra[6], facing, small)
	Catalogue._all = types


static func put_back() -> void:
	Catalogue._all = _real
