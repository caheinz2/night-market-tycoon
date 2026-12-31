extends Node2D
## The lot at dusk, what surrounds it, the tools to arrange it and the nights
## when it is open.

const LOT_SIZE := Vector2i(12, 12)
## The smallest picture the game is designed for, in art pixels.
const BASE_SIZE := Vector2i(640, 360)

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
	RenderingServer.set_default_clear_color(Surroundings.NIGHT)
	var window := get_window()
	window.min_size = BASE_SIZE
	window.size_changed.connect(_fit_window)
	_fit_window()
	camera.lot_size = LOT_SIZE
	add_child(Surroundings.new(false, LOT_SIZE))
	add_child(lot)
	Surroundings.add_gate(lot.things)
	add_child(Surroundings.new(true, LOT_SIZE))
	add_child(camera)
	add_child(build_input)
	add_child(build_ui)
	lot.add_child(crowd)
	add_child(night_ui)
	add_child(summary_ui)
	build_ui.top_panel = night_ui.panel
	night_run.stepped.connect(crowd.take_step)
	# A path still being painted would go on under the summary.
	night_run.ended.connect(func(_night: MarketNight) -> void: builder.release())


func _process(delta: float) -> void:
	var passed := night_run.advance(delta)
	crowd.show_frame(night_run.between_steps(), passed, 0.0 if night_run.paused else delta)


## Scales by whole numbers to keep pixels square, and fills what is left of the
## window with more of the scene. Godot's own integer scaling leaves black bars.
func _fit_window() -> void:
	get_window().content_scale_factor = window_scale(get_window().size)


static func window_scale(window: Vector2i) -> int:
	return maxi(1, mini(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y))
