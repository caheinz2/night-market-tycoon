class_name AutoSave
extends RefCounted
## Keeps a market in a file without being asked, as it stands between evenings.
## Nothing is written from opening the market until going on from the summary, so
## closing the game then leads back to the start of that evening.
##
## The first time an evening is written down, the file from the evening before
## becomes the older copy, for when the newest can't be used.

var layout: MarketLayout
var purse: Purse
var evenings: Evenings
## Null if nothing should be kept.
var file: MarketFile

## In milliseconds. Something else may have had the file open for a moment.
const TRY_AGAIN_AFTER := 2000

# What was last written or tried, to notice when something has changed.
var _kept := []
var _tried_at := 0
# The evening that was last written, or 0 if none was yet.
var _evening_kept := 0
# Set while there is a copy of a market the player has given up.
var _copy_must_go := false


func _init(p_layout: MarketLayout, p_purse: Purse, p_evenings: Evenings, p_file: MarketFile) -> void:
	layout = p_layout
	purse = p_purse
	evenings = p_evenings
	file = p_file
	# The last change may have come in the same frame.
	evenings.opening.connect(keep_up.bind(true))


## Carries on with the newest market there is. Returns what to tell the player, or
## "" if all is well.
func carry_on() -> String:
	if file == null:
		return ""
	var newest := file.find()
	# Null for a file that is missing.
	var saved: SavedMarket = null
	var older: SavedMarket = null
	if newest != "":
		saved = _look_into(newest)
		if saved == null:
			file.leave_alone()
			return "Your saved market could not be opened just now, so this is a new one that will not be saved; closing the game and starting it again may bring yours back."
		if saved.problem == SavedMarket.Problem.NONE:
			_make_room_for_copy(saved.market_seed)
			_use(saved)
			_kept = _state()
			return ""
	# A newer game can still use its own file, so going back would only hide that.
	if file.has_copy() and not _is_newer(saved):
		older = _look_into(file.copy_path())
		if older == null:
			file.leave_alone()
			return "Your saved market %s, and its older copy could not be opened just now, so this is a new one that will not be saved; closing the game and starting it again may bring the copy back." % _what_is_wrong(saved)
		if older.problem == SavedMarket.Problem.NONE:
			return _go_back_to(older, newest, saved)
	return _begin_anew(newest, saved, older)


func _go_back_to(older: SavedMarket, newest: String, saved: SavedMarket) -> String:
	_use(older)
	var told := "Your saved market %s, so you are back at evening %d, from an older copy." % [_what_is_wrong(saved), older.number]
	if newest == "":
		return told
	var aside := _set_aside(newest)
	if aside == "":
		return told + " The damaged file could not be moved out of the way, so from here on nothing will be saved."
	return told + " The damaged file is kept as \"%s\"." % aside


func _begin_anew(newest: String, saved: SavedMarket, older: SavedMarket) -> String:
	if newest == "" and older == null:
		return ""
	var told := "Your saved market " + _what_is_wrong(saved)
	if older != null:
		told += ", and its older copy " + _what_is_wrong(older)
	var names: Array[String] = []
	# The copy first: on its own it would be taken for the market the next time.
	for path: String in [file.copy_path(), newest]:
		if path == "" or not FileAccess.file_exists(path):
			continue
		var aside := _set_aside(path)
		if aside == "":
			told += ", and the file could not be moved out of the way, so this is a new one that will not be saved."
			return told if names.is_empty() else told + " Its older copy is now called %s." % names[0]
		names.push_front("\"%s\"" % aside)
	return told + ", so this is a new one, and the old %s kept as %s." % ["file is" if names.size() == 1 else "files are", " and ".join(names)]


## Returns the new name without its folder, or "" if the file is still in the
## way. Then nothing is written from now on, as that would ruin it.
func _set_aside(path: String) -> String:
	var aside := file.set_aside(path)
	if aside == "":
		file.leave_alone()
		return ""
	print("Kept a saved market that could not be used as ", ProjectSettings.globalize_path(aside))
	return aside.get_file()


## Null if the file can't be opened just now.
func _look_into(path: String, wait := file.wait_to_open) -> SavedMarket:
	var text: Variant = file.read(path, wait)
	return null if text == null else SavedMarket.from_text(text)


static func _is_newer(saved: SavedMarket) -> bool:
	return saved != null and saved.problem == SavedMarket.Problem.NEWER


static func _what_is_wrong(saved: SavedMarket) -> String:
	if saved == null:
		return "is missing"
	return "is from a newer version of the game" if _is_newer(saved) else "could not be read"


## Writes the market down if it has changed since the last time. If that failed,
## it tries again after a while, or at once if this is the `last_chance`.
func keep_up(last_chance := false) -> void:
	if file == null or not evenings.is_arranging():
		return
	var waited := last_chance or Time.get_ticks_msec() - _tried_at >= TRY_AGAIN_AFTER
	if _state() == _kept and ((file.is_up_to_date and not _copy_must_go) or not waited):
		return
	_kept = _state()
	_tried_at = Time.get_ticks_msec()
	# Before the new market is written, or the old one could come back if that gets damaged.
	if _copy_must_go:
		# Under another name it can't come back either.
		_copy_must_go = not file.remove_copy() and file.set_aside(file.copy_path()) == ""
	var saved := SavedMarket.new(evenings.market_seed)
	saved.layout = layout
	saved.money = purse.money
	saved.number = evenings.number
	saved.crowd = evenings.crowd
	var becomes_copy := _evening_kept != evenings.number and _should_become_copy()
	if becomes_copy:
		# The copy is this market's own from now on.
		_copy_must_go = false
	if file.write(saved.to_text(), becomes_copy):
		_evening_kept = evenings.number


## Whether the newest file is a sound one of this market from an earlier evening.
## It may have been damaged since it was written, so this looks again.
func _should_become_copy() -> bool:
	var newest := file.find()
	if newest == "":
		return false
	var saved := _look_into(newest, 0)
	return saved != null and saved.problem == SavedMarket.Problem.NONE and saved.market_seed == evenings.market_seed \
			and saved.number < evenings.number and _make_room_for_copy(saved.market_seed)


## A copy of another market, or from a newer game, is set aside: it must not be
## taken for this one's, nor be lost. Returns whether the copy may be replaced.
func _make_room_for_copy(market_seed: int) -> bool:
	if not file.has_copy():
		return true
	var older := _look_into(file.copy_path(), 0)
	if older == null:
		return false
	if older.problem == SavedMarket.Problem.DAMAGED or (older.problem == SavedMarket.Problem.NONE and older.market_seed == market_seed):
		return true
	return file.set_aside(file.copy_path()) != ""


## Whether there is a market to lose.
func has_begun() -> bool:
	return evenings.number > 1 or layout.size != Land.SMALLEST or not layout.items().is_empty()


## Back to an empty lot of the smallest size.
func start_over(market_seed: int) -> void:
	if evenings.is_arranging():
		_use(SavedMarket.new(market_seed))
		_copy_must_go = true
		keep_up()


func _use(saved: SavedMarket) -> void:
	layout.become(saved.layout)
	evenings.carry_on(saved.number, saved.crowd, saved.market_seed)
	purse.add(saved.money - purse.money)


func _state() -> Array:
	return [layout.version, purse.money, evenings.number, evenings.crowd, evenings.market_seed]
