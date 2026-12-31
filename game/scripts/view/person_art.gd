class_name PersonArt
extends RefCounted
## Placeholder pictures of one visitor, put together from a build, hair and
## clothes that the seed decides. Drawn facing right; flip them to face left.

enum Pose { STAND, STEP_LEFT, STEP_RIGHT, SIT }
enum Outfit { SHIRT, SUIT, SKIRT, YUKATA }
enum Hair { SHORT, BOB, BUN, HAT }

const SKIN: Array[Color] = [Color("f3cfa8"), Color("e8bd94"), Color("d9a87e")]
const HAIR: Array[Color] = [Color("2b2530"), Color("3a2c2c"), Color("4a3a34")]
const GREY_HAIR := Color("9a96a0")
const TOPS: Array[Color] = [Color("f0ead8"), Color("d8604a"), Color("7fb0d0"), Color("e0b04a"), Color("8fae6a"), Color("e39aa8"), Color("b8a0d0")]
const BOTTOMS: Array[Color] = [Color("4a5578"), Color("75614e"), Color("8a8578"), Color("a0504a"), Color("5a7a6a")]
const SUITS: Array[Color] = [Color("5a607a"), Color("6e6258"), Color("6a6a72")]
const YUKATA: Array[Color] = [Color("5570b0"), Color("f0ead8"), Color("d8788a"), Color("6aa0a0"), Color("8a68a8")]
const SASHES: Array[Color] = [Color("e0b04a"), Color("c8402f"), Color("f2e3c2"), Color("3f4a78")]
const HATS: Array[Color] = [Color("8a7a62"), Color("d8c89a"), Color("66687a")]

# H hair, S skin, E eye, W hat, C top, c sleeve, I shirt front, O sash or tie,
# T bottom, B shoes. The first list shows the face, the second the back.
const HEADS: Dictionary[Hair, Array] = {
	Hair.SHORT: [
		["..HHH..", ".HHHHH.", ".HHSSS.", ".HSSES.", "..SSS.."],
		["..HHH..", ".HHHHH.", ".HHHHH.", ".HHHHS.", "..SSS.."]],
	Hair.BOB: [
		["..HHH..", ".HHHHH.", ".HHSSS.", ".HHSES.", ".HHSS.."],
		["..HHH..", ".HHHHH.", ".HHHHH.", ".HHHHH.", ".HHHH.."]],
	Hair.BUN: [
		[".HH....", ".HHHH..", ".HHHHH.", ".HHSSS.", "..SSES.", "..SSS.."],
		["..HH...", "..HHH..", ".HHHHH.", ".HHHHH.", ".HHHHS.", "..SSS.."]],
	Hair.HAT: [
		["..WWW..", ".WWWWW.", "WWWWWWW", ".HSSES.", "..SSS.."],
		["..WWW..", ".WWWWW.", "WWWWWWW", ".HHHHS.", "..SSS.."]],
}
const BODIES: Dictionary[Outfit, Array] = {
	Outfit.SHIRT: [
		["..CCC..", ".cCCCc.", ".cCCCc.", ".cCCCc.", ".SCCCS."],
		["..CCC..", ".cCCCc.", ".cCCCc.", ".cCCCc.", ".SCCCS."]],
	Outfit.SUIT: [
		["..CII..", ".cCOIc.", ".cCOCc.", ".cCCCc.", ".SCCCS."],
		["..CCC..", ".cCCCc.", ".cCCCc.", ".cCCCc.", ".SCCCS."]],
	Outfit.SKIRT: [
		["..CSC..", ".cCCCc.", ".cCCCc.", ".SCCCS.", "..TTT.."],
		["..CCC..", ".cCCCc.", ".cCCCc.", ".SCCCS.", "..TTT.."]],
	Outfit.YUKATA: [
		["..CIC..", ".cCCCc.", ".cOOOc.", ".cOOOc.", ".SCCCS."],
		["..CCC..", ".cCCCc.", ".cOOOc.", ".cOOOc.", ".SCCCS."]],
}
const TROUSERS := [
	["..TTT..", "..T.T..", "..T.T..", "..T.T..", "..B.B.."],
	["..TTT..", "..TTT..", ".TT.T..", ".T..B..", ".B....."],
	["..TTT..", "..TTT..", "..T.TT.", "..B..T.", ".....B."],
	["..TTTT.", "..TTTT.", "....TT.", "....BB."],
]
const LEGS: Dictionary[Outfit, Array] = {
	Outfit.SHIRT: TROUSERS,
	Outfit.SUIT: TROUSERS,
	Outfit.SKIRT: [
		[".TTTTT.", ".TTTTT.", "..S.S..", "..S.S..", "..B.B.."],
		[".TTTTT.", ".TTTTT.", "..S.S..", ".S..B..", ".B....."],
		[".TTTTT.", ".TTTTT.", "..S.S..", "..B..S.", ".....B."],
		["..TTTT.", "..TTTT.", "....SS.", "....BB."],
	],
	Outfit.YUKATA: [
		["..CCC..", "..CcC..", "..CcC..", "..CcC..", "..B.B.."],
		["..CCC..", "..CcC..", ".CCcC..", ".CCcC..", ".B..B.."],
		["..CCC..", "..CcC..", "..CcCC.", "..CcCC.", "..B..B."],
		["..CCCC.", "..CCCC.", "....CC.", "....BB."],
	],
}
## From the left of a picture to the middle of the person.
const MIDDLE := 4

