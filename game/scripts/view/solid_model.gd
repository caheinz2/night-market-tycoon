class_name SolidModel
extends RefCounted
## A small model made of simple solids, painted into a pixel image.
##
## Painting models rather than drawing each picture by hand keeps the four
## facings of an item consistent, and puts light and dusk in one place.
##
## Each unit of the lot is one pixel: a cell is 32×32, z is up. Models are written with their
## front at the +y side (Facing.DOWN_LEFT) and turned from there.

const CELL := 32.0
const OUTLINE := Color("120f22")
## Marks glowing pixels, which EveningLight leaves alone. Otherwise as good as 1.
const GLOW_ALPHA := 254.0 / 255.0
## What dusk does to daylight colours. Glowing parts ignore it.
const DUSK := Color(0.74, 0.70, 0.92)
const FRONT := Vector3(0, 1, 0)
const BACK := Vector3(0, -1, 0)
const RIGHT := Vector3(1, 0, 0)
const LEFT := Vector3(-1, 0, 0)
## The letter in a drawing where the solid has a hole.
const HOLE := "_"

## Width (x) and depth (y) of the ground the model stands on.
var size: Vector2
## Where smoke leaves the model, if it has any.
var vent: Vector3
## Pixels in one unit of the numbers passed in.
var _unit := 1.0
var _solids: Array[Solid] = []
var _figures: Array[Figure] = []
# How far the front has been turned from Facing.DOWN_LEFT, in quarter turns.
var _turns := 0


## Lines across a solid: `color` from `from` up to `every`, over and over.
class Band:
	var color: Color
	var axis: int
	var every: float
	var from: float


class Solid:
	var low: Vector3
	var high: Vector3
	var color: Color
	var glows := false
	## Extra planes that cut the box: inside is where normal · p <= d.
	var cuts: Array[Plane] = []
	## Rounded solids fill their box as an ellipsoid.
	var rounded := false
	## The last one that applies to a spot wins.
	var bands: Array[Band] = []
	## Rows of letters drawn on one side, a pixel each, from its top left.
	var rows: PackedStringArray
	var letters: Dictionary[String, Color]
	var drawn_on: Vector3
	var repeats := false
	var _unit: float

	func _init(unit: float) -> void:
		_unit = unit

	func glow() -> Solid:
		glows = true
		return self

	func cut(normal: Vector3, d: float) -> Solid:
		cuts.append(Plane(normal, d * _unit))
		return self

	## Bands of `width` that take turns with the solid's own colour.
	func striped(with: Color, axis: int, width: float) -> Solid:
		return lined(with, axis, width * 2.0, width)

	## A line of `width` at the end of every `every` along an axis.
	func lined(with: Color, axis: int, every: float, width := 1.0) -> Solid:
		var band := Band.new()
		band.color = with
		band.axis = axis
		band.every = every * _unit
		band.from = (every - width) * _unit
		bands.append(band)
		return self

	## Draws rows of letters on the side that faces `side`. Letters without a
	## colour leave the solid as it is, and HOLE lets you see through it.
	func drawn(p_rows: Array, colors: Dictionary[String, Color], side := FRONT, repeat := false) -> Solid:
		rows = PackedStringArray(p_rows)
		letters = colors
		drawn_on = side
		repeats = repeat
		return self


## A flat drawing that stands in the model and always faces the viewer, for
## what solids can't show: people, and small things with a shape of their own.
class Figure:
	## The middle of its lowest row.
	var at: Vector3
	var front: PackedStringArray
	var back: PackedStringArray
	var letters: Dictionary[String, Color]
	var glows := false
	var outlined := true

	func glow() -> Figure:
		glows = true
		return self

	## Leaves out the dark line around it, for what is part of something else.
	func bare() -> Figure:
		outlined = false
		return self


## A finished picture. `offset` is where its top-left pixel goes, in units
## relative to the centre of the model's first cell.
class Picture:
	var image: Image
	var texture: Texture2D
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


func _init(ground: Vector2) -> void:
	size = ground


## For a model still written for 32×16 tiles: each of its units is two pixels.
static func small(ground: Vector2) -> SolidModel:
	var model := SolidModel.new(ground * 2.0)
	model._unit = 2.0
	return model


