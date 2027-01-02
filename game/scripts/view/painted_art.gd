class_name PaintedArt
extends RefCounted
## Pictures from game/art, which tools/art/paint.py makes. There are two sets: in
## full there are two pixels to a unit, and in the small one, for small windows and
## for zooming out, there is one.

const FULL_DETAIL := 2

static var _pictures: Dictionary[String, SolidModel.Picture] = {}


## Something that stands, by the name of its file.
static func picture(name: String, small: bool) -> SolidModel.Picture:
	var key := file(name, small)
	if not _pictures.has(key):
		var places := ArtPlaces.SMALL if small else ArtPlaces.FULL
		_pictures[key] = SolidModel.Picture.new(image(name, small), places[name], detail(small))
		_pictures[key].vent = ArtPlaces.VENTS.get(name, Vector2.ZERO)
	return _pictures[key]


static func image(name: String, small: bool) -> Image:
	return load(file(name, small))


static func file(name: String, small: bool) -> String:
	return "res://art/%s%s.png" % ["small/" if small else "", name]


## Pixels to a unit.
static func detail(small: bool) -> int:
	return 1 if small else FULL_DETAIL
