class_name VendorArt
extends RefCounted
## The people who keep the stalls, for SolidModel.figure. As tall as visitors,
## and told apart from them by what they wear on their heads and by an apron.

# H hair, S skin, s skin in shade, k cheek, M mouth, E eye, W headgear, w its
# folds, C coat, c coat in shade, I collar, A apron, a its folds, T trousers, B shoes.
const BODY: Array[String] = [
	"......ss......", "....CCIICC....", "...CCcIIcCC...", "..CCCAAAACCC..", "..CcCAAAACcC..", "..CcCAAAACcC..",
	"..CcAAAAAAcC..", "..S.AAAAAA.S..", "..S.AAAAAA.S..", "....AaAAaA....", "....AaAAaA....", "....AaAAaA....",
	"....AaAAaA....", "....AAAAAA....", "....TTt.TT....", "....TTt.TT....", "....TTt.TT....", "....BBB.BBB...",
]
const BODY_BACK: Array[String] = [
	"......ss......", "....CCCCCC....", "...CCCCCCCC...", "..CCAcCCcACC..", "..CcCAccACcC..", "..CcCCAACCcC..",
	"..CcAAAAAAcC..", "..S.CAWWAC.S..", "..S.CcWWcC.S..", "....CcWCcC....", "....CCCCCC....", "....TTTTTT....",
	"....TTTtTT....", "....TTTtTT....", "....TTt.TT....", "....TTt.TT....", "....TTt.TT....", "....BBB.BBB...",
]
## A towel twisted into a band and tied at the back.
const BAND: Array[String] = [
	"....HHHHHH....", "...HHHHHHHH...", "..HHHHHHHHHH..", "..WWwWWwWWwW..", "..wWWwWWwWWw..", "..HHSSSSSSS...",
	"..HsSSSESSES..", "..HsSSSESSES..", "...sSSSSSSSk..", "....sSSMMS....",
]
const BAND_BACK: Array[String] = [
	"....HHHHHH....", "...HHHHHHHH...", "..HHHHHHHHHH..", ".WWWwWWwWWwW..", "WwwWWwWWwWWw..", ".WHHHHHHHHHH..",
	"W.HHHHHHHHHS..", "...HHHHHHHSS..", "...sHHHHHSS...", "....ssSSSS....",
]
## A cook's cap.
const CAP: Array[String] = [
	"...WWWWWWW....", "..WWWWWWWWW...", "..WWWWWWWWWW..", "..wwwwwwwwww..", "..WWWWWWWWWW..", "..HHSSSSSSS...",
	"..HsSSSESSES..", "..HsSSSESSES..", "...sSSSSSSSk..", "....sSSMMS....",
]
const CAP_BACK: Array[String] = [
	"...WWWWWWW....", "..WWWWWWWWW...", "..WWWWWWWWWW..", "..wwwwwwwwww..", "..WWWWWWWWWW..", "..HHHHHHHHHS..",
	"..HHHHHHHHHS..", "...HHHHHHHSS..", "...sHHHHHSS...", "....ssSSSS....",
]
## A cloth over the hair, tied in the neck.
const SCARF: Array[String] = [
	"....WWWWWW....", "...WWWWWWWW...", "..WWWWWWWWWW..", "..WWWWWWwwww..", "..WwwwwHHHHH..", "..HHHHSSSSSH..",
	"..HHHSSESSES..", "..HHHSSESSES..", "..HHHkSSSSSk..", "...HHsSMMS....",
]
const SCARF_BACK: Array[String] = [
	"....WWWWWW....", "...WWWWWWWW...", "..WWWWWWWWWW..", "..WWWWWWWWWW..", "..WWWWWWWWWW..", "..HwWWWWWWwH..",
	"..HHwWWWWwHH..", "..HHHwWWwHHH..", "..HHHHWwHHHH..", "...HHWHHWHH...",
]


## Adds someone to a model. `heads` are theirs from the front and the back.
static func add(model: SolidModel, at: Vector3, heads: Array, hair: Color, coat: Color, apron: Color, headgear: Color) -> void:
	var skin := Color("eec39a")
	var inks: Dictionary[String, Color] = {
		"H": hair, "S": skin, "s": skin.darkened(0.2), "k": skin.lerp(Color("e8806a"), 0.4), "M": Color("b85a4e"),
		"E": Color("33212c"), "W": headgear, "w": headgear.darkened(0.25), "C": coat, "c": coat.darkened(0.25),
		"I": Color("f2e3c2"), "A": apron, "a": apron.darkened(0.15), "T": Color("5a5668"), "t": Color("403d4d"),
		"B": Color("55443c"),
	}
	model.figure(at, heads[0] + BODY, inks, heads[1] + BODY_BACK)