func box(at: Vector3, extent: Vector3, color: Color) -> Solid:
	var solid := Solid.new(_unit)
	solid.low = at * _unit
	solid.high = (at + extent) * _unit
	solid.color = color
	_solids.append(solid)
	return solid


func ball(center: Vector3, radius: Vector3, color: Color) -> Solid:
	var solid := box(center - radius, radius * 2.0, color)
	solid.rounded = true
	return solid


## A drawing with a colour for each letter; other letters are empty. Drawn
## looking to the right. `back` is how it looks from behind, if that differs.
func figure(at: Vector3, front: Array, letters: Dictionary[String, Color], back := front) -> Figure:
	var drawing := Figure.new()
	drawing.at = at * _unit
	drawing.front = PackedStringArray(front)
	drawing.back = PackedStringArray(back)
	drawing.letters = letters
	_figures.append(drawing)
	return drawing


## A pitched roof with its ridge along x.
func gable(at: Vector3, extent: Vector3, color: Color) -> Solid:
	var slope := extent.z / (extent.y / 2.0)
	var solid := box(at, extent, color)
	solid.cut(Vector3(0, slope, 1), at.z + slope * (at.y + extent.y))
	return solid.cut(Vector3(0, -slope, 1), at.z - slope * at.y)


## A sheet sloping down toward the front, from `back_z` to `front_z`.
func awning(at: Vector2, extent: Vector2, back_z: float, front_z: float, color: Color) -> Solid:
	const THICKNESS := 2.0
	var slope := (back_z - front_z) / extent.y
	var solid := box(Vector3(at.x, at.y, front_z - THICKNESS),
			Vector3(extent.x, extent.y, back_z - front_z + THICKNESS), color)
	var top := back_z + slope * at.y
	solid.cut(Vector3(0, slope, 1), top)
	return solid.cut(Vector3(0, -slope, -1), THICKNESS - top)


## Turns the front, which starts at the +y side, to a Facing.
func face(facing: int) -> SolidModel:
	for i in Facing.normalized(facing - Facing.DOWN_LEFT):
		_turn_clockwise()
	return self


func _turn_clockwise() -> void:
	for solid in _solids:
		var low := solid.low
		var high := solid.high
		solid.low = Vector3(size.y - high.y, low.x, low.z)
		solid.high = Vector3(size.y - low.y, high.x, high.z)
		for c in solid.cuts.size():
			var normal := solid.cuts[c].normal
			solid.cuts[c] = Plane(Vector3(-normal.y, normal.x, normal.z),
					solid.cuts[c].d - normal.y * size.y)
		for band in solid.bands:
			if band.axis < 2:
				band.axis = 1 - band.axis
		solid.drawn_on = Vector3(-solid.drawn_on.y, solid.drawn_on.x, 0)
	for drawing in _figures:
		drawing.at = Vector3(size.y - drawing.at.y, drawing.at.x, drawing.at.z)
	_turns = (_turns + 1) % 4
	vent = Vector3(size.y - vent.y, vent.x, vent.z)
	size = Vector2(size.y, size.x)


## Paints the model, with `margin` empty pixels around it.
func paint(margin := 0) -> Picture:
	var bounds := _bounds().grow(margin)
	var width := bounds.size.x
	var colors := PackedColorArray()
	colors.resize(width * bounds.size.y)
	colors.fill(Color.TRANSPARENT)
	var depths := PackedFloat32Array()
	depths.resize(colors.size())
	depths.fill(-INF)
	for solid in _solids:
		_paint_solid(solid, bounds, colors, depths)
	for drawing in _figures:
		_paint_figure(drawing, bounds, colors, depths)
	# Bytes rather than set_pixel, as this runs for every picture at the start.
	var bytes := PackedByteArray()
	bytes.resize(colors.size() * 4)
	for i in colors.size():
		var color := colors[i]
		if color.a == 0.0:
			if _touches_solid(i, width, colors):
				color = OUTLINE
			else:
				continue
		bytes.encode_u32(i * 4, color.to_abgr32())
	var image := Image.create_from_data(width, bounds.size.y, false, Image.FORMAT_RGBA8, bytes)
	var picture := Picture.new(image, Vector2(bounds.position) - Vector2(0, CELL / 2.0))
	picture.vent = Vector2(vent.x - vent.y, (vent.x + vent.y) / 2.0 - vent.z - CELL / 2.0)
	return picture


