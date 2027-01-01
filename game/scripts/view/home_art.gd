class_name HomeArt
extends RefCounted
## The houses around the lot: one wooden house drawn in full, and three plainer
## ones still to be redrawn.

const LIT := Color("ffcf73")
const UNLIT := Color("4c4a5e")
const STYLES := 4

const ROOFS: Array[Color] = [Color("59627d"), Color("6b5a55"), Color("4f6a72"), Color("7a5548")]
const WALLS: Array[Color] = [Color("c9b590"), Color("a5825d"), Color("b9b4a4"), Color("8f6f52")]

const BOARDS := Color("7d5c43")
const WOOD_FLOOR := Color("a07b55")
const PLASTER := Color("cdbf9f")
const INKS: Dictionary[String, Color] = {
	"k": Color("5b3b2c"), "l": Color("ffcf73"), "m": Color("fff0b8"), "d": Color("d99b4e"), "s": Color("8a6a4e"),
}
## Two sliding paper doors, in a dark frame.
const PAPER_DOORS: Array[String] = [
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"kllkllkllkllkkkllkllkllkllkkk",
	"kllkllkllkllkkkllkllkllkllkkk",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"kllkmmkmmkllkkkllkmmkllkllkkk",
	"kllkmmkmmkllkkkllkmmkllkllkkk",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"kllkmmkmmkllkkkllkmmkllkllkkk",
	"kllkmmkmmkllkkkllkmmkllkllkkk",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"kllkllkllkllkkkllkllkllkllkkk",
	"kllkllkllkllkkkllkllkllkllkkk",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"ksssssssssskkkkssssssssssskkk",
	"ksssssssssskkkkssssssssssskkk",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
]
## The front door: narrow bars with dim light behind them.
const LATTICE_DOOR: Array[String] = [
	"kkkkkkkkkkkkkkk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk",
	"kkkkkkkkkkkkkkk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk",
	"kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kdkdkdkkkdkdkdk", "kkkkkkkkkkkkkkk", "ksssssskssssssk",
	"ksssssskssssssk", "ksssssskssssssk", "kkkkkkkkkkkkkkk",
]
const SMALL_WINDOW: Array[String] = [
	"kkkkkkkkkkkkkk", "kllllkklllllkk", "kllllkklllllkk", "kkkkkkkkkkkkkk",
	"klmmlkkllmllkk", "klmmlkkllmllkk", "kkkkkkkkkkkkkk", "kllllkklllllkk", "kllllkklllllkk", "kkkkkkkkkkkkkk",
]

static var _pictures: Dictionary[int, Array] = {}


## One home of each style, 3×2 cells. Low, with tiled roofs and a few lit windows.
static func pictures(facing: int) -> Array[SolidModel.Picture]:
	if not _pictures.has(facing):
		_pictures[facing] = _paint(facing)
	return _pictures[facing]


static func _paint(facing: int) -> Array[SolidModel.Picture]:
	var homes: Array[SolidModel.Picture] = [_wooden_house().face(facing).paint()]
	for style in range(1, STYLES):
		homes.append(_plain_house(style).face(facing).paint())
	return homes