var outfit: Outfit
var hair: Hair
var is_child: bool

var _colors: Dictionary[String, Color] = {}
var _pictures: Dictionary[int, Texture2D] = {}


func _init(random_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	outfit = rng.randi_range(0, Outfit.size() - 1) as Outfit
	is_child = outfit != Outfit.SUIT and rng.randf() < 0.25
	match outfit:
		Outfit.SHIRT:
			hair = _one_of(rng, [Hair.SHORT, Hair.SHORT, Hair.HAT])
		Outfit.SUIT:
			hair = _one_of(rng, [Hair.SHORT, Hair.HAT])
		Outfit.SKIRT:
			hair = _one_of(rng, [Hair.BOB, Hair.BOB, Hair.BUN])
		Outfit.YUKATA:
			hair = _one_of(rng, [Hair.SHORT, Hair.BOB, Hair.BUN, Hair.BUN])
	var is_old := not is_child and rng.randf() < 0.15
	_color("H", GREY_HAIR if is_old else _one_of(rng, HAIR))
	_color("S", _one_of(rng, SKIN))
	_color("E", Color("4a3038"))
	_color("W", _one_of(rng, HATS))
	_color("I", ItemArt.CREAM)
	_color("O", _one_of(rng, SASHES))
	_color("B", Color("55443c"))
	var top: Color = _one_of(rng, {Outfit.SUIT: SUITS, Outfit.YUKATA: YUKATA}.get(outfit, TOPS))
	_color("C", top)
	_color("c", top.darkened(0.18))
	_color("T", top if outfit == Outfit.SUIT else _one_of(rng, BOTTOMS))


## The person from the front or the back. Their feet are on the last row but one.
func picture(pose: Pose, from_front: bool) -> Texture2D:
	var key := pose * 2 + int(from_front)
	if not _pictures.has(key):
		_pictures[key] = PixelArt.paint(_rows(pose, 0 if from_front else 1), _colors)
	return _pictures[key]


func _rows(pose: Pose, side: int) -> PackedStringArray:
	var body: Array = BODIES[outfit][side]
	var legs: Array = LEGS[outfit][pose]
	if is_child:
		body = [body[0], body[2], body[4]]
		legs = [legs[0], legs[-2], legs[-1]]
	return PackedStringArray(HEADS[hair][side] + body + legs)


func _color(letter: String, color: Color) -> void:
	# Not as dark as the stalls, or a crowd at dusk would be hard to follow.
	var lit := color * SolidModel.DUSK.lightened(0.45)
	lit.a = 1.0
	_colors[letter] = lit


static func _one_of(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]
