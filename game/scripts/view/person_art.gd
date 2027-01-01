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

# H hair, h its shine, S skin, s skin in shade, k cheek, M mouth, E eye, W hat,
# w its band, v its shine, C top, c top in shade, P pattern, I collar or socks,
# O sash or tie, o sash in shade, T bottom, t bottom in shade, B shoes.
# The first list shows the face, the second the back.
const HEADS: Dictionary[Hair, Array] = {
	Hair.SHORT: [[
		"....HHHHHH....", "...HHhhHHHH...", "..HHhHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHSHSHS..",
		"..HHHSSSSSSS..", "..HsSSSESSES..", "...sSSSESSES..", "...sSSSSSSSk..", "....sSSSMMS...",
	], [
		"....HHHHHH....", "...HHhhHHHH...", "..HHhHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..",
		"..HHHHHHHHHH..", "..HHHHHHHHHS..", "...HHHHHHHSS..", "...sHHHHHHSS..", "....ssSSSSS...",
	]],
	Hair.BOB: [[
		"....HHHHHH....", "...HHhhHHHH...", "..HHhHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..",
		"..HHHSSSSSSH..", "..HHHSSESSES..", "..HHHSSESSES..", "..HHHkSSSSSk..", "..HHHsSSMMS...",
	], [
		"....HHHHHH....", "...HHhhHHHH...", "..HHhHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..",
		"..HHHHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..", "...HHHHHHHH...",
	]],
	Hair.BUN: [[
		"...HHH........", "..HhHHH.......", "..HHHHHO......", "...HHHHHHHH...", "..HHhhHHHHHH..",
		"..HHHHHHHHHH..", "..HHHHHSSHSS..", "...HHSSSSSSS..", "...HsSSESSES..", "...ssSSESSES..",
		"....kSSSSSSk..", "....sSSSMMS...",
	], [
		".....HHHH.....", "....HhHHHH....", "....HHHHHHO...", "...HHHHHHHH...", "..HHhhHHHHHH..",
		"..HHHHHHHHHH..", "..HHHHHHHHHH..", "..HHHHHHHHHH..", "...HHHHHHHHS..", "...HHHHHHHSS..",
		"....sHHHHSS...", "....ssSSSS....",
	]],
	Hair.HAT: [[
		"....WWWWWW....", "...WWvvWWWW...", "...WvWWWWWW...", "...wwwwwwww...", ".WWWWWWWWWWWW.",
		"..wwwwwwwwww..", "..HHSSSESSES..", "..HsSSSESSES..", "...sSSSSSSSk..", "....sSSSMMS...",
	], [
		"....WWWWWW....", "...WWvvWWWW...", "...WvWWWWWW...", "...wwwwwwww...", ".WWWWWWWWWWWW.",
		"..wwwwwwwwww..", "..HHHHHHHHHS..", "...HHHHHHHSS..", "...sHHHHHHSS..", "....ssSSSSS...",
	]],
}
const BODIES: Dictionary[Outfit, Array] = {
	Outfit.SHIRT: [[
		"......ss......", "....CCIICC....", "...CCCIICCC...", "..CCCCCcCCCC..", "..CcCCCcCCcC..",
		"..CcCCCcCCcC..", "..S.cCCcCC.S..", "..S.cCCcCC.S..", "..S.cCCcCC.S..", "..S.CCCcCC.S..",
	], [
		"......ss......", "....CCCCCC....", "...CCCCCCCC...", "..CCCCCCCCCC..", "..CcCCCCCCcC..",
		"..CcCCCCCCcC..", "..S.CCCCCc.S..", "..S.CCCCCc.S..", "..S.CCCCCc.S..", "..S.CCCCCC.S..",
	]],
	Outfit.SUIT: [[
		"......II......", "....CCIICC....", "...CCcIOIcC...", "..CCCcIOIcCC..", "..CcCCcOcCcC..",
		"..CcCCCcCCcC..", "..CcCCCcCCcC..", "..CcCCCcCCcC..", "..CcCCCcCCcC..", "..S.CCCcCC.S..",
	], [
		"......II......", "....CCCCCC....", "...CCCCCCCC...", "..CCCCCCCCCC..", "..CcCCCCCCcC..",
		"..CcCCCCCCcC..", "..CcCCCcCCcC..", "..CcCCCcCCcC..", "..CcCCCcCCcC..", "..S.CCCcCC.S..",
	]],
	Outfit.SKIRT: [[
		"......ss......", "....IISSII....", "...CCIIIICC...", "..CCCCCCCCCC..", "..CcCCCCCCcC..",
		"..CcCCCCCCcC..", "..S.cCCCCc.S..", "..S.cCCCCc.S..", "..S.OOOOOO.S..", "..S.TTTTTT.S..",
	], [
		"......ss......", "....CCCCCC....", "...CCCCCCCC...", "..CCCCCCCCCC..", "..CcCCCCCCcC..",
		"..CcCCCCCCcC..", "..S.cCCCCc.S..", "..S.cCCCCc.S..", "..S.OOOOOO.S..", "..S.TTTTTT.S..",
	]],
	Outfit.YUKATA: [[
		"......ss......", "....CISSIC....", "...CCCIICCC...", "..CPCCCICCPC..", "..CCCCCCICCC..",
		".CCcCPCCCcCCC.", ".CPcOOOOOOcPC.", ".CCcOOooOOcCC.", ".cCcOOOOOOcCc.", "..SSCCCcCCSS..",
	], [
		"......ss......", "....CIIIIC....", "...CCCCCCCC...", "..CPCCCCCCPC..", "..CCCCPCCCCC..",
		".CCcOOOOOOcCC.", ".CPcOoOOoOcPC.", ".CCcOOooOOcCC.", ".cCcOoOOoOcCc.", "..SSOCCcCOSS..",
	]],
}
# By Pose.
const TROUSERS := [
	[
		"....TTTTTT....", "....TTTTTT....", "....TTTtTT....", "....TTTtTT....", "....TTt.TT....",
		"....TTt.TT....", "....TTt.TT....", "....TTt.TT....", "....TTt.TT....", "....BBB.BBB...",
	],
	[
		"....TTTTTT....", "....TTTTTT....", "....TTTTTT....", "....TTtTTT....", "...TTt.TTT....",
		"...TTt..TTT...", "..TTt...TTT...", "..TTt...TTT...", "..tt....BBBB..", "..BBB.........",
	],
	[
		"....TTTTTT....", "....TTTTTT....", "....TTTTTT....", "....TTTTTT....", "....TTTtTT....",
		"....TTT.tTT...", "....TTT..tTT..", "....TTT..tTT..", "....BBBB..tt..", ".........BBB..",
	],
	[
		"....TTTTTTT...", "....TTTTTTTT..", "....TTTTTTTT..", "....ttttTTTT..", "........tTTT..",
		"........tTTT..", "........tTTT..", "........BBBB..",
	],
]
const LEGS: Dictionary[Outfit, Array] = {
	Outfit.SHIRT: TROUSERS,
	Outfit.SUIT: TROUSERS,
	Outfit.SKIRT: [
		[
			"....TTTTTT....", "...TTTTTTTT...", "...TTtTTtTT...", "...TTtTTtTT...", "...tttttttt...",
			"....SS..SS....", "....Ss..Ss....", "....Ss..Ss....", "....II..II....", "....BBB.BBB...",
		],
		[
			"....TTTTTT....", "...TTTTTTTT...", "...TTtTTtTT...", "...TTtTTtTT...", "...tttttttt...",
			"...Ss...SS....", "..Ss....SSS...", "..Ss.....SS...", "..II.....BBB..", "..BBB.........",
		],
		[
			"....TTTTTT....", "...TTTTTTTT...", "...TTtTTtTT...", "...TTtTTtTT...", "...tttttttt...",
			"....SS...Ss...", "....SS....Ss..", "....II....Ss..", "....BBB...II..", ".........BBB..",
		],
		[
			"....TTTTTTT...", "....TTTTTTTT..", "....TTTTTTTT..", "....tttttttt..", ".........sSS..",
			".........sSS..", ".........III..", ".........BBBB.",
		],
	],
	Outfit.YUKATA: [
		[
			"....CCCCCC....", "....CCCCcC....", "....CPCCcC....", "....CCCCcP....", "....CCCCcC....",
			"....CCPCcC....", "....CCCCcC....", "....PCCCcC....", "....SS..SS....", "...BBBB.BBBB..",
		],
		[
			"....CCCCCC....", "....CCCCcC....", "....CPCCcC....", "....CCCCcPC...", "...CCCCCcCC...",
			"...CCPCCcCC...", "...CCCCCcCC...", "...SS...SS....", "..BBB...SS....", ".......BBBB...",
		],
		[
			"....CCCCCC....", "....CCCCcC....", "....CPCCcC....", "....CCCCcPC...", "....CCCCcCC...",
			"....CCPCcCCC..", "....CCCCcCCC..", "....SS...SS...", "....SS...BBB..", "...BBBB.......",
		],
		[
			"....CCCCCCC...", "....CCPCCCCC..", "....CCCCCCPC..", "....ccccCCCC..", "........cCCC..",
			"........cCPC..", ".........SSS..", "........BBBBB.",
		],
	],
}
## The rows a child's shorter body has.
const CHILD_BODY: Array[int] = [0, 1, 3, 5, 7, 9]
## From the left of a picture to the middle of the person.
const MIDDLE := 8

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
	var hair_color: Color = GREY_HAIR if is_old else _one_of(rng, HAIR)
	_color("H", hair_color)
	_color("h", hair_color.lightened(0.18))
	var skin: Color = _one_of(rng, SKIN)
	_color("S", skin)
	_color("s", skin.darkened(0.2))
	_color("k", skin.lerp(Color("e8806a"), 0.4))
	_color("M", skin.lerp(Color("a03a3a"), 0.6))
	_color("E", Color("33212c"))
	var hat: Color = _one_of(rng, HATS)
	_color("W", hat)
	_color("w", hat.darkened(0.35))
	_color("v", hat.lightened(0.2))
	_color("I", ItemArt.CREAM)
	var sash: Color = _one_of(rng, SASHES)
	_color("O", sash)
	_color("o", sash.darkened(0.25))
	_color("B", Color("55443c"))
	var top: Color = _one_of(rng, {Outfit.SUIT: SUITS, Outfit.YUKATA: YUKATA}.get(outfit, TOPS))
	_color("C", top)
	_color("c", top.darkened(0.22))
	_color("P", top.lerp(ItemArt.CREAM if top.get_luminance() < 0.6 else ItemArt.NAVY, 0.7))
	var bottom: Color = top if outfit == Outfit.SUIT else _one_of(rng, BOTTOMS)
	_color("T", bottom)
	_color("t", bottom.darkened(0.25))


