class_name ItemArt
extends RefCounted
## Placeholder pictures for everything in the Catalogue.
##
## Models are written with their front at y = 16; see SolidModel.

const WOOD := Color("a8764a")
const DARK_WOOD := Color("6e4a33")
const CREAM := Color("f2e3c2")
const RED := Color("c8402f")
const NAVY := Color("2f4583")
const IRON := Color("4a4a55")
const PAPER := Color("ffd98a")

static var _pictures: Dictionary[String, SolidModel.Picture] = {}


## The picture of an item, painted the first time it is asked for.
static func picture(id: StringName, facing: int) -> SolidModel.Picture:
	var key := "%s %d" % [id, Facing.normalized(facing)]
	if not _pictures.has(key):
		_pictures[key] = _paint(id, facing)
	return _pictures[key]


static func _paint(id: StringName, facing: int) -> SolidModel.Picture:
	match id:
		&"yakitori":
			return _yakitori().face(facing).paint()
		&"ramen":
			return _ramen().face(facing).paint()
		&"goldfish":
			return _goldfish().face(facing).paint()
		&"lantern":
			return _lantern().paint(20.0)
		&"bench":
			return _bench().face(facing).paint()
		&"path":
			return GroundArt.tile(GroundArt.Kind.PATH, 0)
	push_error("No picture for item '%s'" % id)
	var missing := SolidModel.new(Vector2(16, 16))
	missing.box(Vector3(2, 2, 0), Vector3(12, 12, 12), Color.MAGENTA)
	return missing.paint()


## A grill under a striped awning, with a red lantern at the front.
static func _yakitori() -> SolidModel:
	var m := SolidModel.new(Vector2(32, 16))
	m.box(Vector3(2, 1, 0), Vector3(28, 1, 14), DARK_WOOD).striped(DARK_WOOD.lightened(0.1), 0, 4)
	for x: float in [2, 29]:
		m.box(Vector3(x, 1, 0), Vector3(1, 1, 27), DARK_WOOD)
		m.box(Vector3(x, 13, 0), Vector3(1, 1, 22), DARK_WOOD)
	m.box(Vector3(2, 8, 0), Vector3(28, 6, 8), WOOD).striped(WOOD.darkened(0.15), 0, 4)
	m.box(Vector3(4, 9, 8), Vector3(18, 4, 2), IRON)
	m.box(Vector3(5, 10, 10), Vector3(16, 2, 0.5), Color("ff7a2a")).glow()
	for x in range(6, 21, 3):
		m.box(Vector3(x, 9, 10.5), Vector3(1, 5, 1), Color("8a4a22"))
	m.box(Vector3(24, 9, 8), Vector3(4, 4, 1), CREAM)
	m.awning(Vector2(0, 0), Vector2(32, 16), 30, 23, RED).striped(CREAM, 0, 4)
	m.box(Vector3(0, 15, 19), Vector3(32, 1, 3), RED).striped(CREAM, 0, 4)
	m.ball(Vector3(28, 16, 14), Vector3(2.5, 2.5, 3.5), Color("ff5a3a")).glow()
	return m


