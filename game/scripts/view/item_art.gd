class_name ItemArt
extends RefCounted
## Pictures for everything in the Catalogue. The stalls are in StallArt.
##
## The stalls are still models painted at the start, at half the detail. Everything
## else comes from files.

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


## The picture of an item, made the first time it is asked for. What is drawn in
## full detail has a `small` one too, for small windows: see PaintedArt.
static func picture(id: StringName, facing: int, small := false) -> SolidModel.Picture:
	# What has no front looks the same whichever way it is turned.
	var type := Catalogue.find(id)
	var turned := Facing.normalized(facing) if type == null or type.has_front() else 0
	match id:
		&"lantern":
			return PaintedArt.picture("lantern", small)
		&"bench":
			return PaintedArt.picture("bench-%d" % turned, small)
		&"path":
			return GroundArt.path(Vector2i.ZERO, small)
	var key := "%s %d" % [id, turned]
	if small and _pictures.has(key + " small"):
		key += " small"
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
	push_error("No picture for item '%s'" % id)
	var missing := SolidModel.new(Vector2(32, 32))
	missing.box(Vector3(4, 4, 0), Vector3(24, 24, 24), Color.MAGENTA)
	return missing.paint()

