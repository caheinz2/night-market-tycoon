class_name PersonArt
extends RefCounted
## Turns a PersonLook into pictures: a body, and a head that goes on it and can turn.
##
## The pictures of everyone are in one file. They say which cloth a pixel is, how
## light and which way it faces, and each person has a row in a table with their own colours for that. So the
## whole crowd shares one texture and one material, and is drawn together.

enum Pose { STAND, STEP_LEFT, STEP_RIGHT, SIT }
## What the arm does that holds what they bought.
enum Arm { DOWN, HOLD, BITE }

const POSES: Dictionary[Pose, String] = {Pose.STAND: "stand", Pose.STEP_LEFT: "left", Pose.STEP_RIGHT: "right", Pose.SIT: "sit"}
const ARMS: Dictionary[Arm, String] = {Arm.DOWN: "down", Arm.HOLD: "hold", Arm.BITE: "bite"}
## How many people can have colours at once. Over twice the largest crowd, as rows are
## handed out in turn and never given back.
const ROWS := 512
## As `DUSK` and `LIGHT` in tools/art, for the colours chosen here.
const LIGHTENED := 0.45
const SHADER := "
uniform sampler2D colors : filter_nearest, repeat_disable;
varying vec2 spot;
varying flat int row;
varying float fade;
varying flat float mirrored;
void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	spot = on_map(vec2((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x, foot.y));
	// Whose colours to use comes as the red of the tint.
	row = int(COLOR.r * ROWS + 0.5);
	fade = COLOR.a;
	mirrored = COLOR.g > 0.5 ? -1.0 : 1.0;
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 color = texelFetch(colors, ivec2(int(texel.r * 255.0 + 0.5), row), 0).rgb;
	COLOR = vec4(in_light_from(color, spot, side(texel.gb, mirrored)), texel.a * fade);
}"


## A part of the picture that everyone is in, in its pixels.
class Piece:
	var region: Rect2
	## Where its top left goes, from the feet or from the middle of the head.
	var corner: Vector2
	## From the feet. Only for a body.
	var head: Vector2
	var hand: Vector2


	func _init(numbers: Array) -> void:
		region = Rect2(numbers[0], numbers[1], numbers[2], numbers[3])
		corner = Vector2(numbers[4], numbers[5])
		if numbers.size() > 6:
			head = Vector2(numbers[6], numbers[7])
			hand = Vector2(numbers[8], numbers[9])


	## Where its top left goes when it is mirrored or not.
	func corner_for(flipped: bool) -> Vector2:
		return Vector2(-corner.x - region.size.x, corner.y) if flipped else corner


static var _pieces: Dictionary[String, Piece] = {}
static var _textures: Dictionary[bool, Texture2D] = {}
static var _table: Image
static var _table_texture: ImageTexture
static var _table_changed := false
static var _next_row := 0

var look: PersonLook
var _row: int


func _init(random_seed: int) -> void:
	look = PersonLook.new(random_seed)
	_row = _next_row
	_fill_row(_next_row, look.colors)
	_next_row = (_next_row + 1) % ROWS


## Draw them with this as `self_modulate`: it says which row of colours is theirs, and
## whether the picture is mirrored, as its sides then are too.
func tint(mirrored: bool) -> Color:
	return Color(float(_row) / ROWS, 1.0 if mirrored else 0.0, 0)


func body(pose: Pose, arm: Arm, from_front: bool, small: bool) -> Piece:
	# Nobody eats while walking, and from behind it can't be seen.
	if arm == Arm.BITE and (not from_front or pose in [Pose.STEP_LEFT, Pose.STEP_RIGHT]):
		arm = Arm.HOLD
	return _piece("%s/%s/%s/%s" % [look.body, _side(from_front), POSES[pose], ARMS[arm]], small)


func head(face_shows: bool, small: bool) -> Piece:
	return _piece("%s/%s" % [look.head, _side(face_shows)], small)


## The picture everyone is in.
static func texture(small: bool) -> Texture2D:
	if not _textures.has(small):
		_textures[small] = ImageTexture.create_from_image(PaintedArt.image("people", small))
	return _textures[small]


static func material() -> ShaderMaterial:
	return EveningLight.material(&"people", SHADER.replace("ROWS", "%.1f" % ROWS))


## Hands the colours of whoever came to the graphics card. Once a frame is enough, however many.
static func show_colors() -> void:
	if not _table_changed:
		return
	_table_changed = false
	if _table_texture == null:
		_table_texture = ImageTexture.create_from_image(_table)
		material().set_shader_parameter("colors", _table_texture)
	else:
		_table_texture.update(_table)


## The steps of a colour from dark to light, as the painter mixes them in tools/art/painter.py.
static func tones(color: Color) -> Array[Color]:
	var row: Array[Color] = []
	var light := SolidModel.DUSK.lerp(Color.WHITE, LIGHTENED)
	@warning_ignore("integer_division")
	var middle := ArtPeople.TONES / 2
	for i in ArtPeople.TONES:
		var step := float(i - middle) / middle
		var mixed: Color
		if step < 0.0:
			mixed = (color * (1.0 + 0.68 * step)).lerp(Color(0.16, 0.10, 0.26), -step * 0.28)
		else:
			mixed = color.lerp(Color(1.0, 0.95, 0.80), step * 0.52)
		mixed *= light
		mixed.a = 1.0
		row.append(mixed)
	return row


static func _fill_row(row: int, colors: Dictionary[String, Color]) -> void:
	if _table == null:
		_table = Image.create_empty(ArtPeople.SLOTS.size() * ArtPeople.STEP, ROWS, false, Image.FORMAT_RGB8)
		for slot in ArtPeople.SLOTS.size():
			if ArtPeople.SLOTS[slot].is_valid_html_color():  # The same for everyone.
				var fixed := tones(Color(ArtPeople.SLOTS[slot]))
				for i in fixed.size():
					_table.fill_rect(Rect2i(slot * ArtPeople.STEP + i, 0, 1, ROWS), fixed[i])
	for use in colors:
		var at := ArtPeople.SLOTS.find(use) * ArtPeople.STEP
		var steps := tones(colors[use])
		for i in steps.size():
			_table.set_pixel(at + i, row, steps[i])
	_table_changed = true


static func _piece(name: String, small: bool) -> Piece:
	var key := name + ("/small" if small else "")
	if not _pieces.has(key):
		_pieces[key] = Piece.new((ArtPeople.SMALL if small else ArtPeople.FULL)[name])
	return _pieces[key]


static func _side(front: bool) -> String:
	return "front" if front else "back"
