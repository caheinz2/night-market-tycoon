extends RefCounted
## The copy from an evening earlier, for when the newest file can't be used.

const Saving := preload("res://tests/test_saving.gd")
const Sitting := Saving.Sitting

const HALF := "{\"version\": 3, \"even"

var _folder: DirAccess
var _path: String
var _copy: String


## Stops for good after so many changes to the disk, as if the game had crashed
## there. One that is cut short while writing leaves half a file.
class StoppingFile extends MarketFile:
	var steps_left: int
	## There, a file that is in the way is removed before the other gets its name.
	var as_on_windows: bool
	## What a power cut could still ruin.
	var just_written := {}

	func _init(p_path: String, p_steps_left: int, p_as_on_windows: bool) -> void:
		super(p_path)
		steps_left = p_steps_left
		as_on_windows = p_as_on_windows

	func has_stopped() -> bool:
		return steps_left < 0

	func _may_go_on() -> bool:
		steps_left -= 1
		return steps_left >= 0

	func _put(text: String, to: String) -> bool:
		if has_stopped():
			return false
		just_written[to] = true
		if _may_go_on():
			return super(text, to)
		super(text.left(text.length() / 2), to)
		return false

	func _rename(from: String, to: String) -> bool:
		if as_on_windows and FileAccess.file_exists(to) and not _remove(to):
			return false
		if not _may_go_on() or not super(from, to):
			return false
		just_written.erase(to)
		if just_written.erase(from):
			just_written[to] = true
		return true

	func _remove(what: String) -> bool:
		if not _may_go_on():
			return false
		just_written.erase(what)
		return super(what)


func _new_folder() -> void:
	_folder = DirAccess.create_temp("market")
	_path = _folder.get_current_dir().path_join("market.json")
	_copy = MarketFile.new(_path).copy_path()


func _put(text: String, path := _path) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _text(path := _path) -> String:
	return FileAccess.get_file_as_string(path)


## Evening 3 in the file and evening 2 in the copy, with ¥3003 and ¥3002.
func _play_to_third(market_seed := 11) -> Sitting:
	_new_folder()
	var sitting := Sitting.new(_path, market_seed)
	_next_evening(sitting)
	_next_evening(sitting)
	return sitting


## The night itself makes no difference here, and takes long.
func _next_evening(sitting: Sitting) -> void:
	sitting.evenings.number += 1
	sitting.purse.add(Purse.TO_BEGIN_WITH + sitting.evenings.number - sitting.purse.money)
	sitting.auto_save.keep_up()


func _evening_in(text: String) -> int:
	var saved := SavedMarket.from_text(text)
	return saved.number if saved.problem == SavedMarket.Problem.NONE else 0


func _is_at(sitting: Sitting, evening: int) -> bool:
	return sitting.evenings.number == evening and sitting.evenings.market_seed == 11 \
			and sitting.purse.money == Purse.TO_BEGIN_WITH + evening


func _is_new(sitting: Sitting) -> bool:
	return sitting.evenings.number == 1 and sitting.purse.money == Purse.TO_BEGIN_WITH and sitting.evenings.market_seed != 11


func _aside(of := _path) -> String:
	return of.get_basename() + ".unreadable-1.json"


func test_the_copy_stays_an_evening_behind() -> String:
	var sitting := _play_to_third()
	var copied := _text(_copy)
	if _evening_in(copied) != 2 or _evening_in(_text()) != 3:
		return "evenings %d and %d are kept" % [_evening_in(_text()), _evening_in(copied)]
	sitting.layout.place(&"bench", Vector2i(3, 3))
	sitting.auto_save.keep_up()
	if _text(_copy) != copied:
		return "a change in the same evening reached the copy"
	var last := _text()
	# Also by a game that was started again in between.
	sitting = Sitting.new(_path, 12)
	sitting.layout.place(&"bench", Vector2i(4, 4))
	sitting.auto_save.keep_up()
	if _text(_copy) != copied or _text() == last:
		return "the first change after starting the game again reached the copy"
	last = _text()
	_next_evening(sitting)
	return "" if sitting.told == "" and _text(_copy) == last and _evening_in(_text()) == 4 else "the copy isn't the file from the evening before"


