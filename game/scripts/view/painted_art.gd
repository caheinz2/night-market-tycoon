class_name PaintedArt
extends RefCounted
## Pictures from game/art, which tools/art/paint.py makes. There are two sets: in
## full there are two pixels to a unit, and in the small one, for small windows and
## for zooming out, there is one.

const FULL_DETAIL := 2

static var _pictures: Dictionary[String, SolidModel.Picture] = {}
static var _outlines: Dictionary[String, PackedVector2Array] = {}


## Something that stands, by the name of its file.
static func picture(name: String, small: bool) -> SolidModel.Picture:
	var key := file(name, small)
	if not _pictures.has(key):
		var places := ArtPlaces.SMALL if small else ArtPlaces.FULL
		_pictures[key] = SolidModel.Picture.new(image(name, small), places[name], detail(small))
		_pictures[key].vent = ArtPlaces.VENTS.get(name, Vector2.ZERO)
		_pictures[key].sided = _with_sides(_pictures[key].texture, name, small)
	return _pictures[key]


static func _with_sides(texture: Texture2D, name: String, small: bool) -> Texture2D:
	if not ResourceLoader.exists(file("sides/" + name, small)):
		return texture
	var both := CanvasTexture.new()
	both.diffuse_texture = texture
	both.normal_texture = ImageTexture.create_from_image(image("sides/" + name, small))
	return both


## Where something around the lot is in the picture town.png and its size, in units.
static func town_area(name: String, small: bool) -> Rect2:
	var of := _town_places(small)[name]
	return Rect2(of[0], of[1], of[2], of[3])


## Where its top left goes, from the middle of its first cell.
static func town_offset(name: String, small: bool) -> Vector2:
	var of := _town_places(small)[name]
	return Vector2(of[4], of[5])


## Its outline from its own top left, in units: the rectangle without the corners that are
## empty, as those would take nearly as long to draw as the picture itself.
static func town_outline(name: String, small: bool) -> PackedVector2Array:
	var key := file(name, small)
	if not _outlines.has(key):
		var of := _town_places(small)[name]
		var outline := PackedVector2Array([Vector2.ZERO, Vector2(of[2], 0), Vector2(of[2], of[3]), Vector2(0, of[3])])
		for way in 2:
			var along := Vector2(0.5 if way == 0 else -0.5, 1.0)
			outline = _cut(outline, along, of[7 + 2 * way])
			outline = _cut(outline, -along, -of[6 + 2 * way])
		_outlines[key] = outline
	return _outlines[key]


## Keeps the part where a point times `along` is at most `most`.
static func _cut(outline: PackedVector2Array, along: Vector2, most: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	for i in outline.size():
		var here := outline[i]
		var next := outline[(i + 1) % outline.size()]
		var over := here.dot(along) - most
		var over_next := next.dot(along) - most
		if over <= 0.0:
			left.append(here)
		if over * over_next < 0.0:
			left.append(here.lerp(next, over / (over - over_next)))
	return left


static func _town_places(small: bool) -> Dictionary[String, Array]:
	return ArtPlaces.TOWN_SMALL if small else ArtPlaces.TOWN_FULL


static func image(name: String, small: bool) -> Image:
	return load(file(name, small))


static func file(name: String, small: bool) -> String:
	return "res://art/%s%s.png" % ["small/" if small else "", name]


## Pixels to a unit.
static func detail(small: bool) -> int:
	return 1 if small else FULL_DETAIL
