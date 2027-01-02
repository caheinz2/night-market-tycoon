class_name AutoSave
extends RefCounted
## Keeps a market in a file without being asked, as it stands between evenings.
## Nothing is written from opening the market until going on from the summary, so
## closing the game then leads back to the start of that evening.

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


func _init(p_layout: MarketLayout, p_purse: Purse, p_evenings: Evenings, p_file: MarketFile) -> void:
	layout = p_layout
	purse = p_purse
	evenings = p_evenings
	file = p_file
	# The last change may have come in the same frame.
	evenings.opening.connect(keep_up.bind(true))


## Carries on with the market in the file. Returns what to tell the player, or
## "" if all is well.
func carry_on() -> String:
	if file == null or file.find() == "":
		return ""
	var text: Variant = file.read()
	if text == null:
		return "Your saved market could not be opened just now, so this is a new one that will not be saved; closing the game and starting it again may bring yours back."
	var saved := SavedMarket.from_text(text)
	if saved.problem == SavedMarket.Problem.NONE:
		_use(saved)
		_kept = _state()
		return ""
	var told := "Your saved market could not be read" if saved.problem == SavedMarket.Problem.DAMAGED \
			else "Your saved market is from a newer version of the game"
	var aside := file.set_aside()
	if aside == "":
		return told + ", and the file could not be moved out of the way, so this is a new one that will not be saved."
	print("Kept the saved market that could not be used as ", ProjectSettings.globalize_path(aside))
	return told + ", so this is a new one, and the old file is kept as \"%s\"." % aside.get_file()


## Writes the market down if it has changed since the last time. If that failed,
## it tries again after a while, or at once if this is the `last_chance`.
func keep_up(last_chance := false) -> void:
	if file == null or not evenings.is_arranging():
		return
	var waited := last_chance or Time.get_ticks_msec() - _tried_at >= TRY_AGAIN_AFTER
	if _state() == _kept and (file.is_up_to_date or not waited):
		return
	_kept = _state()
	_tried_at = Time.get_ticks_msec()
	var saved := SavedMarket.new(evenings.market_seed)
	saved.layout = layout
	saved.money = purse.money
	saved.number = evenings.number
	saved.crowd = evenings.crowd
	file.write(saved.to_text())


## Whether there is a market to lose.
func has_begun() -> bool:
	return evenings.number > 1 or layout.size != Land.SMALLEST or not layout.items().is_empty()


## Back to an empty lot of the smallest size.
func start_over(market_seed: int) -> void:
	if evenings.is_arranging():
		_use(SavedMarket.new(market_seed))
		keep_up()


func _use(saved: SavedMarket) -> void:
	layout.become(saved.layout)
	evenings.carry_on(saved.number, saved.crowd, saved.market_seed)
	purse.add(saved.money - purse.money)


func _state() -> Array:
	return [layout.version, purse.money, evenings.number, evenings.crowd, evenings.market_seed]
