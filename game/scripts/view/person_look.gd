class_name PersonLook
extends RefCounted
## Who a visitor is to look at: their age, clothes, hair, what they brought and the
## colours of it all. Only looks: nothing about how they behave comes from here.
## How that is painted is up to PersonArt, and the names are those of tools/art/visitors.py.

enum Who { WOMAN, MAN, STUDENT_GIRL, STUDENT_BOY, GIRL, BOY, GRANDMOTHER, GRANDFATHER }


## One way to be dressed, and what can go with it.
class Wear:
	var body: String
	var who: Who
	## How many of every hundred visitors, about.
	var often: int
	var heads: Array
	## Pairs of a cloth and its pattern.
	var cloths: Array
	var bottoms: Array
	var sashes: Array


	func _init(p_body: String, p_who: Who, p_often: int, p_heads: Array, p_cloths: Array, p_sashes: Array, p_bottoms: Array = ["4a5578"]) -> void:
		body = p_body
		who = p_who
		often = p_often
		heads = p_heads
		cloths = p_cloths
		sashes = p_sashes
		bottoms = p_bottoms


# Light cloths come often: dark ones sink into the night.
const YUKATA := [
	["f2ecdc", "3a569c"], ["f2ecdc", "c04a68"], ["f4ead0", "4f7f6a"], ["3f5fa8", "eef0f4"], ["2f4583", "a8c8e8"],
	["e58fa4", "fff2ea"], ["b9d2e4", "3f5f9c"], ["8a6cb0", "f2e6f4"], ["5d9a9a", "f0ead8"], ["d8604a", "fbe6c8"], ["efd9a0", "a8523a"],
]
const MENS_YUKATA := [["f0ead8", "3f4a78"], ["3a4c80", "9fb2d8"], ["7f8c98", "4a5568"], ["d8d2c0", "6e6258"], ["56708c", "dfe6ea"], ["6a5a50", "b8a68c"], ["a8b4b8", "3a4458"]]
const QUIET_YUKATA := [["8f8aa0", "d8d2dc"], ["6f8288", "cfd8d4"], ["b8a890", "7a6650"], ["d9d4cc", "77788c"], ["7d6a80", "c8b8c8"]]
const BLOUSES := [["f4ecdc", "d87888"], ["f4ecdc", "5f88b8"], ["f0d8a0", "c8783c"], ["bcd8e0", "4a7a9c"], ["f0b8b0", "b04a50"], ["c8d8a8", "5f8450"]]
const DRESSES := [["d8604a", "fbeedc"], ["4f86b4", "f4f0e4"], ["f4ecdc", "c8484a"], ["f4ecdc", "3f68a0"], ["e8b84c", "fff6dc"], ["78ac88", "f4f0dc"], ["e39aa8", "fff4ee"]]
const SHIRTS := [["f6f1e4", ""], ["f6f1e4", ""], ["dfe8ee", ""], ["efe4c4", ""], ["cfdccc", ""], ["e4d4c8", ""]]
const SUITS := [["c0b498", ""], ["9a98a0", ""], ["6d7690", ""], ["a08a70", ""]]
const CHILDRENS_SHIRTS := [["f6f1e4", "d8604a"], ["f6f1e4", "4f86b4"], ["f0cf70", "a8643a"], ["8cc0d4", "f4f0e4"], ["e08868", "f8ecd8"], ["9cc090", "f4f0dc"]]
const UNIFORM := [["f6f3ea", ""]]

const SKIRTS := ["b9483f", "4f6f94", "5d6b62", "8a6a9a", "c89a58", "3f4a68", "a8a090"]
const TROUSERS := ["4a5578", "5f5a58", "75664e", "8f8a7c", "3a3f50", "6e7a80", "5a4438", "a39a80"]
const SHORTS := ["4a5578", "75614e", "8a8060", "5a7a6a", "a0504a"]
const SCHOOL_TROUSERS := ["34333f", "3a4058", "4a4a52", "5a5f6a", "4d4238", "6a6a5a"]
const SCHOOL_NAVY := ["35426e", "2f3448", "3f5a78", "4a4a58"]
const WOMENS_SASHES := ["e0a83c", "c8402f", "3f4f88", "e88aa0", "5a9a7a", "7a4a80", "f0dcb0"]
const MENS_SASHES := ["3a3a50", "6a4a3c", "54688c", "b8a078"]
const TIES := ["8a2f34", "3f5a88", "4f6a50", "c09040"]
const SCARVES := ["d0403a", "3f5f9c", "f0ead8"]

const WOMENS_HEADS := ["bob", "bun", "perm", "pony", "wave", "bob-band", "perm-glasses"]
const YUKATA_HEADS := ["bun", "bun", "bob", "perm", "pony"]
const MENS_HEADS := ["part", "part", "short", "crop", "part-glasses", "brim", "straw", "flat"]
const SCHOOLBOYS_HEADS := ["school-cap", "school-cap-glasses", "crop", "part-glasses", "short"]  # Alike in all else, so each head once.

const SKIN: Array[String] = ["f3cba4", "eebd92", "dca87e"]
const HAIR: Array[String] = ["2c2430", "352a30", "46352f"]
const OLD_HAIR: Array[String] = ["a09ca4", "c4c0c4", "858088"]
const HATS: Array[String] = ["a08a68", "6f6a72", "8a5f48", "c8b890"]
const BANDS: Array[String] = ["d0403a", "e8b84c", "f4ecdc", "4f86b4", "e88aa0"]
const CAPS: Array[String] = ["3f4f88", "c84a3c", "3a3a44", "e8e0cc", "4f7a5a"]
const FLAT_CAPS: Array[String] = ["77695a", "5f6a74", "8f8468"]
const ELDER_SCARVES: Array[String] = ["f0e8d8", "9cb8d8", "c8b0c8"]

