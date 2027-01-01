extends RefCounted

## Every text on the lot. Add one here when it is added there, and have someone
## who reads Japanese, or a good dictionary, confirm it.
const LARGE: Dictionary[String, int] = {"やきとり": 64, "ラーメン": 56, "金魚すくい": 64, "夜市": 54, "市": 32}
const SMALL: Dictionary[String, int] = {"三十円": 27, "五十円": 27, "ラムネ": 30}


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


func _check(text: String, width: int, letters: Dictionary[String, Array]) -> String:
	var ink := 0
	for letter in text:
		if not letters.has(letter):
			return "%s in %s has no drawing" % [letter, text]
		for row: String in letters[letter]:
			if row.length() != (letters[letter][0] as String).length():
				return "the rows of %s differ in length" % letter
			ink += row.count(SignArt.INK)
	var height := 19
	var board := SignArt.board(text, Vector2i(width, height), letters)
	var shown := 0
	for row in board:
		if row.length() != width:
			return "%s is %d wide on a board of %d" % [text, row.length(), width]
		shown += row.count(SignArt.INK)
	if board.size() != height or shown != ink:
		return "%s loses part of its letters on its board" % text
	return ""


## The prices painted on the stalls are what people pay.
func test_painted_prices_are_the_real_ones() -> String:
	var painted := {&"yakitori": 30, &"ramen": 50}
	for id: StringName in painted:
		if Catalogue.find(id).sells_at != painted[id]:
			return "the %s sign says %d, but it costs %d" % [id, painted[id], Catalogue.find(id).sells_at]
	return ""


func test_a_slit_cloth_hangs_in_panels() -> String:
	var cloth := SignArt.slit(SignArt.board("ラーメン", Vector2i(56, 15)), 4, 13)
	if cloth[12].contains(SolidModel.HOLE):
		return "the cloth is cut too far up"
	return "" if cloth[14].count(SolidModel.HOLE) == 3 else "the cloth has no four panels"


## A figure keeps its feet in place, shows its back from behind, and is hidden
## by what stands in front of it.
func test_figures_turn_with_their_model() -> String:
	var inks: Dictionary[String, Color] = {"f": Color.RED, "b": Color.BLUE}
	for facing in 4:
		for is_covered: bool in [false, true]:
			var model := SolidModel.new(Vector2(32, 32))
			model.box(Vector3(0, 0, 0), Vector3(32, 32, 1), Color.WHITE)
			model.figure(Vector3(16, 16, 1), ["ff", "ff", "ff"], inks, ["bb", "bb", "bb"]).glow()
			if is_covered:
				for y: float in [8, 22]:
					model.box(Vector3(0, y, 0), Vector3(32, 2, 20), Color.WHITE)
			var image := model.face(facing).paint().image
			var fronts := _count(image, Color.RED)
			var backs := _count(image, Color.BLUE)
			var is_front := facing == Facing.DOWN_LEFT or facing == Facing.DOWN_RIGHT
			var expected := [0, 0] if is_covered else ([6, 0] if is_front else [0, 6])
			if [fronts, backs] != expected:
				return "facing %d, covered %s, shows %s of front and back" % [facing, is_covered, [fronts, backs]]
	return ""


func _count(image: Image, color: Color) -> int:
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			count += int(Color(image.get_pixel(x, y), 1.0).is_equal_approx(color))
	return count