## The person from the front or the back. Their shoes are on the last row but one.
func picture(pose: Pose, from_front: bool) -> Texture2D:
	return picture_looking(pose, from_front, from_front, false)


## The same with the head turned: showing the face or the back of it, and to the
## other side than the body if `head_flipped`.
func picture_looking(pose: Pose, from_front: bool, face_shows: bool, head_flipped: bool) -> Texture2D:
	var key := pose * 8 + int(from_front) * 4 + int(face_shows) * 2 + int(head_flipped)
	if not _pictures.has(key):
		var rows := _rows(pose, 0 if from_front else 1)
		var head: Array = HEADS[hair][0 if face_shows else 1]
		for i in head.size():
			rows[i] = (head[i] as String).reverse() if head_flipped else head[i]
		_pictures[key] = PixelArt.paint(rows, _colors)
	return _pictures[key]


func _rows(pose: Pose, side: int) -> PackedStringArray:
	var body: Array = BODIES[outfit][side]
	var legs: Array = LEGS[outfit][pose]
	if is_child:
		body = CHILD_BODY.map(func(row: int) -> String: return body[row])
		legs = legs.slice(0, 2) + legs.slice(-4)
	return PackedStringArray(HEADS[hair][side] + body + legs)


func _color(letter: String, color: Color) -> void:
	# Not as dark as the stalls, or a crowd at dusk would be hard to follow.
	var lit := color * SolidModel.DUSK.lightened(0.45)
	lit.a = 1.0
	_colors[letter] = lit


static func _one_of(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]
