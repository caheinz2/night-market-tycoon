extends RefCounted
## Keeping a market from one sitting to the next, always in a folder of its own.

const Main := preload("res://scripts/main.gd")
const SampleNights := preload("res://tests/sample_nights.gd")
const DOWN := Facing.DOWN_LEFT

var _folder: DirAccess
var _path: String


## One sitting: what the main scene holds, without a screen.
class Sitting:
	var layout := MarketLayout.new()
	var purse := Purse.new()
	var evenings: Evenings
	var auto_save: AutoSave
	var told: String

	func _init(path: String, market_seed: int, file := MarketFile.new(path)) -> void:
		evenings = Evenings.new(purse, NightRun.new(layout), market_seed)
		auto_save = AutoSave.new(layout, purse, evenings, file)
		auto_save.file.wait_to_open = 60
		told = auto_save.carry_on()
		auto_save.keep_up()

	func run_until(seconds: float) -> void:
		var run := evenings.night_run
		while run.is_running() and run.night.time() < seconds:
			run.set_speed(4)
			run.advance(0.2)
			auto_save.keep_up()

	func picture() -> Dictionary:
		return {"layout": layout.to_dict(), "money": purse.money, "number": evenings.number,
				"crowd": evenings.crowd, "seed": evenings.seed_tonight()}


func _new_folder() -> void:
	_folder = DirAccess.create_temp("market")
	_path = _folder.get_current_dir().path_join("market.json")


func _put(text: String, path := _path) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _text(path := _path) -> String:
	return FileAccess.get_file_as_string(path)


func _build(sitting: Sitting) -> void:
	for item in SampleNights.first_market().layout.items():
		if sitting.purse.pay(item.type.cost):
			sitting.layout.place(item.type.id, item.cell, item.facing)


func test_it_carries_on_from_every_state() -> String:
	_new_folder()
	var first := Sitting.new(_path, 11)
	if Sitting.new(_path, 12).picture() != first.picture():
		return "an untouched market comes back different"
	_build(first)
	# No frame passes between the last change and opening.
	first.evenings.open()
	var opened := first.picture()
	first.run_until(60.0)
	first.layout.remove(first.layout.items()[0].id)
	first.run_until(90.0)
	if first.purse.money == opened.money:
		return "the test needs some sales"
	var again := Sitting.new(_path, 13)
	if again.picture() != opened or not again.evenings.is_arranging():
		return "closed while open: %s, not %s" % [again.picture(), opened]
	first.run_until(INF)
	if first.evenings.summary == null:
		return "the evening didn't end"
	first.auto_save.keep_up()
	again = Sitting.new(_path, 14)
	if again.picture() != opened:
		return "closed at the summary: %s, not %s" % [again.picture(), opened]
	first.evenings.go_on()
	first.auto_save.keep_up()
	var second := first.picture()
	again = Sitting.new(_path, 15)
	if again.picture() != second or second.number != 2 or second.crowd == WordOfMouth.USUAL:
		return "after going on: %s, not %s" % [again.picture(), second]
	DirAccess.copy_absolute(again.auto_save.file.copy_path(), _path + ".copied")
	if Sitting.new(_path + ".copied", 17).picture() != opened:
		return "the older copy isn't the market as it was opened the evening before"
	again.layout.place(&"path", Vector2i(0, 0))
	again.purse.pay(10)
	again.auto_save.keep_up()
	return "" if Sitting.new(_path, 16).picture() == again.picture() else "a later change was lost"


func test_an_evening_played_again_goes_the_same() -> String:
	_new_folder()
	var first := Sitting.new(_path, 11)
	_build(first)
	first.evenings.open()
	first.run_until(INF)
	var again := Sitting.new(_path, 99)
	again.evenings.open()
	again.run_until(INF)
	if again.purse.money != first.purse.money or again.evenings.summary.visitors != first.evenings.summary.visitors:
		return "%d people brought it to %d, and the second time %d to %d" % [first.evenings.summary.visitors,
				first.purse.money, again.evenings.summary.visitors, again.purse.money]
	return ""