func _bounds() -> Rect2i:
	var bounds := _solid_rect(_solids[0])
	for solid in _solids:
		bounds = bounds.merge(_solid_rect(solid))
	for drawing in _figures:
		bounds = bounds.merge(_figure_rect(drawing).grow(1))
	return bounds.grow(1)


func _solid_rect(solid: Solid) -> Rect2i:
	var a := solid.low
	var b := solid.high
	var top_left := Vector2i(Vector2(a.x - b.y, (a.x + a.y) / 2.0 - b.z).floor())
	var bottom_right := Vector2i(Vector2(b.x - a.y, (b.x + b.y) / 2.0 - a.z).ceil())
	return Rect2i(top_left, bottom_right - top_left)


func _figure_rect(drawing: Figure) -> Rect2i:
	var foot := Vector2i(Vector2(drawing.at.x - drawing.at.y, (drawing.at.x + drawing.at.y) / 2.0 - drawing.at.z).round())
	var extent := Vector2i(drawing.front[0].length(), drawing.front.size())
	return Rect2i(foot - Vector2i(extent.x / 2, extent.y), extent)


func _paint_figure(drawing: Figure, bounds: Rect2i, colors: PackedColorArray, depths: PackedFloat32Array) -> void:
	var rect := _figure_rect(drawing)
	var facing := Facing.normalized(Facing.DOWN_LEFT + _turns)
	var is_seen_from_front := facing == Facing.DOWN_LEFT or facing == Facing.DOWN_RIGHT
	var is_flipped := facing == Facing.DOWN_LEFT or facing == Facing.UP_LEFT
	var rows := drawing.front if is_seen_from_front else drawing.back
	var inks: Dictionary[String, Color] = {}
	for letter in drawing.letters:
		# As light as visitors are, to stand out from what is around them.
		var color := drawing.letters[letter] * (Color.WHITE if drawing.glows else DUSK.lightened(0.45))
		inks[letter] = Color(color, GLOW_ALPHA if drawing.glows else 1.0)
	var is_drawn := func(column: int, row: int) -> bool:
		return Rect2i(Vector2i.ZERO, rect.size).has_point(Vector2i(column, row)) and inks.has(rows[row][column])
	for row in range(-1, rect.size.y + 1):
		# It stands upright across the line of sight: see _paint_solid.
		var depth := (drawing.at.x + drawing.at.y - 1.0) / 2.0 - (rect.position.y + row)
		for column in range(-1, rect.size.x + 1):
			var color := OUTLINE
			if is_drawn.call(column, row):
				color = inks[rows[row][column]]
			elif not drawing.outlined or not (is_drawn.call(column - 1, row) or is_drawn.call(column + 1, row)
					or is_drawn.call(column, row - 1) or is_drawn.call(column, row + 1)):
				continue
			var x := rect.position.x + (rect.size.x - 1 - column if is_flipped else column)
			var i := (rect.position.y + row - bounds.position.y) * bounds.size.x + x - bounds.position.x
			if depth > depths[i]:
				depths[i] = depth
				colors[i] = color