func test_a_market_without_a_copy_opens_as_before() -> String:
	_play_to_third()
	DirAccess.remove_absolute(_copy)
	var sitting := Sitting.new(_path, 12)
	if sitting.told != "" or not _is_at(sitting, 3) or FileAccess.file_exists(_copy):
		return "it says '%s', at evening %d" % [sitting.told, sitting.evenings.number]
	_next_evening(sitting)
	return "" if _evening_in(_text(_copy)) == 3 else "it never gets a copy"


func test_it_goes_back_to_the_copy_and_says_so() -> String:
	for bad: Variant in ["", HALF, "\u0001\u00e9", null]:
		_play_to_third()
		var copied := _text(_copy)
		if bad == null:
			DirAccess.remove_absolute(_path)
		else:
			_put(bad)
		var sitting := Sitting.new(_path, 12)
		if not _is_at(sitting, 2) or not sitting.told.contains("back at evening 2"):
			return "'%s' brings evening %d and '%s'" % [bad, sitting.evenings.number, sitting.told]
		if bad == null and (not sitting.told.contains("is missing") or FileAccess.file_exists(_aside())):
			return "a missing file: '%s'" % sitting.told
		if bad != null and (not sitting.told.contains("could not be read") or not sitting.told.contains(_aside().get_file()) or _text(_aside()) != bad):
			return "'%s' wasn't set aside: '%s'" % [bad, sitting.told]
		if _text(_copy) != copied or _evening_in(_text()) != 2:
			return "after '%s', the copy changed or the market wasn't saved" % bad
		sitting = Sitting.new(_path, 13)
		if sitting.told != "" or not _is_at(sitting, 2):
			return "after '%s', the next time it says '%s'" % [bad, sitting.told]
	return ""


func test_both_unusable_is_a_new_market() -> String:
	for bad: Variant in [HALF, null]:
		_play_to_third()
		_put("{}", _copy)
		if bad == null:
			DirAccess.remove_absolute(_path)
		else:
			_put(bad)
		var sitting := Sitting.new(_path, 12)
		if not _is_new(sitting) or not sitting.told.contains("so this is a new one") or not sitting.told.contains("older copy could not be read"):
			return "'%s' brings '%s'" % [bad, sitting.told]
		if _text(_aside(_copy)) != "{}" or FileAccess.file_exists(_copy) or (bad != null and _text(_aside()) != bad):
			return "'%s': the old files weren't both set aside" % bad
		if Sitting.new(_path, 13).told != "":
			return "'%s': the new market can't be read" % bad
	return ""


func test_a_damaged_file_never_becomes_the_copy() -> String:
	for bad: Variant in ["", HALF, null]:
		var sitting := _play_to_third()
		if bad == null:
			DirAccess.remove_absolute(_path)
		else:
			_put(bad)
		_next_evening(sitting)
		if _evening_in(_text(_copy)) != 2 or _evening_in(_text()) != 4:
			return "'%s' while playing leaves evenings %d and %d" % [bad, _evening_in(_text()), _evening_in(_text(_copy))]
	# A damaged copy is no use, and makes way.
	var again := _play_to_third()
	_put("{}", _copy)
	_next_evening(again)
	return "" if _evening_in(_text(_copy)) == 3 else "a damaged copy is there for good"


func test_saving_goes_on_without_a_copy() -> String:
	var sitting := _play_to_third()
	# A folder in its place, which works for every user.
	DirAccess.remove_absolute(_copy)
	DirAccess.make_dir_absolute(_copy)
	_next_evening(sitting)
	if not sitting.auto_save.file.is_up_to_date or _evening_in(_text()) != 4:
		return "the market isn't saved when the copy can't be"
	sitting = Sitting.new(_path, 12)
	return "" if sitting.told == "" and _is_at(sitting, 4) else "it says '%s'" % sitting.told


