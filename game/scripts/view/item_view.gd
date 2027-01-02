class_name ItemView
extends Node2D
## Draws one item from its id, cell and facing, or a preview of it.
## Belongs in a LotView, which puts nearer things in front.

enum Preview { NONE, FITS, BLOCKED }
## How a placed item stands out. LIFTED is where one being moved came from.
enum Highlight { NONE, HOVERED, SELECTED, LIFTED }

const FITS_COLOR := Color("6dffb0")
const BLOCKED_COLOR := Color("ff4a4a")
const SELECTED_COLOR := Color("fff0a0")
## The arrow on the ground that shows which side is the front: half its outline, as
## cells out from the front edge and aside from the middle. Long enough to be seen
## over the counter of a stall from behind.
const ARROW: Array[Vector2] = [Vector2(0.25, 0.12), Vector2(0.9, 0.12), Vector2(0.9, 0.34), Vector2(1.45, 0.0)]
## For a bench, which is lower and may have little room in front.
const SHORT_ARROW: Array[Vector2] = [Vector2(0.15, 0.09), Vector2(0.45, 0.09), Vector2(0.45, 0.26), Vector2(0.85, 0.0)]
const ARROW_RIM := Color(0.1, 0.07, 0.15)
## Recolours the outermost solid pixels. The edge of the picture counts as empty.
const OUTLINE_SHADER := "
uniform vec4 line : source_color;
uniform bool flat_light = false;
varying float detail;
// A macro, because TEXTURE can't be passed to a function.
#define SOLID(uv) (all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0))) && textureLod(TEXTURE, uv, 0.0).a > 0.99)
varying vec2 spot;
void vertex() {
	spot = on_map(vec2((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x, MODEL_MATRIX[3].y));
	detail = pixels_to_unit(MODEL_MATRIX);
}
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE;
	vec2 across = vec2(p.x, 0.0);
	vec2 down = vec2(0.0, p.y);
	bool inner = SOLID(UV + across) && SOLID(UV - across) && SOLID(UV + down) && SOLID(UV - down);
	if (detail > 1.5) { // As thick as around what has half the detail.
		inner = inner && SOLID(UV + across * 2.0) && SOLID(UV - across * 2.0) && SOLID(UV + down * 2.0) && SOLID(UV - down * 2.0);
	}
	vec4 texel = texture(TEXTURE, UV);
	vec3 lit = texel.rgb;
	if (!glows(texel.a)) {
		lit = flat_light ? in_light(lit, spot) : in_light_from(lit, spot, side(texture(NORMAL_TEXTURE, UV).rg, 1.0));
	}
	COLOR = SOLID(UV) && !inner ? line : vec4(lit, texel.a);
}"
## What the stalls that cook give off.
const SMOKE: Dictionary[StringName, Color] = {
	&"yakitori": Color(0.74, 0.72, 0.78, 0.7), &"ramen": Color(0.95, 0.95, 1.0, 0.75),
	&"taiyaki": Color(0.92, 0.88, 0.84, 0.5),
}
const PREVIEW_SHADER := "
shader_type canvas_item;
uniform vec4 tint : source_color;
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(mix(texel.rgb, tint.rgb, 0.4), texel.a * 0.75);
}"

var type: ItemType
var cell: Vector2i
var facing: int
var preview := Preview.NONE
## Whether to use the pictures for small windows. Show the item again to apply it.
var small := false
var highlight := Highlight.NONE:
	set(value):
		if value != highlight:
			highlight = value
			_apply_highlight()
## Shows who is behind a placed stall. Null for anything else.
var hidden_people: HiddenPeople
## Rises from a placed stall that cooks. Null for anything else.
var smoke: Smoke
## The air around the paper of a placed lantern. Null for anything else.
var glow: Sprite2D

static var _shader: Shader
static var _adding: CanvasItemMaterial
var _art: SolidModel.Picture
var _picture := Sprite2D.new()
var _marks := Node2D.new()
var _arrow := Sprite2D.new()


