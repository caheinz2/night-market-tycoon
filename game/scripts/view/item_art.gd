class_name ItemArt
extends RefCounted
## Placeholder pictures for everything in the Catalogue.
##
## Models are written with their front at the largest y; see SolidModel. Those
## that start with SolidModel.small are still to be redrawn with more detail.

const WOOD := Color("a8764a")
const DARK_WOOD := Color("6e4a33")
const CREAM := Color("f2e3c2")
const RED := Color("c8402f")
const NAVY := Color("2f4583")
const IRON := Color("4a4a55")
const PAPER := Color("ffd98a")

## Letters for the drawings below.
const INKS: Dictionary[String, Color] = {
	"k": Color("2b2130"), "r": Color("c8402f"), "c": Color("f8ecd2"), "b": Color("8a4a22"), "g": Color("7d9a4e"),
}
const PRICE_SLIP: Array[String] = ["......", "..rr..", ".r..r.", "..rr..", "......", "..k...", ".kkk..", "..k...", "..kk..", "......"]
const YAKITORI_POSTER: Array[String] = [
	"rrrrrrrrrrr", "r.........r", "r..bb.....r", "r..bb.bb..r", "r..gg.bb..r", "r..bb.gg..r", "r..bb.bb..r",
	"r...k.bb..r", "r...k..k..r", "r......k..r", "r.kkkkkk..r", "r.........r", "r..kkkkk..r", "rrrrrrrrrrr"]
## The cloth along the front of the awning, cut into half rounds at the bottom.
const YAKITORI_CLOTH: Array[String] = [
	"rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr",
	"................................................................",
	".....r..r...........r..........r............r...r...............",
	".....r.rrrr.......rrrrrr.......r...rr.......r...r...............",
	"....rrrr...r.........r..........rrr.........r....r..............",
	".....rr....r......rrrrrr.......rr...........rr...r..............",
	"......r..rr...........r.......r.............r....r..............",
	"......r...........r....r......r..................r..............",
	".......r..........r...........r.................r...............",
	".......r...........rrrrr.......rrrrrr.........rr................",
	"................................................................",
	"_......__......__......__......__......__......__......__......_",
	"__....____....____....____....____....____....____....____....__",
]

## The middle of a lantern's paper, from the middle of its cell.
const LANTERN_PAPER := Vector2(0, -40)
const GLOW_REACH := 30

static var _glow: Texture2D
static var _pictures: Dictionary[String, SolidModel.Picture] = {}


## The picture of an item, painted the first time it is asked for.
static func picture(id: StringName, facing: int) -> SolidModel.Picture:
	# What has no front looks the same whichever way it is turned.
	var type := Catalogue.find(id)
	var turned := Facing.normalized(facing) if type == null or type.has_front() else 0
	var key := "%s %d" % [id, turned]
	if not _pictures.has(key):
		_pictures[key] = _paint(id, facing)
	return _pictures[key]


## Light in the air around a lantern, to be added to what is behind it. The
## light on the ground is up to EveningLight.
static func glow() -> Texture2D:
	if _glow == null:
		var image := Image.create_empty(GLOW_REACH * 2, GLOW_REACH * 2, false, Image.FORMAT_RGBA8)
		for y in GLOW_REACH * 2:
			for x in GLOW_REACH * 2:
				var away := Vector2(x + 0.5 - GLOW_REACH, y + 0.5 - GLOW_REACH).length() / GLOW_REACH
				image.set_pixel(x, y, Color(1.0, 0.66, 0.28, 0.42 * pow(maxf(0.0, 1.0 - away), 2.0)))
		_glow = ImageTexture.create_from_image(image)
	return _glow


static func _paint(id: StringName, facing: int) -> SolidModel.Picture:
	match id:
		&"yakitori":
			return _yakitori().face(facing).paint()
		&"ramen":
			return _ramen().face(facing).paint()
		&"goldfish":
			return _goldfish().face(facing).paint()
		&"lantern":
			return _lantern().paint(2) # Room to sway.
		&"bench":
			return _bench().face(facing).paint()
		&"path":
			return GroundArt.tile(GroundArt.Kind.PATH, 0)
	push_error("No picture for item '%s'" % id)
	var missing := SolidModel.small(Vector2(16, 16))
	missing.box(Vector3(2, 2, 0), Vector3(12, 12, 12), Color.MAGENTA)
	return missing.paint()


