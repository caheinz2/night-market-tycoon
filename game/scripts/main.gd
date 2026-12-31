extends Node2D
## The lot at dusk, what surrounds it, and the tools to arrange it.

const LOT_SIZE := Vector2i(12, 12)
## The smallest picture the game is designed for, in art pixels.
const BASE_SIZE := Vector2i(640, 360)

var layout := MarketLayout.new(LOT_SIZE)
var builder := Builder.new(layout)
var lot := LotView.new()
var camera := ViewCamera.new()
var build_input := BuildInput.new(builder, lot)
var build_ui := BuildUi.new(builder, build_input)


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


## Scales by whole numbers to keep pixels square, and fills what is left of the
## window with more of the scene. Godot's own integer scaling leaves black bars.
func _fit_window() -> void:
	get_window().content_scale_factor = window_scale(get_window().size)


static func window_scale(window: Vector2i) -> int:
	return maxi(1, mini(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y))