func test_what_cannot_be_read_is_kept_and_said() -> String:
	_new_folder()
	var sitting := Sitting.new(_path, 11)
	_build(sitting)
	sitting.auto_save.keep_up()
	var good := _text()
	var data: Dictionary = JSON.parse_string(good)
	var texts: Array[String] = ["", "{}", "[]", "null", "7", "nonsense", "\u0001\u00e9夜市", good.left(good.length() / 2), good.left(-1), "[".repeat(5000)]
	for change: Dictionary in [{"version": 0}, {"version": "1"}, {"evening": 0}, {"evening": 1.5}, {"evening": null},
			{"money": -1}, {"money": "lots"}, {"money": 1e300}, {"crowd": []}, {"seed": {}}, {"layout": []}, {"layout": {}},
			{"layout": {"size": [12, 12], "next_id": 1, "items": [[]]}},
			{"layout": {"size": [13, 12], "next_id": 1, "items": []}}, {"layout": {"size": [24, 24], "next_id": 1, "items": []}}]:
		texts.append(JSON.stringify(data.merged(change, true)))
	for key: String in data:
		var without := data.duplicate()
		without.erase(key)
		texts.append(JSON.stringify(without))
	for i in texts.size():
		_put(texts[i])
		var again := Sitting.new(_path, 12)
		var aside := _path.get_basename() + ".unreadable-%d.json" % (i + 1)
		if not again.told.contains("could not be read") or not again.told.contains(aside.get_file()):
			return "'%s' brings '%s'" % [texts[i].left(200), again.told]
		if _text(aside) != texts[i]:
			return "'%s' wasn't kept" % texts[i].left(200)
		if not again.layout.items().is_empty() or again.purse.money != Purse.TO_BEGIN_WITH or again.evenings.number != 1:
			return "'%s' isn't followed by a new market" % texts[i].left(200)
		if Sitting.new(_path, 13).told != "":
			return "the new market after '%s' can't be read" % texts[i].left(200)
	return ""


func test_bought_land_and_its_crowd_are_still_there() -> String:
	_new_folder()
	for size in Land.sizes():
		var sitting := Sitting.new(_path, 11)
		sitting.layout.grow(size)
		sitting.evenings.crowd = Land.most_visitors(size)
		var far := sitting.layout.place(&"bench", size - Vector2i.ONE)
		sitting.auto_save.keep_up()
		var again := Sitting.new(_path, 12)
		if again.told != "" or again.picture() != sitting.picture() or again.layout.size != size:
			return "%s comes back as %s: '%s'" % [sitting.picture(), again.picture(), again.told]
		if again.layout.find(far) == null:
			return "the bench on the new land is gone"
		DirAccess.remove_absolute(_path)
	# A crowd that the lot can't have is brought down to what it can.
	var small := SavedMarket.new()
	small.crowd = 200
	return "" if SavedMarket.from_text(small.to_text()).crowd == CrowdTuning.MOST_VISITORS else "a small lot kept a crowd of 200"


## As 0.2 wrote them, before land could be bought.
func test_a_market_from_before_still_opens() -> String:
	_new_folder()
	_put('{"version": 1, "evening": 4, "money": 777, "crowd": 95, "seed": 5, "layout": {"size": [12, 12], "next_id": 8, '
			+ '"items": [{"id": 7, "type": "ramen", "cell": [3, 3], "facing": 0}]}}')
	var sitting := Sitting.new(_path, 11)
	if sitting.told != "" or sitting.layout.size != Land.SMALLEST or sitting.layout.find(7) == null:
		return "it says '%s', with %s" % [sitting.told, sitting.picture()]
	return "" if [sitting.purse.money, sitting.evenings.number, sitting.evenings.crowd] == [777, 4, 95] else str(sitting.picture())