func test_starting_over_leaves_nothing_to_go_back_to() -> String:
	var sitting := _play_to_third()
	sitting.auto_save.start_over(12)
	if FileAccess.file_exists(_copy):
		return "the old market still has a copy"
	_put(HALF)
	if not _is_new(Sitting.new(_path, 13)):
		return "the old market came back"
	# The copy can't be removed for a while, as another program has it open.
	sitting = _play_to_third()
	var kept := _text(_copy)
	var stuck := StuckCopy.new(_path)
	sitting.auto_save.file = stuck
	sitting.auto_save.start_over(12)
	if SavedMarket.from_text(_text()).market_seed != 12:
		return "a copy that won't go stops the saving"
	stuck.is_stuck = false
	sitting.auto_save.keep_up(true)
	if FileAccess.file_exists(_copy):
		return "it isn't tried again"
	# The game was closed before that worked.
	_put(kept, _copy)
	if Sitting.new(_path, 14).told != "" or FileAccess.file_exists(_copy):
		return "a copy of another market stays beside the new one"
	if _text(_aside(_copy)) != kept:
		return "a copy of another market is lost"
	# It can't be removed, but it can be renamed.
	sitting = _play_to_third()
	stuck = StuckCopy.new(_path)
	stuck.can_be_renamed = true
	sitting.auto_save.file = stuck
	sitting.auto_save.start_over(12)
	if FileAccess.file_exists(_copy):
		return "a copy that can only be renamed stays"
	_next_evening(sitting)
	sitting.purse.add(1)
	sitting.auto_save.keep_up(true)
	return "" if _evening_in(_text(_copy)) == 1 else "the new market lost its own copy"


func test_a_market_given_up_never_becomes_the_copy() -> String:
	var sitting := _play_to_third()
	# A folder in the way, so that the new market can't be written for a while.
	# An empty one would be cleared away after the first try.
	DirAccess.make_dir_absolute(_path + ".new")
	_put("", _path + ".new/file")
	sitting.auto_save.start_over(12)
	for i in 3:
		_next_evening(sitting)
	if _evening_in(_text()) != 3:
		return "the test needs the old market in the file"
	DirAccess.remove_absolute(_path + ".new/file")
	DirAccess.remove_absolute(_path + ".new")
	sitting.auto_save.keep_up(true)
	return "" if SavedMarket.from_text(_text()).market_seed == 12 and not FileAccess.file_exists(_copy) else "the old market is the copy now"


func test_it_says_where_the_copy_went_if_only_that_could_be_moved() -> String:
	_play_to_third()
	_put("{\"version\": 999}")
	var file := StuckMarket.new(_path)
	var told := Sitting.new(_path, 12, file).told
	return "" if told.contains("will not be saved") and told.contains(_aside(_copy).get_file()) else "it says '%s'" % told


class StuckMarket extends MarketFile:
	func _rename(from: String, to: String) -> bool:
		return from != path and super(from, to)


class StuckCopy extends MarketFile:
	var is_stuck := true
	var can_be_renamed := false

	func _rename(from: String, to: String) -> bool:
		return not (is_stuck and not can_be_renamed and from == copy_path()) and super(from, to)

	func _remove(what: String) -> bool:
		return not (is_stuck and what == copy_path()) and super(what)


func test_with_a_newer_file_the_copy_is_neither_used_nor_lost() -> String:
	_play_to_third()
	var copied := _text(_copy)
	var newer := JSON.stringify({"version": SavedMarket.VERSION + 1})
	_put(newer)
	var sitting := Sitting.new(_path, 12)
	if not _is_new(sitting) or not sitting.told.contains("newer version") or sitting.told.contains("evening"):
		return "it says '%s'" % sitting.told
	_next_evening(sitting)
	_next_evening(sitting)
	if _text(_aside()) != newer or _text(_aside(_copy)) != copied:
		return "one of the two is lost"
	# The copy alone is from a newer game.
	_play_to_third()
	_put(newer, _copy)
	_put(HALF)
	sitting = Sitting.new(_path, 12)
	if not _is_new(sitting) or not sitting.told.contains("older copy is from a newer version") or _text(_aside(_copy)) != newer:
		return "a newer copy: '%s'" % sitting.told
	sitting = _play_to_third()
	_put(newer, _copy)
	_next_evening(sitting)
	return "" if _text(_aside(_copy)) == newer and _evening_in(_text(_copy)) == 3 else "a newer copy was overwritten"


