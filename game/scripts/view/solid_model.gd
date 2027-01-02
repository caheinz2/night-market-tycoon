class_name SolidModel
extends RefCounted
## What pictures made from small models have in common. tools/art/paint.py paints them.
##
## Each unit of the lot is one pixel: a cell is 32×32, z is up. Models are written with their
## front at the +y side (Facing.DOWN_LEFT) and turned from there.

const CELL := 32.0
const OUTLINE := Color("120f22")
## What dusk does to daylight colours. Glowing parts ignore it: they are marked with an
## alpha of 254, which EveningLight leaves alone.
const DUSK := Color(0.74, 0.70, 0.92)


## A finished picture. `offset` is where its top-left pixel goes, in units
## relative to the centre of the model's first cell.
class Picture:
	var image: Image
	var texture: Texture2D
	## The same together with which way its pixels face, for EveningLight. Only for what was painted so.
	var sided: Texture2D
	var offset: Vector2
	## Pixels to a unit, each way.
	var detail: int
	## Where smoke leaves it, relative to the same centre.
	var vent: Vector2

	func _init(p_image: Image, p_offset: Vector2, p_detail := 1) -> void:
		image = p_image
		texture = ImageTexture.create_from_image(image)
		offset = p_offset
		detail = p_detail

	## In units.
	func size() -> Vector2:
		return Vector2(image.get_size()) / detail

	## Whether there is anything at a spot, in units from the top left.
	func is_solid(spot: Vector2) -> bool:
		var pixel := Vector2i((spot * detail).floor())
		return Rect2i(Vector2i.ZERO, image.get_size()).has_point(pixel) and image.get_pixelv(pixel).a > 0.5