func test_land_alone_is_something_to_lose() -> String:
	_new_folder()
	var sitting := Sitting.new(_path, 11)
	if sitting.auto_save.has_begun():
		return "an untouched market has begun"
	sitting.layout.grow(Vector2i(12, 16))
	if not sitting.auto_save.has_begun():
		return "empty land doesn't count"
	sitting.auto_save.start_over(12)
	if sitting.layout.size != Land.SMALLEST or sitting.auto_save.has_begun():
		return "starting over keeps a lot of %s" % sitting.layout.size
	return "" if Sitting.new(_path, 13).layout.size == Land.SMALLEST else "the land is back next time"


func test_a_newer_file_is_kept_and_said() -> String:
	_new_folder()
	var newer := JSON.stringify({"version": SavedMarket.VERSION + 1, "name": "夜市"})
	_put(newer)
	var sitting := Sitting.new(_path, 11)
	if not sitting.told.contains("newer version"):
		return "it says '%s'" % sitting.told
	return "" if _text(_path.get_basename() + ".unreadable-1.json") == newer else "it wasn't kept"


func test_a_file_that_cannot_be_opened_or_moved_is_left_alone() -> String:
	_new_folder()
	var sitting := Sitting.new(_path, 11)
	_build(sitting)
	sitting.auto_save.keep_up()
	var good := _text()
	FileAccess.set_unix_permissions(_path, 0)
	if FileAccess.open(_path, FileAccess.READ) != null:
		FileAccess.set_unix_permissions(_path, 0x180)
		return ""  # Nothing is locked for the administrator.
	var again := Sitting.new(_path, 12)
	again.purse.add(1)
	again.auto_save.keep_up(true)
	FileAccess.set_unix_permissions(_path, 0x180)
	if not again.told.contains("could not be opened") or again.auto_save.file.is_up_to_date or _text() != good:
		return "a locked file: '%s'" % again.told
	for bad: String in ["{", "{\"version\": 999}"]:
		_put(bad)
		FileAccess.set_unix_permissions(_folder.get_current_dir(), 0x140)
		again = Sitting.new(_path, 12)
		again.purse.add(1)
		again.auto_save.keep_up(true)
		FileAccess.set_unix_permissions(_folder.get_current_dir(), 0x1C0)
		if not again.told.contains(", and the file could not be moved") or _text() != bad or again.auto_save.file.is_up_to_date:
			return "'%s' in a locked folder: '%s'" % [bad, again.told]
	return ""


## An older game drops keys it doesn't know and can't place things it doesn't
## know. Only a higher version makes it leave the file alone.
func test_the_version_goes_up_with_what_is_saved() -> String:
	var saved := SavedMarket.new()
	saved.layout.place(&"bench", Vector2i(3, 3))
	var data: Dictionary = JSON.parse_string(saved.to_text())
	var keys: Array = data.keys() + data.layout.keys() + data.layout.items[0].keys()
	keys.sort()
	var things := Catalogue.all().map(func(type: ItemType) -> String: return String(type.id))
	var known := [5, ["cell", "crowd", "evening", "facing", "id", "items", "layout", "money", "next_id", "seed", "size", "type", "version"],
			["yakitori", "ramen", "goldfish", "taiyaki", "shooting", "toys", "ice", "plants", "lantern", "bench", "path", "banner", "chimes", "glories", "tub"]]
	return "" if [SavedMarket.VERSION, keys, things] == known else "raise SavedMarket.VERSION, then bring this test up to date"


## As written by version 1, before land could be bought, and by version 2, before
## there were more than three stalls.
func test_both_older_versions_open_and_take_the_later_stalls() -> String:
	for case: Array in [[1, Vector2i(12, 12)], [2, Vector2i(16, 12)]]:
		var old := ('{"version": %d, "evening": 4, "money": 1234, "crowd": 75, "seed": 7, "layout": {"size": [%d, %d], "next_id": 3, "items": [' % [case[0], case[1].x, case[1].y]
				+ '{"id": 1, "type": "goldfish", "cell": [5, 5], "facing": 1}, {"id": 2, "type": "lantern", "cell": [4, 5], "facing": 0}]}}')
		var saved := SavedMarket.from_text(old)
		if saved.problem != SavedMarket.Problem.NONE or saved.number != 4 or saved.money != 1234 or saved.crowd != 75:
			return "version %d didn't open" % case[0]
		if saved.layout.size != case[1] or saved.layout.items().size() != 2 or saved.layout.find(1).type.id != &"goldfish":
			return "version %d: something is missing from the lot" % case[0]
		var y := 7
		for type: StringName in [&"taiyaki", &"shooting", &"toys"]:
			saved.layout.place(type, Vector2i(5, y), Facing.UP_RIGHT)
			y += 2
		var again := SavedMarket.from_text(saved.to_text())
		if again.layout.to_dict() != saved.layout.to_dict() or again.layout.items().size() != 5:
			return "version %d: the new stalls weren't kept" % case[0]
	return ""


