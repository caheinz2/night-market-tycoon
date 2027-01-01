extends RefCounted

## Every text on the lot. Add one here when it is added there, and have someone
## who reads Japanese, or a good dictionary, confirm it.
const LARGE: Dictionary[String, Vector2i] = {
	"やきとり": Vector2i(64, 14), "ラーメン": Vector2i(52, 15), "金魚すくい": Vector2i(64, 17), "夜市": Vector2i(54, 19),
	"市": Vector2i(16, 14),
}
const SMALL: Dictionary[String, Vector2i] = {
	"三十円": Vector2i(29, 13), "五十円": Vector2i(29, 13), "ラムネ": Vector2i(30, 11),
}
const DIGITS := "一二三四五六七八九"


func test_every_text_can_be_written_and_fits_its_board() -> String:
	for text in LARGE:
		var problem := _check(text, LARGE[text], SignArt.LARGE)
		if problem != "":
			return problem
	for text in SMALL:
		var problem := _check(text, SMALL[text], SignArt.SMALL)
		if problem != "":
			return problem
	return ""


func _check(text: String, size: Vector2i, letters: Dictionary[String, Array]) -> String:
	var ink := 0
	for letter in text:
		if not letters.has(letter):
			return "%s in %s has no drawing" % [letter, text]
		for row: String in letters[letter]:
			if row.length() != (letters[letter][0] as String).length():
				return "the rows of %s differ in length" % letter
			ink += row.count(SignArt.INK)
	var board := SignArt.board(text, size, letters)
	var shown := 0
	for row in board:
		if row.length() != size.x:
			return "%s is %d wide on a board of %d" % [text, row.length(), size.x]
		shown += row.count(SignArt.INK)
	if board.size() != size.y or shown != ink:
		return "%s loses part of its letters on its board" % text
	return ""


func test_painted_prices_are_the_real_ones() -> String:
	for id in StallArt.PRICES:
		var text := StallArt.PRICES[id]
		var tens := DIGITS.find(text[0]) + 1
		if text.substr(1) != "十円" or Catalogue.find(id).sells_at != tens * 10:
			return "the %s sign says %s, but it costs %d" % [id, text, Catalogue.find(id).sells_at]
	return ""


func test_a_slit_cloth_hangs_in_panels() -> String:
	var cloth := SignArt.slit(SignArt.board("ラーメン", Vector2i(56, 15)), 4, 13)
	if cloth[12].contains(SolidModel.HOLE):
		return "the cloth is cut too far up"
	return "" if cloth[14].count(SolidModel.HOLE) == 3 else "the cloth has no four panels"


## A figure stays on its spot, looks the way its model faces, shows its back
## from behind, and is hidden only by what stands in front of it.
func test_figures_turn_with_their_model() -> String:
	var inks: Dictionary[String, Color] = {"f": Color.RED, "F": Color.GREEN, "b": Color.BLUE, "B": Color.MAGENTA}
	for facing in 4:
		var is_front := facing == Facing.DOWN_LEFT or facing == Facing.DOWN_RIGHT
		var is_flipped := facing == Facing.DOWN_LEFT or facing == Facing.UP_LEFT
		var left := Color.RED if is_front else Color.BLUE
		var right := Color.GREEN if is_front else Color.MAGENTA
		# A wall before the figure as the model is written, and one behind it.
		for wall: float in [-1, 6, 24]:
			var model := SolidModel.new(Vector2(32, 32))
			model.box(Vector3(0, 0, 0), Vector3(32, 32, 1), Color.WHITE)
			model.figure(Vector3(12, 16, 1), ["fF", "fF"], inks, ["bB", "bB"]).glow()
			if wall >= 0.0:
				model.box(Vector3(0, wall, 0), Vector3(32, 2, 24), Color.WHITE)
			var art := model.face(facing).paint()
			var is_covered := wall == (24.0 if is_front else 6.0)
			for color: Color in [left, right]:
				if _count(art.image, color) != (0 if is_covered else 2):
					return "facing %d with a wall at %d, a figure shows %d pixels" % [facing, wall, _count(art.image, color)]
			if is_covered:
				continue
			var spot: Vector2 = [Vector2(16, 20), Vector2(12, 16), Vector2(16, 12), Vector2(20, 16)][facing]
			var foot := Vector2i(Vector2(spot.x - spot.y, (spot.x + spot.y) / 2.0 - 1.0 - SolidModel.CELL / 2.0) - art.offset)
			var got := Color(art.image.get_pixelv(foot + Vector2i(-1, -1)), 1.0)
			if not got.is_equal_approx(right if is_flipped else left):
				return "facing %d, a figure is out of place or looks the wrong way" % facing
	return ""


func _count(image: Image, color: Color) -> int:
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			count += int(Color(image.get_pixel(x, y), 1.0).is_equal_approx(color))
	return count