func _init() -> void:
	_picture.centered = false
	add_child(_picture)
	add_child(_marks)
	_marks.draw.connect(_draw_marks)
	_arrow.centered = false
	_arrow.z_as_relative = false
	_arrow.z_index = 1
	add_child(_arrow)


## Shows an item from the Catalogue. `at` is the smallest x and y it covers,
## as in MarketLayout. Call again to move, turn or re-tint it, but add a new
## view to swap a path for something that stands: they live in different layers.
func show_item(id: StringName, at: Vector2i, new_facing := 0, new_preview := Preview.NONE) -> void:
	var stays := cell == at and facing == Facing.normalized(new_facing)
	type = Catalogue.find(id)
	cell = at
	facing = Facing.normalized(new_facing)
	preview = new_preview
	var cells := type.cells(cell, facing)
	# The parent sorts by y, so the tie-break goes into the position and is
	# taken out again below to keep the picture on whole pixels.
	position = Vector2(_middle(cells).x, sort_y(cells))
	_art = GroundArt.path(cell, small) if id == &"path" else ItemArt.picture(id, facing, small)
	var corner := picture_rect().position - position
	_picture.texture = _art.sided if _art.sided != null else _art.texture
	_picture.scale = Vector2.ONE / _art.detail
	# In the picture's own pixels, as the scale applies to it too.
	_picture.offset = corner * _art.detail
	if type.is_stall() and preview == Preview.NONE:
		if hidden_people == null:
			hidden_people = HiddenPeople.new()
			_picture.add_sibling(hidden_people)
		hidden_people.set_cover(_art.texture, Rect2(corner, _art.size()))
	if SMOKE.has(id) and preview == Preview.NONE:
		if smoke == null:
			smoke = Smoke.new()
			smoke.material = EveningLight.airy()
			add_child(smoke)
		if not stays:
			smoke.clear()
		smoke.color = SMOKE[id]
		smoke.from = IsoGrid.cell_to_screen(cell) - position + _art.vent
	if type.kind == ItemType.Kind.LIGHT and preview == Preview.NONE:
		if glow == null:
			glow = Sprite2D.new()
			glow.texture = ItemArt.glow()
			glow.material = _adding_material()
			add_child(glow)
		glow.position = ItemArt.LANTERN_PAPER
	_apply_highlight()
	# What's in the way would otherwise hide the preview just when it matters.
	z_index = 1 if preview != Preview.NONE else 0
	queue_redraw()


## Where the picture is, in the parent's coordinates.
func picture_rect() -> Rect2:
	return Rect2(IsoGrid.cell_to_screen(cell) + _art.offset, _art.size())


## Whether a point, in the parent's coordinates, is on a solid part of the
## picture.
func covers(point: Vector2) -> bool:
	return _art.is_solid(point - picture_rect().position)


func _apply_highlight() -> void:
	if preview != Preview.NONE:
		_picture.material = _preview_material()
	elif highlight == Highlight.SELECTED:
		_picture.material = _outline_material(type.is_ground())
	elif type.is_ground():
		_picture.material = EveningLight.lying()
	else:
		_picture.material = EveningLight.swaying() if type.kind == ItemType.Kind.LIGHT or type.shows_off > 0.0 else EveningLight.standing()
	_picture.modulate = Color.WHITE
	if highlight == Highlight.HOVERED:
		_picture.modulate = Color(1.3, 1.3, 1.3)
	elif highlight == Highlight.LIFTED:
		_picture.modulate = Color(1, 1, 1, 0.35)
	if glow != null:
		glow.visible = highlight != Highlight.LIFTED
	if smoke != null:
		smoke.visible = highlight != Highlight.LIFTED
	_marks.queue_redraw()
	_show_arrow()
	queue_redraw()


## Where an item sorts among things ordered by y: larger is nearer the viewer.
##
## The middle of the footprint is almost enough. Two stalls lying the same way
## in neighbouring rows, one cell apart, have middles at the same height while
## one covers the other, so the row settles it. A person sorts correctly among
## items by the y of where they stand.
static func sort_y(cells: Array[Vector2i]) -> float:
	var row := 0
	if cells.size() > 1:
		row = cells[0].y if cells[1].x > cells[0].x else cells[0].x
	return _middle(cells).y + row / 64.0