## As written by version 3, before there were decorations.
func test_a_market_from_before_decorations_opens_and_takes_them() -> String:
	var old := ('{"version": 3, "evening": 4, "money": 1234, "crowd": 75, "seed": 7, "layout": {"size": [12, 12], "next_id": 3, "items": ['
			+ '{"id": 1, "type": "toys", "cell": [5, 5], "facing": 1}, {"id": 2, "type": "bench", "cell": [4, 5], "facing": 0}]}}')
	var saved := SavedMarket.from_text(old)
	if saved.problem != SavedMarket.Problem.NONE or saved.number != 4 or saved.layout.items().size() != 2 or saved.layout.find(1).type.id != &"toys":
		return "it didn't open as it was"
	var x := 5
	for type: StringName in [&"banner", &"chimes", &"glories", &"tub"]:
		saved.layout.place(type, Vector2i(x, 8))
		x += 1
	var again := SavedMarket.from_text(saved.to_text())
	return "" if again.layout.to_dict() == saved.layout.to_dict() and again.layout.items().size() == 6 else "the decorations weren't kept"


## As written by version 4, before there were shaved ice and potted plants.
func test_a_market_from_before_the_last_two_stalls_opens_and_takes_them() -> String:
	var old := ('{"version": 4, "evening": 4, "money": 1234, "crowd": 75, "seed": 7, "layout": {"size": [12, 12], "next_id": 3, "items": ['
			+ '{"id": 1, "type": "toys", "cell": [5, 5], "facing": 1}, {"id": 2, "type": "tub", "cell": [4, 5], "facing": 0}]}}')
	var saved := SavedMarket.from_text(old)
	if saved.problem != SavedMarket.Problem.NONE or saved.number != 4 or saved.layout.items().size() != 2 or saved.layout.find(2).type.id != &"tub":
		return "it didn't open as it was"
	saved.layout.place(&"ice", Vector2i(5, 7), Facing.UP_RIGHT)
	saved.layout.place(&"plants", Vector2i(5, 9), Facing.UP_LEFT)
	var again := SavedMarket.from_text(saved.to_text())
	return "" if again.layout.to_dict() == saved.layout.to_dict() and again.layout.items().size() == 4 else "the new stalls weren't kept"


func test_a_crash_while_writing_ruins_nothing() -> String:
	_new_folder()
	var sitting := Sitting.new(_path, 11)
	_build(sitting)
	sitting.auto_save.keep_up()
	var expected := sitting.picture()
	_put("{\"vers", _path + ".new")
	var again := Sitting.new(_path, 12)
	if again.told != "" or again.picture() != expected:
		return "half a new file beside a whole old one: '%s'" % again.told
	# As it is on Windows between removing the old file and renaming the new one.
	_put(_text(), _path + ".new")
	DirAccess.remove_absolute(_path)
	again = Sitting.new(_path, 13)
	if again.told != "" or again.picture() != expected:
		return "only the new file: '%s'" % again.told
	again.purse.add(1)
	again.auto_save.keep_up()
	if not FileAccess.file_exists(_path) or FileAccess.file_exists(_path + ".new"):
		return "it doesn't go back to one file"
	DirAccess.remove_absolute(_path)
	_put("{\"vers", _path + ".new")
	again = Sitting.new(_path, 14)
	return "" if again.told.contains("could not be read") and _text(_path.get_basename() + ".unreadable-1.json") == "{\"vers" \
			else "only half a file: '%s'" % again.told


