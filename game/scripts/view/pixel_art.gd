class_name PixelArt
extends RefCounted
## Small pictures written as rows of letters, for what is too small to model.

## Twice as large, for pictures still drawn for half the detail. Rounds slanted
## edges instead of doubling their steps (the "Scale2x" rule).
static func enlarged(rows: PackedStringArray) -> PackedStringArray:
	var large := PackedStringArray()
	for y in rows.size():
		var upper := ""
		var lower := ""
		for x in rows[y].length():
			var here := rows[y][x]
			var above := rows[y - 1][x] if y > 0 else "."
			var below := rows[y + 1][x] if y < rows.size() - 1 else "."
			var left := rows[y][x - 1] if x > 0 else "."
			var right := rows[y][x + 1] if x < rows[y].length() - 1 else "."
			if above == below or left == right:
				upper += here + here
				lower += here + here
				continue
			upper += (left if left == above else here) + (right if above == right else here)
			lower += (left if left == below else here) + (right if below == right else here)
		large.append(upper)
		large.append(lower)
	return large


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
