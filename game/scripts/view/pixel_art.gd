class_name PixelArt
extends RefCounted
## Small pictures written as rows of letters, for what is too small to model.

## Paints one pixel for each letter found in `colors`, and an outline around
## them, so the picture is one pixel larger on every side.
static func paint(rows: PackedStringArray, colors: Dictionary[String, Color]) -> Texture2D:
	var size := Vector2i(rows[0].length(), rows.size())
	var image := Image.create_empty(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			if colors.has(rows[y][x]):
				var at := Vector2i(x + 1, y + 1)
				for side: Vector2i in Facing.STEPS:
					if image.get_pixelv(at + side).a == 0.0:
						image.set_pixelv(at + side, SolidModel.OUTLINE)
				image.set_pixelv(at, colors[rows[y][x]])
	return ImageTexture.create_from_image(image)