## A charcoal grill under a striped awning. The cloth at the front says what
## it is (やきとり), and a red paper lantern hangs at the front.
static func _yakitori() -> SolidModel:
	var m := SolidModel.new(Vector2(64, 32))
	var plank := WOOD.darkened(0.25)
	# The back wall, with a poster and a crate for whoever walks behind.
	m.box(Vector3(4, 2, 0), Vector3(56, 2, 30), DARK_WOOD.lightened(0.06)).lined(DARK_WOOD.darkened(0.25), 0, 7)
	m.box(Vector3(4, 1, 24), Vector3(56, 1, 2), DARK_WOOD.darkened(0.15))
	m.box(Vector3(16, 1, 9), Vector3(11, 1, 14), CREAM).drawn(YAKITORI_POSTER, INKS, SolidModel.BACK)
	m.box(Vector3(38, 0, 0), Vector3(15, 2, 11), Color("c9a13c")).lined(Color("8a6a24"), 2, 4).lined(Color("8a6a24"), 0, 5)
	for x: float in [3, 59]:
		m.box(Vector3(x, 2, 0), Vector3(2, 2, 55), DARK_WOOD)
		m.box(Vector3(x, 27, 0), Vector3(2, 2, 46), DARK_WOOD)
	# The counter: planks, a worn kick board, and what things cost on paper slips.
	m.box(Vector3(5, 16, 0), Vector3(54, 11, 16), WOOD).lined(plank, 0, 6)
	m.box(Vector3(5, 27, 0), Vector3(54, 0.5, 3), DARK_WOOD)
	for x: float in [10, 19, 28]:
		m.box(Vector3(x, 27, 4), Vector3(6, 0.5, 10), CREAM).drawn(PRICE_SLIP, INKS)
	m.box(Vector3(4, 15, 16), Vector3(56, 14, 2), WOOD.lightened(0.22)).lined(WOOD, 1, 5)
	# The grill, its coals, and skewers of meat with spring onion between.
	m.box(Vector3(8, 17, 18), Vector3(34, 9, 4), IRON).lined(IRON.darkened(0.3), 0, 6)
	m.box(Vector3(9, 18, 22), Vector3(32, 7, 0.5), Color("ff8a30")).glow().lined(Color("c8391a"), 0, 4, 2)
	for x in range(10, 40, 4):
		m.box(Vector3(x, 17, 23), Vector3(2, 9, 2), Color("a65a2a")).lined(Color("d9d08a"), 1, 3)
		m.box(Vector3(x, 26, 23), Vector3(1, 3, 1), Color("f0d9a0"))
	# A pot of sauce with its brush, and a stack of plates.
	m.box(Vector3(45, 19, 18), Vector3(6, 6, 6), Color("6b3a2a")).lined(Color("8f5238"), 2, 6, 2)
	m.box(Vector3(46, 20, 24), Vector3(4, 4, 0.5), Color("33190f"))
	m.box(Vector3(48, 21, 24), Vector3(1, 1, 5), CREAM)
	m.box(Vector3(53, 19, 18), Vector3(5, 6, 4), Color("e9ecf2")).lined(Color("8fa0bd"), 2, 2)
	m.awning(Vector2(0, 0), Vector2(64, 31), 61, 48, RED).lined(RED.darkened(0.2), 0, 8) \
			.striped(CREAM, 0, 8).lined(CREAM.darkened(0.14), 0, 16)
	m.box(Vector3(0, 31, 35), Vector3(64, 1, 13), CREAM).drawn(YAKITORI_CLOTH, INKS)
	m.box(Vector3(55, 30, 37), Vector3(4, 4, 2), SolidModel.OUTLINE)
	m.ball(Vector3(57, 32, 30), Vector3(5, 5, 7), Color("ff5a3a")).glow().lined(Color("d23a26"), 2, 3)
	m.box(Vector3(55, 30, 22), Vector3(4, 4, 2), SolidModel.OUTLINE)
	# Out from under the front of the awning, above the grill.
	m.vent = Vector3(25, 32, 48)
	return m


## A tall wooden cart on wheels, with a tiled roof and a chimney.
static func _ramen() -> SolidModel:
	var m := SolidModel.small(Vector2(32, 16))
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
	m.vent = Vector3(50, 8, 80)
	return m


## A low, open tub of fish, with a small canopy at the back.
static func _goldfish() -> SolidModel:
	var m := SolidModel.small(Vector2(32, 16))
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
	var m := SolidModel.small(Vector2(16, 16))
	m.box(Vector3(6, 6, 0), Vector3(4, 4, 2), Color("8b8b96"))
	m.box(Vector3(7.5, 7.5, 2), Vector3(1, 1, 14), DARK_WOOD)
	m.ball(Vector3(8, 8, 20), Vector3(4, 4, 5.5), PAPER).glow().striped(Color("ffc566"), 2, 2)
	m.box(Vector3(6.5, 6.5, 25), Vector3(3, 3, 1), DARK_WOOD)
	return m


static func _bench() -> SolidModel:
	var m := SolidModel.small(Vector2(16, 16))
	for x: float in [2, 13]:
		m.box(Vector3(x, 4, 0), Vector3(1, 1, 11), DARK_WOOD)
		m.box(Vector3(x, 11, 0), Vector3(1, 1, 5), DARK_WOOD)
	m.box(Vector3(1, 5, 5), Vector3(14, 8, 1), WOOD.lightened(0.15)).striped(WOOD.darkened(0.15), 1, 2)
	m.box(Vector3(1, 3, 7), Vector3(14, 1, 2), WOOD)
	m.box(Vector3(1, 3, 10), Vector3(14, 1, 2), WOOD)
	return m