## Dark boards below and plaster above, paper doors onto a narrow veranda, a
## porch over the front door, and a television aerial: a proud household.
static func _wooden_house() -> SolidModel:
	var m := SolidModel.new(Vector2(96, 64))
	var tile := ROOFS[0]
	var timber := Color("553b2e")
	m.box(Vector3(6, 8, 0), Vector3(84, 47, 2), Color("8b8690"))
	m.box(Vector3(6, 8, 2), Vector3(84, 47, 18), BOARDS).lined(BOARDS.darkened(0.28), 2, 3).lined(timber, 0, 14).lined(timber, 1, 12)
	m.box(Vector3(6, 8, 20), Vector3(84, 47, 18), PLASTER).lined(timber, 0, 28, 2).lined(timber, 1, 24, 2)
	m.box(Vector3(5, 7, 20), Vector3(86, 49, 2), timber)
	# The side: a window with a rail.
	m.box(Vector3(90, 23, 9), Vector3(1, 14, 10), UNLIT).glow().drawn(SMALL_WINDOW, INKS, SolidModel.RIGHT)
	m.box(Vector3(91, 22, 8), Vector3(2, 16, 1), timber)
	# The front: paper doors and a veranda on the left, the door on the right.
	m.box(Vector3(12, 55, 4), Vector3(29, 1, 16), UNLIT).glow().drawn(PAPER_DOORS, INKS)
	m.box(Vector3(10, 55, 0), Vector3(34, 6, 4), WOOD_FLOOR).lined(WOOD_FLOOR.darkened(0.25), 1, 2).lined(WOOD_FLOOR.darkened(0.35), 0, 9)
	m.box(Vector3(19, 61, 0), Vector3(12, 4, 2), Color("85808a"))
	m.box(Vector3(56, 55, 1), Vector3(15, 1, 18), timber).glow().drawn(LATTICE_DOOR, INKS)
	m.box(Vector3(54, 56, 0), Vector3(19, 6, 1), Color("85808a"))
	m.box(Vector3(74, 55, 12), Vector3(2, 1, 5), Color("fff0b8")).glow()
	for x: float in [78, 84]:
		m.box(Vector3(x, 57, 0), Vector3(4, 4, 3), Color("a8583c"))
		m.ball(Vector3(x + 2, 59, 6), Vector3(3, 3, 4), Color("5d8a4c")).lined(Color("88ad5c"), 2, 3)
	_tiles(m.awning(Vector2(50, 55), Vector2(27, 9), 28, 23, tile))
	# The roof, with a raised ridge and round tiles along the eaves.
	_tiles(m.gable(Vector3(0, 0, 37), Vector3(96, 64, 24), tile))
	m.box(Vector3(0, 63, 36), Vector3(96, 1, 2), tile.lightened(0.18)).lined(tile.darkened(0.4), 0, 4)
	m.box(Vector3(-1, 30, 59), Vector3(98, 4, 4), tile.darkened(0.1)).lined(tile.darkened(0.35), 2, 2)
	for x: float in [-2, 95]:
		m.box(Vector3(x, 29, 57), Vector3(3, 6, 8), tile.lightened(0.1))
	_aerial(m, Vector3(22, 32, 63))
	return m


static func _tiles(roof: SolidModel.Solid) -> void:
	var tile := roof.color
	roof.lined(tile.darkened(0.16), 1, 5).lined(tile.lightened(0.13), 0, 4, 2).lined(tile.darkened(0.3), 0, 4)


static func _aerial(m: SolidModel, at: Vector3) -> void:
	var metal := Color("a9a7b8")
	m.box(at, Vector3(1, 1, 17), metal)
	m.box(at + Vector3(-6, 0, 15), Vector3(14, 1, 1), metal)
	for x: float in [-6, -2, 3, 7]:
		m.box(at + Vector3(x, -4, 15), Vector3(1, 9, 1), metal)


static func _plain_house(style: int) -> SolidModel:
	var m := SolidModel.small(Vector2(48, 32))
	m.box(Vector3(3, 4, 0), Vector3(42, 24, 14), WALLS[style]).striped(WALLS[style].darkened(0.08), 2, 3)
	m.gable(Vector3(0, 0, 14), Vector3(48, 32, 12), ROOFS[style]).striped(ROOFS[style].darkened(0.12), 0, 3)
	m.box(Vector3(8, 28, 4), Vector3(10, 0.5, 7), UNLIT if style == 1 else LIT).glow()
	m.box(Vector3(26, 28, 0), Vector3(8, 0.5, 11), Color("5a4436"))
	m.box(Vector3(45, 12, 5), Vector3(0.5, 8, 6), LIT if style % 2 == 1 else UNLIT).glow()
	return m