static var _wears: Array[Wear] = []

var who: Who
var body: String
var head: String
## By what it is for, as in ArtPeople.SLOTS.
var colors: Dictionary[String, Color] = {}


func _init(random_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var wear := _any_wear(rng)
	who = wear.who
	body = wear.body
	head = _one_of(rng, wear.heads)
	var cloth: Array = _one_of(rng, wear.cloths)
	_color("top", cloth[0])
	_color("accent", cloth[1] if cloth[1] != "" else cloth[0])
	_color("bottom", cloth[0] if body == "suit" else _one_of(rng, wear.bottoms))
	_color("sash", _one_of(rng, wear.sashes))
	_color("skin", _one_of(rng, SKIN))
	_color("hair", _one_of(rng, OLD_HAIR if is_old() else HAIR))
	_color("hat", _one_of(rng, HATS))
	_color("tint", _one_of(rng, {"flat": FLAT_CAPS, "child-ball-cap": CAPS, "elder-scarf": ELDER_SCARVES}.get(head, BANDS)))


func is_child() -> bool:
	return who in [Who.GIRL, Who.BOY]


func is_old() -> bool:
	return who in [Who.GRANDMOTHER, Who.GRANDFATHER]


static func wears() -> Array[Wear]:
	if _wears.is_empty():
		_wears = [
			Wear.new("yukata-flowers", Who.WOMAN, 8, YUKATA_HEADS, YUKATA, WOMENS_SASHES),
			Wear.new("yukata-fan", Who.WOMAN, 7, YUKATA_HEADS, YUKATA, WOMENS_SASHES),
			Wear.new("yukata-stripes", Who.WOMAN, 6, YUKATA_HEADS, YUKATA, WOMENS_SASHES),
			Wear.new("blouse", Who.WOMAN, 5, WOMENS_HEADS, BLOUSES, SKIRTS, SKIRTS),
			Wear.new("blouse-basket", Who.WOMAN, 3, WOMENS_HEADS, BLOUSES, SKIRTS, SKIRTS),
			Wear.new("dress", Who.WOMAN, 4, WOMENS_HEADS, DRESSES, WOMENS_SASHES),
			Wear.new("dress-check", Who.WOMAN, 3, WOMENS_HEADS, DRESSES, WOMENS_SASHES),
			Wear.new("yukata-man", Who.MAN, 6, MENS_HEADS, MENS_YUKATA, MENS_SASHES),
			Wear.new("yukata-man-fan", Who.MAN, 5, MENS_HEADS, MENS_YUKATA, MENS_SASHES),
			Wear.new("shirt", Who.MAN, 7, MENS_HEADS, SHIRTS, TIES, TROUSERS),
			Wear.new("shirt-case", Who.MAN, 7, MENS_HEADS, SHIRTS, TIES, TROUSERS),
			Wear.new("shirt-stout", Who.MAN, 4, MENS_HEADS, SHIRTS, TIES, TROUSERS),
			Wear.new("suit", Who.MAN, 4, ["brim", "brim", "part", "part-glasses"], SUITS, TIES),
			Wear.new("student-boy", Who.STUDENT_BOY, 3, SCHOOLBOYS_HEADS, UNIFORM, TIES, SCHOOL_TROUSERS),
			Wear.new("student-boy-case", Who.STUDENT_BOY, 2, SCHOOLBOYS_HEADS, UNIFORM, TIES, SCHOOL_TROUSERS),
			Wear.new("student-girl", Who.STUDENT_GIRL, 3, ["braids", "bob", "pony", "bob-band"], UNIFORM, SCARVES, SCHOOL_NAVY),
			Wear.new("student-girl-case", Who.STUDENT_GIRL, 2, ["braids", "bob", "pony", "bob-band"], UNIFORM, SCARVES, SCHOOL_NAVY),
			Wear.new("child-yukata", Who.GIRL, 4, ["child-tails", "child-bob"], YUKATA, WOMENS_SASHES),
			Wear.new("child-skirt", Who.GIRL, 3, ["child-tails", "child-bob", "child-sun-hat"], CHILDRENS_SHIRTS, WOMENS_SASHES, SKIRTS),
			Wear.new("child-jinbei", Who.BOY, 2, ["child-crop"], MENS_YUKATA, MENS_SASHES, SHORTS),
			Wear.new("child-shorts", Who.BOY, 2, ["child-crop", "child-ball-cap"], CHILDRENS_SHIRTS, TIES, SHORTS),
			Wear.new("child-hoops", Who.BOY, 3, ["child-crop", "child-ball-cap"], CHILDRENS_SHIRTS, TIES, SHORTS),
			Wear.new("elder-woman", Who.GRANDMOTHER, 3, ["low-bun", "low-bun-glasses"], QUIET_YUKATA, WOMENS_SASHES),
			Wear.new("elder-apron", Who.GRANDMOTHER, 3, ["low-bun", "low-bun-glasses", "elder-scarf"], QUIET_YUKATA, WOMENS_SASHES),
			Wear.new("elder-man", Who.GRANDFATHER, 2, ["bald", "bald-glasses", "elder-straw"], SHIRTS, TIES, TROUSERS),
			Wear.new("elder-man-yukata", Who.GRANDFATHER, 2, ["bald", "bald-glasses", "elder-straw"], MENS_YUKATA, MENS_SASHES),
		]
	return _wears


static func _any_wear(rng: RandomNumberGenerator) -> Wear:
	var all := wears()
	var total := 0
	for wear in all:
		total += wear.often
	var left := rng.randi_range(1, total)
	for wear in all:
		left -= wear.often
		if left <= 0:
			return wear
	return all[-1]


func _color(use: String, code: String) -> void:
	colors[use] = Color(code)


static func _one_of(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]
