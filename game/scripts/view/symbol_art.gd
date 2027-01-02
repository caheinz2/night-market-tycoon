class_name SymbolArt
extends RefCounted
## Small pictures of how people react.

const COLORS: Dictionary[String, Color] = {
	"Y": Color("ffe070"), "y": Color("d99a3a"), "R": Color("ff5a4a"), "P": Color("ff8fb0"),
	"W": Color("fff6e0"), "w": Color("c98a55"),
	"B": Color("8fd8f0"), "b": Color("4a90c8"), "V": Color("9a7cf0"), "G": Color("7cc06a"),
	"I": Color("4a90c8"), "E": Color("1c1830"),
}
const SYMBOLS: Dictionary[CrowdEvent.Kind, Array] = {
	# An eye.
	CrowdEvent.Kind.NOTICED: ["..WWWWW..", ".WWIIIWW.", "WWWIEIWWW", ".WWIIIWW.", "..WWWWW.."],
	# A five yen coin, with its hole.
	CrowdEvent.Kind.BOUGHT: ["..YYY..", ".YYYYy.", "YYy.YYy", "YY...Yy", "YYy.YYy", ".YYYYy.", "..yyy.."],
	# A note.
	CrowdEvent.Kind.HEARD: ["...BBBB", "...BBBB", "...B..B", "...B..B", ".BBB.BB", "BBBBBBB", ".BB..BB"],
	# A flower.
	CrowdEvent.Kind.CHEERED: ["..VVV..", ".VVVVV.", "VVWWWVV", "VVWYWVV", "VVWWWVV", ".VVVVV.", "..VVV.."],
	# A drop.
	CrowdEvent.Kind.REFRESHED: ["...B...", "..BBB..", "..BBB..", ".BBBBB.", ".BWBBb.", ".BBBbb.", "..bbb.."],
	CrowdEvent.Kind.HAPPY: [".PP.PP.", "PWPPPPP", "PPPPPPP", ".PPPPP.", "..PPP..", "...P..."],
	# The bulging vein of comic-book anger.
	CrowdEvent.Kind.GAVE_UP: ["..R.R..", "..R.R..", "RRR.RRR", ".......", "RRR.RRR", "..R.R..", "..R.R.."],
	# A bench, crossed out.
	CrowdEvent.Kind.NO_SEAT: [".......RR", ".wwwwwRR.", ".wwwwRRw.", "....RR...", "wwwRRwwww", "wwRRwwwww", ".RR....w.", "RR.....w."],
}
## A bench, as in NO_SEAT but not crossed out.
const SEAT := ["wwwwwwwww", "wwwwwwwww", ".........", "wwwwwwwww", "wwwwwwwww", ".w.....w.", ".w.....w."]

static var _pictures: Dictionary[Variant, Texture2D] = {}


static func symbol(kind: CrowdEvent.Kind) -> Texture2D:
	return _picture(kind, SYMBOLS[kind])


## There is a seat near enough.
static func seat() -> Texture2D:
	return _picture(&"seat", SEAT)


static func _picture(key: Variant, rows: Array) -> Texture2D:
	if not _pictures.has(key):
		_pictures[key] = PixelArt.paint(PixelArt.enlarged(PackedStringArray(rows)), COLORS)
	return _pictures[key]
