class_name ItemArt
extends RefCounted
## Pictures for everything in the Catalogue. The stalls are in StallArt.
##
## Models are written with their front at the largest y; see SolidModel.

const WOOD := Color("a8764a")
const DARK_WOOD := Color("6e4a33")
const CREAM := Color("f2e3c2")
const RED := Color("c8402f")
const NAVY := Color("2f4583")
const IRON := Color("4a4a55")
const PAPER := Color("ffd98a")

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
			return StallArt.yakitori().face(facing).paint()
		&"ramen":
			return StallArt.ramen().face(facing).paint()
		&"goldfish":
			return StallArt.goldfish().face(facing).paint()
		&"lantern":
			return _lantern().paint(2) # Room to sway.
		&"bench":
			return _bench().face(facing).paint()
		&"path":
			return GroundArt.tile(GroundArt.Kind.PATH, 0)
	push_error("No picture for item '%s'" % id)
	var missing := SolidModel.new(Vector2(32, 32))
	missing.box(Vector3(4, 4, 0), Vector3(24, 24, 24), Color.MAGENTA)
	return missing.paint()


## A paper lantern on a pole, with 市 on it, for the market. It can't be turned, so
## the character always faces the viewer.
static func _lantern() -> SolidModel:
	var m := SolidModel.new(Vector2(32, 32))
	var ink: Dictionary[String, Color] = {SignArt.INK: Color("7a1210")}
	m.box(Vector3(11, 11, 0), Vector3(10, 10, 3), Color("8b8b96"))
	m.box(Vector3(14.5, 14.5, 3), Vector3(3, 3, 24), DARK_WOOD)
	m.box(Vector3(12.5, 12.5, 26), Vector3(7, 7, 3), SolidModel.OUTLINE.lightened(0.1))
	m.ball(Vector3(16, 16, 40), Vector3(9, 9, 12), PAPER).glow().lined(Color("f5bd62"), 2, 4)
	m.figure(Vector3(28, 28, 45), SignArt.LARGE["市"], ink).glow().bare()
	m.box(Vector3(12.5, 12.5, 51), Vector3(7, 7, 3), SolidModel.OUTLINE.lightened(0.1))
	m.box(Vector3(15, 15, 54), Vector3(2, 2, 3), DARK_WOOD)
	return m


## A slatted bench whose back advertises ラムネ, as shops put out for customers.
static func _bench() -> SolidModel:
	var m := SolidModel.new(Vector2(32, 32))
	for x: float in [4, 26]:
		m.box(Vector3(x, 4, 0), Vector3(2, 2, 26), DARK_WOOD)
		m.box(Vector3(x, 24, 0), Vector3(2, 2, 10), DARK_WOOD)
		m.box(Vector3(x, 6, 7), Vector3(2, 18, 2), DARK_WOOD)
	m.box(Vector3(2, 10, 10), Vector3(28, 17, 2), WOOD.lightened(0.18)).lined(WOOD.darkened(0.35), 1, 4)
	m.box(Vector3(1, 6, 15), Vector3(30, 1, 11), WOOD.darkened(0.1)).lined(WOOD.darkened(0.35), 2, 4)
	m.box(Vector3(1, 7, 15), Vector3(30, 1, 11), Color("2f6f9a")) \
			.drawn(SignArt.board("ラムネ", Vector2i(30, 11), SignArt.SMALL), {SignArt.INK: Color(1.5, 1.45, 1.2)})
	return m
