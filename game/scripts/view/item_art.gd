class_name ItemArt
extends RefCounted
## Pictures for everything in the Catalogue, from the files that tools/art/paint.py makes.

const DARK_WOOD := Color("6e4a33")
const CREAM := Color("f2e3c2")
const NAVY := Color("2f4583")
const PAPER := Color("ffd98a")

## The middle of a lantern's paper, from the middle of its cell.
const LANTERN_PAPER := Vector2(0, -40)
const GLOW_REACH := 30

static var _glow: Texture2D


## The picture of an item. There is a `small` one too, for small windows: see PaintedArt.
static func picture(id: StringName, facing: int, small := false) -> SolidModel.Picture:
	if id == &"path":
		return GroundArt.path(Vector2i.ZERO, small)
	# What has no front looks the same whichever way it is turned.
	var type := Catalogue.find(id)
	if type != null and not type.has_front():
		return PaintedArt.picture(id, small)
	return PaintedArt.picture("%s-%d" % [id, Facing.normalized(facing)], small)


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
