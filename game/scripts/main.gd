extends Node2D
## The lot at dusk, what surrounds it, the tools to arrange it and the nights
## when it is open.

## The smallest window the interface fits in, at one window pixel to its unit.
const SMALLEST_WINDOW := Vector2i(640, 360)

var layout := MarketLayout.new()
var purse := Purse.new()
var builder := Builder.new(layout, purse)
var lot := LotView.new()
var camera := ViewCamera.new()
var build_input := BuildInput.new(builder, lot)
var night_run := NightRun.new(layout)
var evenings := Evenings.new(purse, night_run, randi())
var build_ui := BuildUi.new(builder, build_input, evenings)
var crowd := CrowdView.new(lot, layout)
## Without a file unless this is the game itself, so that tests and pictures
## can't touch the player's market. They may set one before adding the scene.
var auto_save := AutoSave.new(layout, purse, evenings, null)
var night_ui := NightUi.new(evenings, auto_save)
var summary_ui := SummaryUi.new(evenings)
var message_ui := MessageUi.new()
var land_view := LandView.new()
var land_ui := LandUi.new(builder, evenings, lot, land_view)

var _behind := Surroundings.new(false, layout.size)
var _in_front := Surroundings.new(true, layout.size)
# How late it is there, in seconds after the market opened.
var _town_time := 0.0


func _ready() -> void:
	var window := get_window()
	window.min_size = SMALLEST_WINDOW
	window.size_changed.connect(_fit_window)
	_fit_window()
	camera.covered_below = BuildUi.BAR_HEIGHT + BuildUi.MARGIN
	add_child(_behind)
	add_child(land_view)
	add_child(lot)
	EveningLight.show_layout(layout)
	var gate := GateView.new()
	lot.things.add_child(gate)
	add_child(_in_front)
	camera.detail_changed.connect(lot.show_detail)
	camera.detail_changed.connect(_behind.show_detail)
	camera.detail_changed.connect(_in_front.show_detail)
	camera.detail_changed.connect(gate.show_detail)
	camera.detail_changed.connect(crowd.show_detail)
	add_child(camera)
	add_child(build_input)
	add_child(land_ui)
	land_ui.wanted.connect(_ask_to_buy)
	add_child(build_ui)
	lot.add_child(crowd)
	add_child(night_ui)
	add_child(summary_ui)
	add_child(message_ui)
	land_ui.makes_way_for = [build_ui.panel]
	crowd.covered_above = NightUi.HEIGHT + 2 * BuildUi.MARGIN
	build_ui.top_panels = [night_ui.status, night_ui.controls]
	night_run.stepped.connect(crowd.take_step)
	# A path still being painted would go on under the summary.
	night_run.ended.connect(func(_night: MarketNight) -> void: builder.release())
	night_ui.start_over_wanted.connect(_ask_to_start_over)
	if auto_save.file == null and get_tree().current_scene == self:
		auto_save.file = MarketFile.new(_file_to_use())
	var trouble := auto_save.carry_on()
	builder.let_go()
	_fit_lot()
	if trouble != "":
		message_ui.tell(trouble)


func _process(delta: float) -> void:
	_fit_lot()
	var passed := night_run.advance(delta)
	var seconds := 0.0 if night_run.paused else delta
	crowd.show_frame(night_run.between_steps(), passed, seconds)
	# It stays night under the summary, until the next evening begins.
	_show_town(passed)
	lot.show_evening(1.0 if evenings.summary != null else 1.0 - night_run.left(), night_run.is_running(), seconds)
	auto_save.keep_up()


## Around the lot the night goes on for as long as the summary is up, and waits while the
## player is arranging.
func _show_town(passed: float) -> void:
	if night_run.is_running():
		_town_time = night_run.night.time() + night_run.between_steps() * CrowdTuning.STEP
	elif evenings.summary != null:
		_town_time += passed
	else:
		_town_time = 0.0
	_behind.show_evening(_town_time, evenings.number, passed)
	_in_front.show_evening(_town_time, evenings.number, passed)


## The last change may have come since the last frame.
func _exit_tree() -> void:
	auto_save.keep_up(true)


## Brings everything around the lot in line with its size.
func _fit_lot() -> void:
	if camera.lot_size != layout.size:
		_behind.show_lot(layout.size)
		_in_front.show_lot(layout.size)
		camera.show_lot(layout.size)


func _ask_to_buy(offer: Land.Offer) -> void:
	if not purse.can_afford(offer.cost):
		message_ui.tell("This land costs %s, and you have %s." % [Purse.yen(offer.cost), Purse.yen(purse.money)])
		return
	message_ui.ask("Buy this land for %s?\nThe lot grows to %d by %d cells, with room for a crowd of up to %d instead of %d. Land can't be sold again." % [
			Purse.yen(offer.cost), offer.size_then.x, offer.size_then.y,
			Land.most_visitors(offer.size_then), Land.most_visitors(layout.size)],
			"Buy it", "Not now", builder.buy_land.bind(offer))


func _ask_to_start_over() -> void:
	message_ui.ask("Start over with a small, empty lot, %s and the first evening?\nThis market and its %s will be gone for good." % [
			Purse.yen(Purse.TO_BEGIN_WITH), Purse.yen(purse.money)],
			"Start over", "Keep this market", _start_over)


func _start_over() -> void:
	builder.let_go()
	auto_save.start_over(randi())
	builder.let_go()  # Shows the empty lot.


## `-- save=<path>` after the other arguments keeps the market somewhere else,
## such as for tools/check.sh.
static func _file_to_use() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("save="):
			return arg.trim_prefix("save=")
	return MarketFile.PLAYERS_OWN


## Scales the interface by whole numbers and fills the window; Godot's own
## integer scaling leaves black bars. ViewCamera scales the picture by itself.
func _fit_window() -> void:
	get_window().content_scale_factor = interface_scale(get_window().size)


static func interface_scale(window: Vector2i) -> int:
	return maxi(1, mini(window.x / SMALLEST_WINDOW.x, window.y / SMALLEST_WINDOW.y))
