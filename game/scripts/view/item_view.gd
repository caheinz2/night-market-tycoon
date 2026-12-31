class_name ItemView
extends Node2D
## Draws one item from its id, cell and facing, or a preview of it.
## Belongs in a LotView, which puts nearer things in front.

enum Preview { NONE, FITS, BLOCKED }

const FITS_COLOR := Color("6dffb0")
const BLOCKED_COLOR := Color("ff4a4a")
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

static var _shader: Shader
var _picture := Sprite2D.new()
var _marks := Node2D.new()


func _init() -> void:
	_picture.centered = false
	add_child(_picture)
	add_child(_marks)
	_marks.draw.connect(_draw_marks)


## Shows an item from the Catalogue. `at` is the smallest x and y it covers,
## as in MarketLayout. Call again to move, turn or re-tint it, but add a new
## view to swap a path for something that stands: they live in different layers.
func show_item(id: StringName, at: Vector2i, new_facing := 0, new_preview := Preview.NONE) -> void:
	type = Catalogue.find(id)
	cell = at
	facing = Facing.normalized(new_facing)
	preview = new_preview
	var cells := type.cells(cell, facing)
	# The parent sorts by y, so the tie-break goes into the position and is
	# taken out again below to keep the picture on whole pixels.
	position = Vector2(_middle(cells).x, sort_y(cells))
	var art := ItemArt.picture(id, facing)
	_picture.texture = art.texture
	_picture.position = IsoGrid.cell_to_screen(cell) - position + art.offset
	_picture.material = _preview_material() if preview != Preview.NONE else null
	# What's in the way would otherwise hide the preview just when it matters.
	z_index = 1 if preview != Preview.NONE else 0
	queue_redraw()
	_marks.queue_redraw()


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


## Marks that go over the picture, which would hide too much of them.
func _draw_marks() -> void:
	# A cross, so that it doesn't take colour vision to see it won't fit.
	if preview == Preview.BLOCKED:
		_draw_on_cells(_marks, GroundArt.cross(BLOCKED_COLOR))
	if preview != Preview.NONE and type.has_front():
		_draw_on_cells(_marks, GroundArt.front_edge(facing, Color.WHITE))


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
