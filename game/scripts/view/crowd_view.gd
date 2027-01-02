class_name CrowdView
extends Node2D
## Shows the visitors of a night on the lot, and draws their reactions above
## everything that stands there. Belongs in a LotView.

const RISES := 6.0
## In units of the lot. Never smaller than SIGN_LEAST, in units of the interface.
const SIGN_SIZE := 16
const SIGN_LEAST := 8
const SIGN_COLOR := Color("ffe070")

const TURNS_HEADS: Array[CrowdEvent.Kind] = [
	CrowdEvent.Kind.NOTICED, CrowdEvent.Kind.LOOKED_UP, CrowdEvent.Kind.HEARD, CrowdEvent.Kind.CHEERED, CrowdEvent.Kind.REFRESHED,
]

var board := SymbolBoard.new()
## The height of what covers the top of the window, in units of the interface.
var covered_above := 0.0

var _lot: LotView
var _layout: MarketLayout
var _people: Dictionary[int, PersonView] = {}
var _leaving: Array[PersonView] = []
var _had_symbols := false
# Whether to use the pictures for small windows.
var _small := false
# By stall: what its last sale brought the market, and for how long it shows.
var _sales: Dictionary[int, Sale] = {}


class Sale:
	var share: int
	var age := 0.0


func _init(lot: LotView, layout: MarketLayout) -> void:
	_lot = lot
	_layout = layout
	# Over the stalls and over the preview of one.
	z_index = 2


## Takes in what one step of the night changed.
func take_step(night: MarketNight) -> void:
	var here: Dictionary[int, bool] = {}
	for visitor in night.visitors:
		here[visitor.id] = true
		var person: PersonView = _people.get(visitor.id)
		if person == null:
			person = PersonView.new(visitor)
			person.small = _small
			_people[visitor.id] = person
			_lot.things.add_child(person)
		_give_seat(person, visitor)
		person.take_step(visitor, _layout)
	for event in night.take_events():
		if event.kind == CrowdEvent.Kind.BOUGHT:
			_sales[event.item_id] = Sale.new()
			_sales[event.item_id].share = Purse.share_of(night.tallies[event.item_id].type.sells_at)
		var person: PersonView = _people.get(event.visitor_id)
		if person == null:
			continue
		if event.kind == CrowdEvent.Kind.BOUGHT and night.tallies[event.item_id].type.kind != ItemType.Kind.FOOD_STALL:
			person.keep(night.tallies[event.item_id].type.id)
		if event.kind in TURNS_HEADS:
			var item := _layout.find(event.item_id)
			if item != null:
				person.glance_at(item.middle())
		if person.is_shown():
			board.add(event.kind, event.visitor_id, person.above_head())
	for id: int in _people.keys():
		if not here.has(id):
			_people[id].walk_off()
			_leaving.append(_people[id])
			_people.erase(id)


## Shows everyone with the pictures for small windows, or with the full ones, from the next frame on.
func show_detail(small: bool) -> void:
	_small = small
	for person in people():
		person.small = small


## Once a frame. `between` is how far it is to the next step, `night_seconds`
## what has passed for the people, and `real_seconds` for the player.
func show_frame(between: float, night_seconds: float, real_seconds: float) -> void:
	for person: PersonView in _people.values():
		person.show_at(between, night_seconds, _layout)
	for person: PersonView in _leaving.duplicate():
		person.show_at(1.0, night_seconds, _layout)
		if person.has_gone():
			_leaving.erase(person)
			person.free()
	PersonArt.show_colors()
	_show_shadows()
	_show_hidden()
	board.pass_time(real_seconds)
	for symbol in board.shown:
		if _people.has(symbol.visitor_id):
			symbol.at = _people[symbol.visitor_id].above_head()
	for id: int in _sales.keys():
		_sales[id].age += real_seconds
		# The stall can be removed right after a sale.
		if _sales[id].age >= SymbolBoard.SHOWN_FOR or _lot.view_of(id) == null:
			_sales.erase(id)
	var has_symbols := not board.shown.is_empty() or not _sales.is_empty()
	if _had_symbols or has_symbols:
		queue_redraw()
	_had_symbols = has_symbols