func test_a_failed_write_is_noticed_and_tried_again() -> String:
	_new_folder()
	var sitting := Sitting.new(_path, 11)
	var before := _text()
	# A folder in the way of the second file, which works for every user.
	DirAccess.make_dir_absolute(_path + ".new")
	sitting.purse.add(5)
	sitting.auto_save.keep_up()
	if sitting.auto_save.file.is_up_to_date or _text() != before:
		return "a failed write went unnoticed, or changed the old file"
	DirAccess.remove_absolute(_path + ".new")
	sitting.auto_save.keep_up()
	if sitting.auto_save.file.is_up_to_date:
		return "it tries again every frame"
	sitting.evenings.open()
	return "" if sitting.auto_save.file.is_up_to_date and Sitting.new(_path, 12).purse.money == 3005 else "it wasn't tried again"


func test_starting_over_through_the_screen() -> String:
	_new_folder()
	var root := (Engine.get_main_loop() as SceneTree).root
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.auto_save.file = MarketFile.new(_path)
	root.add_child(main)
	var problem := await _start_over(main, root)
	main.free()
	return problem


func _start_over(main: Main, root: Window) -> String:
	await root.get_tree().process_frame
	var button := main.night_ui.start_over_button
	if button.visible:
		return "there is nothing to lose yet"
	main.purse.pay(600)
	var stall := main.layout.place(&"yakitori", Vector2i(2, 4), DOWN)
	main.build_input.refresh()
	main.builder.point_at(Vector2i(2, 4), [stall])
	main.builder.press()
	await root.get_tree().process_frame
	var old_seed := main.evenings.market_seed
	var saved := _text()
	button.pressed.emit()
	_key(root, NightUi.OPEN_KEY)
	_key(root, KEY_DELETE)
	if not main.message_ui.visible or main.night_run.is_running() or main.layout.find(stall) == null:
		return "a key reached the market behind the question"
	_key(root, KEY_ESCAPE)
	await root.get_tree().process_frame
	if main.message_ui.visible or main.layout.find(stall) == null or main.builder.selected != stall or _text() != saved:
		return "saying no changed something"
	button.pressed.emit()
	main.message_ui.yes_button.pressed.emit()
	await root.get_tree().process_frame
	if main.message_ui.visible or button.visible or main.lot.view_of(stall) != null or main.builder.selected != 0:
		return "the old market still shows"
	if main.evenings.market_seed == old_seed:
		return "the same people come again"
	var next := main.layout.place(&"bench", Vector2i(2, 4))
	if next == stall:
		return "an id was used again"
	main.layout.remove(next)
	var again := Sitting.new(_path, 12)
	if not again.layout.items().is_empty() or again.purse.money != Purse.TO_BEGIN_WITH:
		return "the old market comes back next time"
	main.evenings.open()
	await root.get_tree().process_frame
	return "it can be pressed while the market is open" if button.visible else ""


func test_the_screen_tells_of_a_damaged_file_and_shows_a_good_one() -> String:
	_new_folder()
	var root := (Engine.get_main_loop() as SceneTree).root
	_put("{")
	for damaged: bool in [true, false]:
		var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		main.auto_save.file = MarketFile.new(_path)
		root.add_child(main)
		await root.get_tree().process_frame
		var told := main.message_ui.visible
		var shown := main.lot.stall_views().size()
		if damaged:
			main.layout.place(&"yakitori", Vector2i(2, 4), DOWN)
		# Closing at once must still keep that.
		main.free()
		if told != damaged or shown != (0 if damaged else 1):
			return "%s: message %s, %d stalls" % ["damaged" if damaged else "good", told, shown]
	return ""


func test_other_uses_of_the_scene_leave_the_players_market_alone() -> String:
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	var file := main.auto_save.file
	main.free()
	return "" if file == null else "it would write to %s" % file.path


func _key(root: Window, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