func test_what_cannot_be_opened_or_moved_changes_nothing() -> String:
	# What is in the two files, which one is locked, if not the folder, and what is said.
	var newer := "{\"version\": 999}"
	for case: Array in [["", 3, "_path", "could not be opened"], [HALF, 0, "_copy", "its older copy could not be opened"],
			[HALF, 2, "", "nothing will be saved"], [newer, 1, "", "will not be saved"]]:
		_play_to_third()
		if case[0] != "":
			_put(case[0])
		var before := [_text(), _text(_copy)]
		var locked: String = _folder.get_current_dir() if case[2] == "" else get(case[2])
		FileAccess.set_unix_permissions(locked, 0x140 if case[2] == "" else 0)
		if case[2] != "" and FileAccess.open(locked, FileAccess.READ) != null:
			FileAccess.set_unix_permissions(locked, 0x180)
			return ""  # Nothing is locked for the administrator.
		var sitting := Sitting.new(_path, 12)
		var evening := sitting.evenings.number
		_next_evening(sitting)
		sitting.auto_save.start_over(13)
		FileAccess.set_unix_permissions(locked, 0x1C0 if case[2] == "" else 0x180)
		if not sitting.told.contains(case[3]) or sitting.auto_save.file.is_up_to_date:
			return "%s: '%s'" % [case, sitting.told]
		if evening != (2 if case[1] == 2 else 1):
			return "%s: it shows evening %d" % [case, evening]
		if [_text(), _text(_copy)] != before or _folder.get_files().size() != 2:
			return "%s: the files changed" % [case]
	return ""


## After each step of every kind of writing, by a crash and by a power cut that
## empties what was only just written.
func test_stopping_between_any_two_steps() -> String:
	for what: String in ["next evening", "start over", "go back", "set aside"]:
		for windows: bool in [false, true]:
			for power_cut: bool in [false, true]:
				var steps := 0
				var is_done := false
				while not is_done:
					var file := _stop_during(what, steps, windows)
					is_done = not file.has_stopped()
					if power_cut:
						for path: String in file.just_written:
							_put("", path)
					var problem := _after_stopping(what, is_done, power_cut)
					if problem != "":
						return "%s, %d steps, %s%s: %s" % [what, steps, "Windows" if windows else "Linux", ", power cut" if power_cut else "", problem]
					steps += 1
				if steps < 4:
					return "%s takes only %d steps, so the test misses them" % [what, steps - 1]
	return ""


func _stop_during(what: String, steps: int, windows: bool) -> StoppingFile:
	var sitting := _play_to_third()
	var file := StoppingFile.new(_path, steps, windows)
	if what == "go back":
		_put(HALF)
		Sitting.new(_path, 12, file)
		return file
	if what == "set aside":
		_put("{\"version\": 999}")
		Sitting.new(_path, 12, file)
		return file
	sitting.auto_save.file = file
	if what == "next evening":
		_next_evening(sitting)
	else:
		sitting.auto_save.start_over(12)
	return file


func _after_stopping(what: String, is_done: bool, power_cut: bool) -> String:
	var again := Sitting.new(_path, 13)
	var evening := again.evenings.number
	var found := "evening %d of market %d, '%s'" % [evening, again.evenings.market_seed, again.told]
	if what == "next evening":
		if not (_is_at(again, 3) or _is_at(again, 4)) or (is_done and not power_cut and evening != 4):
			return found
		if not power_cut and again.told != "":
			return found
	elif what == "go back":
		if not _is_at(again, 2):
			return found
	elif (is_done or what == "set aside") and not _is_new(again):
		return found
	elif not _is_new(again) and not _is_at(again, 3):
		return found
	# Whatever it found, the next time all is well.
	var later := Sitting.new(_path, 14)
	return "" if later.told == "" and later.picture() == again.picture() else "then '%s'" % later.told
