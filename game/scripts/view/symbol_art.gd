class_name SymbolArt
extends RefCounted
## Small pictures of how people react, and of what they carry.

const COLORS: Dictionary[String, Color] = {
	"Y": Color("ffe070"), "y": Color("d99a3a"), "R": Color("ff5a4a"), "P": Color("ff8fb0"),
	"W": Color("fff6e0"), "w": Color("c98a55"), "b": Color("9a5a30"), "F": Color("ff8a3a"),
	"A": Color("b5e2f5"), "N": Color("e8d8a0"),
	"I": Color("4a90c8"), "E": Color("1c1830"),
}
const SYMBOLS: Dictionary[CrowdEvent.Kind, Array] = {
	# An eye.
	CrowdEvent.Kind.NOTICED: ["..WWWWW..", ".WWIIIWW.", "WWWIEIWWW", ".WWIIIWW.", "..WWWWW.."],
	# A five yen coin, with its hole.
	CrowdEvent.Kind.BOUGHT: ["..YYY..", ".YYYYy.", "YYy.YYy", "YY...Yy", "YYy.YYy", ".YYYYy.", "..yyy.."],
	CrowdEvent.Kind.HAPPY: [".PP.PP.", "PWPPPPP", "PPPPPPP", ".PPPPP.", "..PPP..", "...P..."],
	# The bulging vein of comic-book anger.
	CrowdEvent.Kind.GAVE_UP: ["..R.R..", "..R.R..", "RRR.RRR", ".......", "RRR.RRR", "..R.R..", "..R.R.."],
	# A bench, crossed out.
	CrowdEvent.Kind.NO_SEAT: [".......RR", ".wwwwwRR.", ".wwwwRRw.", "....RR...", "wwwRRwwww", "wwRRwwwww", ".RR....w.", "RR.....w."],
}
## A bench, as in NO_SEAT but not crossed out.
const SEAT := ["wwwwwwwww", "wwwwwwwww", ".........", "wwwwwwwww", "wwwwwwwww", ".w.....w.", ".w.....w."]
const CARRIED: Dictionary[StringName, Array] = {
	&"yakitori": ["bb.", "bb.", "bb.", ".N."],
	&"ramen": ["WWWW", "RWWR", ".WW."],
	&"goldfish": [".W.", "AAA", "AFA", "AAA"],
	&"taiyaki": ["yy.y", "yyyy", "WW.y"],
	&"shooting": [".R.", "RWR", "RRR"],
	&"toys": ["I.R", ".W.", "R.I", ".N.", ".N."],
}

static var _pictures: Dictionary[Variant, Texture2D] = {}


static func symbol(kind: CrowdEvent.Kind) -> Texture2D:
	return _picture(kind, SYMBOLS[kind])


## There is a seat near enough.
static func seat() -> Texture2D:
	return _picture(&"seat", SEAT)


## What someone carries away from a stall of this type.
static func carried(type_id: StringName) -> Texture2D:
	return _picture(type_id, CARRIED[type_id])


static func _picture(key: Variant, rows: Array) -> Texture2D:
	if not _pictures.has(key):
		_pictures[key] = PixelArt.paint(PixelArt.enlarged(PackedStringArray(rows)), COLORS)
	return _pictures[key]