## Everything on the line (x0 + t, y0 + t, t) lands on the same pixel, and a
## larger t is nearer the viewer. So each solid shows where the line leaves it.
func _paint_solid(solid: Solid, bounds: Rect2i, colors: PackedColorArray, depths: PackedFloat32Array) -> void:
	var rect := _solid_rect(solid)
	var low := solid.low
	var high := solid.high
	var normals: Array[Vector3] = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)]
	for plane in solid.cuts:
		normals.append(plane.normal)
	# Flat sides have one shade for each colour, so it is worked out only once.
	var shades: Array[PackedColorArray] = [_shades(solid, solid.color, normals)]
	for band in solid.bands:
		shades.append(_shades(solid, band.color, normals))
	var is_plain := solid.bands.is_empty() and solid.rows.is_empty()
	var side := normals.find(solid.drawn_on) if not solid.rows.is_empty() else -1
	var inks: Dictionary[String, Color] = {}
	for letter in solid.letters:
		inks[letter] = _shade(solid, solid.letters[letter], solid.drawn_on)
	for py in range(rect.position.y, rect.end.y):
		# Where the line at least meets the box, worked out from the conditions below.
		var v := py + 0.5
		var left := maxf(maxf(low.x - v - high.z, (low.x - high.y) / 2.0), low.z + v - high.y)
		var right := minf(minf(high.x - v - low.z, (high.x - low.y) / 2.0), high.z + v - low.y)
		var start := maxi(rect.position.x, ceili(left * 2.0 - 0.5))
		var i := (py - bounds.position.y) * bounds.size.x + start - bounds.position.x - 1
		for px in range(start, mini(rect.end.x, floori(right * 2.0 - 0.5) + 1)):
			i += 1
			var x0 := py + 0.5 + (px + 0.5) / 2.0
			var y0 := py + 0.5 - (px + 0.5) / 2.0
			var enter := maxf(maxf(low.x - x0, low.y - y0), low.z)
			var leave := high.z
			var face := 0
			if high.x - x0 < leave:
				leave = high.x - x0
				face = 1
			if high.y - y0 < leave:
				leave = high.y - y0
				face = 2
			if leave <= enter or leave <= depths[i]:
				continue
			for c in solid.cuts.size():
				var plane := solid.cuts[c]
				var along := plane.normal.x + plane.normal.y + plane.normal.z
				var room := plane.d - plane.normal.x * x0 - plane.normal.y * y0
				if along > 0.0:
					if room / along < leave:
						leave = room / along
						face = 3 + c
				elif along < 0.0:
					enter = maxf(enter, room / along)
				elif room < 0.0:
					leave = -INF
			var normal := Vector3.ZERO
			if solid.rounded:
				var radius := (high - low) / 2.0
				var from := (Vector3(x0, y0, 0) - (low + high) / 2.0) / radius
				var step := Vector3.ONE / radius
				var a := step.dot(step)
				var b := from.dot(step)
				var inside := b * b - a * (from.dot(from) - 1.0)
				if inside < 0.0:
					continue
				leave = (sqrt(inside) - b) / a
				enter = -INF
				normal = (from + step * leave) / radius
			if leave <= enter or leave <= depths[i]:
				continue
			var color := shades[0][face]
			if not is_plain or solid.rounded:
				var point := Vector3(x0 + leave, y0 + leave, leave)
				var layer := 0
				for b in solid.bands.size():
					var band := solid.bands[b]
					if fposmod(point[band.axis] - low[band.axis], band.every) >= band.from:
						layer = b + 1
				if solid.rounded:
					color = _shade(solid, solid.bands[layer - 1].color if layer > 0 else solid.color, normal)
				else:
					color = shades[layer][face]
				if face == side:
					var letter := _letter_at(solid, point)
					if letter == HOLE:
						continue
					color = inks.get(letter, color)
			depths[i] = leave
			colors[i] = color


## The letter of a solid's drawing at a point of the side it is on. Both sides
## that can be seen read from left to right on screen.
func _letter_at(solid: Solid, point: Vector3) -> String:
	var column := floori(solid.high.y - point.y if solid.drawn_on.x > 0.5 else point.x - solid.low.x)
	var row := floori(solid.high.z - point.z)
	if solid.repeats:
		row = posmod(row, solid.rows.size())
		column = posmod(column, solid.rows[row].length())
	elif row < 0 or row >= solid.rows.size() or column < 0 or column >= solid.rows[row].length():
		return ""
	return solid.rows[row][column]


func _shades(solid: Solid, color: Color, normals: Array[Vector3]) -> PackedColorArray:
	var shades := PackedColorArray()
	for normal in normals:
		shades.append(_shade(solid, color, normal))
	return shades


func _shade(solid: Solid, color: Color, normal: Vector3) -> Color:
	var n := normal.normalized()
	# The last light comes from above and the left.
	var light := 0.70 + 0.30 * n.z + 0.10 * n.y - 0.12 * n.x
	if solid.glows:
		return Color(color.darkened(clampf((1.0 - light) * 0.4, 0.0, 1.0)), GLOW_ALPHA)
	var lit := (color * light * DUSK).clamp()
	lit.a = 1.0
	return lit


func _touches_solid(i: int, width: int, colors: PackedColorArray) -> bool:
	var column := i % width
	return (column > 0 and colors[i - 1].a > 0.0) \
			or (column < width - 1 and colors[i + 1].a > 0.0) \
			or (i >= width and colors[i - width].a > 0.0) \
			or (i + width < colors.size() and colors[i + width].a > 0.0)
