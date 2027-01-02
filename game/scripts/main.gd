extends Node2D
## The lot at dusk, what surrounds it, the tools to arrange it and the nights
## when it is open.

const LOT_SIZE := Vector2i(12, 12)
## The smallest window the interface fits in, at one window pixel to its unit.
const SMALLEST_WINDOW := Vector2i(640, 360)

var layout := MarketLayout.new(LOT_SIZE)
var purse := Purse.new()
var builder := Builder.new(layout, purse)
var lot := LotView.new()
var camera := ViewCamera.new()
var build_input := BuildInput.new(builder, lot)
var night_run := NightRun.new(layout)
var evenings := Evenings.new(purse, night_run, randi())
var build_ui := BuildUi.new(builder, build_input, evenings)
var crowd := CrowdView.new(lot, layout)
var night_ui := NightUi.new(evenings)
var summary_ui := SummaryUi.new(evenings)


func _ready() -> void:
	var window := get_window()
	window.min_size = SMALLEST_WINDOW
	window.size_changed.connect(_fit_window)
	_fit_window()
	camera.lot_size = LOT_SIZE
	camera.covered_below = BuildUi.BAR_HEIGHT + BuildUi.MARGIN
	var behind := Surroundings.new(false, LOT_SIZE)
	add_child(behind)
	add_child(lot)
	EveningLight.show_layout(layout)
	Surroundings.add_gate(lot.things)
	add_child(Surroundings.new(true, LOT_SIZE))
	camera.detail_changed.connect(lot.show_detail)
	camera.detail_changed.connect(behind.show_detail)
	add_child(camera)
	add_child(build_input)
	add_child(build_ui)
	lot.add_child(crowd)
	add_child(night_ui)
	add_child(summary_ui)
	crowd.covered_above = NightUi.HEIGHT + 2 * BuildUi.MARGIN
	build_ui.top_panels = [night_ui.status, night_ui.controls]
	night_run.stepped.connect(crowd.take_step)
	# A path still being painted would go on under the summary.
	night_run.ended.connect(func(_night: MarketNight) -> void: builder.release())


func _process(delta: float) -> void:
	var passed := night_run.advance(delta)
	var seconds := 0.0 if night_run.paused else delta
	crowd.show_frame(night_run.between_steps(), passed, seconds)
	# It stays night under the summary, until the next evening begins.
	lot.show_evening(1.0 if evenings.summary != null else 1.0 - night_run.left(), night_run.is_running(), seconds)


## Scales the interface by whole numbers and fills the window; Godot's own
## integer scaling leaves black bars. ViewCamera scales the picture by itself.
func _fit_window() -> void:
	get_window().content_scale_factor = interface_scale(get_window().size)


static func interface_scale(window: Vector2i) -> int:
	return maxi(1, mini(window.x / SMALLEST_WINDOW.x, window.y / SMALLEST_WINDOW.y))
