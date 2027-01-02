class_name LandUi
extends CanvasLayer
## A board on each piece of land for sale, with its price. Click one to buy it.
## Only between evenings, like everything that changes the market as a whole.

## The player wants to buy this.
signal wanted(offer: Land.Offer)

const BOARD := Vector2(76, 30)
## How far along its strip a board stands, in cells. Near the lot's side corners,
## as the words at the bottom right would cover the middle. It moves along if that
## is outside the window.
const ALONG := 1.5

var builder: Builder
var evenings: Evenings
var lot: LotView
var land_view: LandView
## While one of these shows, the boards don't: they would lie under it, and catch
## clicks meant for what is in hand.
var makes_way_for: Array[Control] = []
var boards: Array[Button] = []

var _offers: Array[Land.Offer] = []
var _offers_for := Vector2i.ZERO
var _prices: Array[Label] = []


func _init(p_builder: Builder, p_evenings: Evenings, p_lot: LotView, p_land_view: LandView) -> void:
	builder = p_builder
	evenings = p_evenings
	lot = p_lot
	land_view = p_land_view
	var screen := Control.new()
	screen.theme = BuildUi.make_theme()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	# One for each side that can grow.
	for i in 2:
		var board := BuildUi.action_button("", BOARD.x)
		board.custom_minimum_size = BOARD
		board.add_theme_stylebox_override("normal", BuildUi._box(BuildUi.PANEL, 2, LandView.ROPE))
		board.pressed.connect(func() -> void: wanted.emit(_offers[i]))
		screen.add_child(board)
		var rows := VBoxContainer.new()
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_theme_constant_override("separation", -2)
		rows.alignment = BoxContainer.ALIGNMENT_CENTER
		rows.set_anchors_preset(Control.PRESET_FULL_RECT)
		board.add_child(rows)
		var what := Label.new()
		what.text = "Land for sale"
		var price := Label.new()
		for label: Label in [what, price]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rows.add_child(label)
		_prices.append(price)
		boards.append(board)


## Every frame, because the view can move.
func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if builder.layout.size != _offers_for:
		_offers_for = builder.layout.size
		_offers = Land.offers(_offers_for)
	var pointed := -1
	var has_room := evenings.is_arranging() and not makes_way_for.any(func(part: Control) -> bool: return part.visible)
	for i in boards.size():
		boards[i].visible = i < _offers.size() and has_room
		if not boards[i].visible:
			continue
		_prices[i].text = Purse.yen(_offers[i].cost)
		_prices[i].add_theme_color_override("font_color",
				BuildUi.ACCENT if builder.purse.can_afford(_offers[i].cost) else BuildUi.TOO_MUCH)
		boards[i].position = _place_for(_offers[i])
		if boards[i].is_hovered():
			pointed = i
	land_view.show_offers(_offers, pointed)


## Where the board starts on screen: as near as can be to where it belongs, and
## whole. Without any such place on its strip, the strip is out of sight.
func _place_for(offer: Land.Offer) -> Vector2:
	var window := lot.get_viewport_rect().grow(-BuildUi.MARGIN)
	window.size.y -= BuildUi.BAR_HEIGHT + BuildUi.MARGIN
	var to_screen := lot.get_global_transform_with_canvas()
	var is_beyond := offer.cells.position.x > 0
	var length := offer.cells.size.y if is_beyond else offer.cells.size.x
	var across := (offer.cells.position.x if is_beyond else offer.cells.position.y) + (Land.STRIP - 1) / 2.0
	var first := Vector2.INF
	var along := ALONG
	while along <= length - ALONG:
		var cell := Vector2(across, along) if is_beyond else Vector2(along, across)
		var place := _beside_lot(to_screen * IsoGrid.point_to_screen(cell) - BOARD / 2.0, offer, to_screen)
		if window.encloses(Rect2(place, BOARD)):
			return place
		if first == Vector2.INF:
			first = place
		along += 0.25
	return first


## Zoomed out, a board is wider than its strip. Moves it away from the lot until it
## leaves all of that free to click.
func _beside_lot(place: Vector2, offer: Land.Offer, to_screen: Transform2D) -> Vector2:
	var is_beyond := offer.cells.position.x > 0
	var inner := place if is_beyond else place + Vector2(BOARD.x, 0)
	var at := IsoGrid.screen_to_point(to_screen.affine_inverse() * inner)
	var missing := maxf(0.0, offer.cells.position.x - 0.4 - at.x if is_beyond else offer.cells.position.y - 0.4 - at.y)
	# One step to the side on screen is 1 / TILE_SIZE.x of a cell.
	place.x += missing * IsoGrid.TILE_SIZE.x * to_screen.get_scale().x * (1.0 if is_beyond else -1.0)
	return place.round()