static func _middle(cells: Array[Vector2i]) -> Vector2:
	return (IsoGrid.cell_to_screen(cells[0]) + IsoGrid.cell_to_screen(cells[-1])) / 2.0


func _draw() -> void:
	if preview != Preview.NONE:
		_draw_on_cells(self, GroundArt.wash(_preview_color()))
	# On the ground, so that from behind the stall covers what is beneath it.
	if shows_front():
		_draw_on_cells(self, GroundArt.front_edge(facing, Color.WHITE))


## Over whatever stands around, such as a lantern beside the stall, but not where
## the thing itself is: an arrow across its counter would look like a mistake.
func _show_arrow() -> void:
	_arrow.visible = shows_front()
	if not _arrow.visible:
		return
	var outline := front_arrow()
	var area := Rect2(outline[0], Vector2.ZERO)
	for corner in outline:
		area = area.expand(corner)
	var low := Vector2i(area.position.floor()) - Vector2i.ONE
	var image := Image.create_empty(ceili(area.size.x) + 3, ceili(area.size.y) + 3, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var at := Vector2(low + Vector2i(x, y)) + Vector2(0.5, 0.5)
			if not Geometry2D.is_point_in_polygon(at, outline) or covers(at + position):
				continue
			var is_rim := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(
					func(side: Vector2) -> bool: return not Geometry2D.is_point_in_polygon(at + side, outline))
			image.set_pixel(x, y, ARROW_RIM if is_rim else Color.WHITE)
	_arrow.texture = ImageTexture.create_from_image(image)
	_arrow.offset = low


func shows_front() -> bool:
	return type.has_front() and (preview != Preview.NONE or highlight == Highlight.SELECTED)


## Its outline, from where this stands.
func front_arrow() -> PackedVector2Array:
	var cells := type.cells(cell, facing)
	var ahead := Vector2(Facing.ahead(facing))
	var aside := Vector2(-ahead.y, ahead.x)
	var edge := (Vector2(cells[0]) + Vector2(cells[-1])) / 2.0 + ahead * 0.5
	var half := ARROW if type.is_stall() else SHORT_ARROW
	var outline := PackedVector2Array()
	for spot in half:
		outline.append(IsoGrid.point_to_screen(edge + ahead * spot.x + aside * spot.y) - position)
	for i in range(half.size() - 2, -1, -1):
		outline.append(IsoGrid.point_to_screen(edge + ahead * half[i].x - aside * half[i].y) - position)
	return outline


## Marks that go over the picture, which would hide too much of them.
func _draw_marks() -> void:
	# A cross, so that it doesn't take colour vision to see it won't fit.
	if preview == Preview.BLOCKED:
		_draw_on_cells(_marks, GroundArt.cross(BLOCKED_COLOR))


func _draw_on_cells(canvas: Node2D, tile: Texture2D) -> void:
	for covered in type.cells(cell, facing):
		canvas.draw_texture(tile, IsoGrid.cell_to_screen(covered) - position + GroundArt.OFFSET)


func _preview_color() -> Color:
	return FITS_COLOR if preview == Preview.FITS else BLOCKED_COLOR


func _preview_material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PREVIEW_SHADER
	var tinted := ShaderMaterial.new()
	tinted.shader = _shader
	tinted.set_shader_parameter("tint", _preview_color())
	return tinted


static func _adding_material() -> CanvasItemMaterial:
	if _adding == null:
		_adding = CanvasItemMaterial.new()
		_adding.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _adding


## The ground has no sides, and has to stay as bright as the cells beside it.
static func _outline_material(flat: bool) -> ShaderMaterial:
	var outline := EveningLight.material(&"flat outline" if flat else &"outline", OUTLINE_SHADER)
	outline.set_shader_parameter("flat_light", flat)
	outline.set_shader_parameter("line", SELECTED_COLOR)
	return outline