## A tall wooden cart on wheels, with a tiled roof and a steaming chimney.
static func _ramen() -> SolidModel:
	var m := SolidModel.new(Vector2(32, 16))
	for x: float in [2, 28]:
		m.box(Vector3(x, 2, 0), Vector3(2, 12, 12), DARK_WOOD.darkened(0.3)) \
				.cut(Vector3(0, 1, 1), 22).cut(Vector3(0, -1, 1), 6) \
				.cut(Vector3(0, 1, -1), 10).cut(Vector3(0, -1, -1), -6)
		m.box(Vector3(x - 0.5, 6.5, 4.5), Vector3(3, 3, 3), WOOD)
	m.box(Vector3(4, 2, 4), Vector3(24, 11, 9), WOOD.lightened(0.1)).striped(WOOD, 2, 3)
	m.box(Vector3(4, 12, 12), Vector3(24, 3, 1), CREAM)
	for x: float in [4, 27]:
		m.box(Vector3(x, 2, 12), Vector3(1, 1, 16), DARK_WOOD)
		m.box(Vector3(x, 13, 12), Vector3(1, 1, 16), DARK_WOOD)
	m.box(Vector3(4, 2, 12), Vector3(24, 1, 13), WOOD).striped(WOOD.darkened(0.15), 0, 3)
	m.box(Vector3(18, 5, 13), Vector3(6, 6, 5), Color("a9b0bd"))
	for x: float in [7, 12]:
		m.box(Vector3(x, 12, 13), Vector3(3, 2, 2), Color.WHITE)
	m.gable(Vector3(1, 0, 27), Vector3(30, 16, 8), Color("4f6f6a")).striped(Color("456059"), 0, 2)
	m.box(Vector3(4, 14, 20), Vector3(24, 1, 7), NAVY).striped(NAVY.lightened(0.35), 0, 4)
	m.box(Vector3(24, 3, 30), Vector3(2, 2, 10), IRON)
	m.ball(Vector3(25, 4, 43), Vector3(2.5, 2.5, 2), Color("e4e6f2"))
	m.ball(Vector3(23, 4, 47), Vector3(2, 2, 1.5), Color("cfd2e6"))
	return m


## A low, open tub of fish, with a small canopy at the back.
static func _goldfish() -> SolidModel:
	var m := SolidModel.new(Vector2(32, 16))
	m.box(Vector3(1, 5, 0), Vector3(30, 10, 5), Color("7fb0c8")).striped(CREAM, 0, 5)
	m.box(Vector3(2, 6, 5), Vector3(28, 8, 0.5), Color("3f8fd0")).glow()
	for at: Vector2 in [Vector2(5, 8), Vector2(10, 11), Vector2(15, 7), Vector2(19, 11), Vector2(24, 8), Vector2(27, 12)]:
		m.box(Vector3(at.x, at.y, 5.5), Vector3(2, 1, 0.5), Color("ff8a3a")).glow()
	for x: float in [2, 29]:
		m.box(Vector3(x, 1, 0), Vector3(1, 1, 22), CREAM)
	m.box(Vector3(3, 1, 0), Vector3(26, 1, 8), Color("5f86a8"))
	m.awning(Vector2(0, 0), Vector2(32, 6), 24, 21, Color("58a6c8")).striped(CREAM, 0, 4)
	for x in range(5, 28, 7):
		m.box(Vector3(x, 5, 14), Vector3(2, 1, 3), Color("bfe6f5")).glow()
		m.box(Vector3(x, 5.5, 14), Vector3(1, 1, 1), Color("ff8a3a")).glow()
	return m


static func _lantern() -> SolidModel:
	var m := SolidModel.new(Vector2(16, 16))
	m.box(Vector3(6, 6, 0), Vector3(4, 4, 2), Color("8b8b96"))
	m.box(Vector3(7.5, 7.5, 2), Vector3(1, 1, 14), DARK_WOOD)
	m.ball(Vector3(8, 8, 20), Vector3(4, 4, 5.5), PAPER).glow().striped(Color("ffc566"), 2, 2)
	m.box(Vector3(6.5, 6.5, 25), Vector3(3, 3, 1), DARK_WOOD)
	return m


static func _bench() -> SolidModel:
	var m := SolidModel.new(Vector2(16, 16))
	for x: float in [2, 13]:
		m.box(Vector3(x, 4, 0), Vector3(1, 1, 11), DARK_WOOD)
		m.box(Vector3(x, 11, 0), Vector3(1, 1, 5), DARK_WOOD)
	m.box(Vector3(1, 5, 5), Vector3(14, 8, 1), WOOD.lightened(0.15)).striped(WOOD.darkened(0.15), 1, 2)
	m.box(Vector3(1, 3, 7), Vector3(14, 1, 2), WOOD)
	m.box(Vector3(1, 3, 10), Vector3(14, 1, 2), WOOD)
	return m