func person(visitor_id: int) -> PersonView:
	return _people.get(visitor_id)


## Everyone on screen, including those walking off after the night let them go.
func people() -> Array[PersonView]:
	var all: Array[PersonView] = _people.values()
	all.append_array(_leaving)
	return all


## Keeps each person at their end of the bench while someone else comes or goes.
func _give_seat(person: PersonView, visitor: Visitor) -> void:
	if visitor.doing != Visitor.Doing.SITTING:
		person.seat = -1
		person.bench_id = 0
	elif person.seat < 0:
		person.bench_id = visitor.item_id
		person.seat = 0
		for other: PersonView in _people.values():
			if other != person and other.bench_id == person.bench_id and other.seat == 0:
				person.seat = 1


## Whoever sits has none of their own: the bench throws one.
func _show_shadows() -> void:
	var spots := PackedVector2Array()
	var fades := PackedFloat32Array()
	for person in people():
		if person.shadow_strength() > 0.0:
			spots.append(person.on_ground())
			fades.append(person.shadow_strength())
	_lot.shadows.show_people(spots, fades)


func _show_hidden() -> void:
	var everyone := people()
	var rects: Array[Rect2] = []
	for person in everyone:
		rects.append(person.head_rect())
	for stall in _lot.stall_views():
		var behind: Array[PersonView] = []
		var cover := stall.picture_rect()
		for i in everyone.size():
			if everyone[i].position.y < stall.position.y and cover.intersects(rects[i]):
				behind.append(everyone[i])
		# Nearest last, so that a queue doesn't turn into a tangle of outlines.
		behind.sort_custom(func(a: PersonView, b: PersonView) -> bool: return a.position.y < b.position.y)
		stall.hidden_people.show_people(behind)


func _draw() -> void:
	for symbol in board.shown:
		var texture := SymbolArt.symbol(symbol.kind)
		var size := texture.get_size()
		var rise := minf(1.0, symbol.age / 0.15) * RISES
		var fade := clampf((SymbolBoard.SHOWN_FOR - symbol.age) / 0.25, 0.0, 1.0)
		var at := symbol.at - Vector2(floorf(size.x / 2.0), size.y + rise - 3.0)
		draw_texture(texture, at, Color(1, 1, 1, fade))
	for id in _sales:
		_draw_sale(_sales[id], _lot.view_of(id))


## How large the letters of a sign are, in units of the interface.
func sign_letters() -> int:
	return maxi(SIGN_LEAST, roundi(SIGN_SIZE * get_canvas_transform().get_scale().x))


## Where the middle of a sign's foot is, `progress` going from 0 to 1 as it rises
## from the roof. It stays below the panels at the top of the window, as long as
## the stall itself can be seen there.
func sign_spot(roof: Rect2, progress: float) -> Vector2:
	var clear := get_global_transform_with_canvas().affine_inverse() * Vector2(0, covered_above + sign_letters())
	var rising := roof.position.y + 8.0 - progress * 16.0
	return Vector2(roof.get_center().x, maxf(rising, minf(clear.y, roof.end.y))).round()


## What the market gets, rising from the roof of the stall.
func _draw_sale(sale: Sale, stall: ItemView) -> void:
	if stall == null:
		return
	# Drawn in units of the interface, so that the letters are sharp at any zoom.
	var zoom := get_canvas_transform().get_scale().x
	var letters := sign_letters()
	var font := ThemeDB.fallback_font
	var text := "+" + Purse.yen(sale.share)
	var roof := stall.picture_rect()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var progress := sale.age / SymbolBoard.SHOWN_FOR
	var at := sign_spot(roof, progress)
	var fade := clampf((1.0 - progress) * 4.0, 0.0, 1.0)
	draw_set_transform(at, 0.0, Vector2.ONE / zoom)
	var start := Vector2(roundf(-width / 2.0), 0)
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, maxi(4, letters / 2), Color(BuildUi.PANEL, fade))
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(SIGN_COLOR, fade))
	draw_set_transform(Vector2.ZERO)
