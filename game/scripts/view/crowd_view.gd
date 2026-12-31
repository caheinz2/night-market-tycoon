class_name CrowdView
extends Node2D
## Shows the visitors of a night on the lot, and draws their reactions above
## everything that stands there. Belongs in a LotView.

const RISES := 3.0

var board := SymbolBoard.new()

var _lot: LotView
var _layout: MarketLayout
var _people: Dictionary[int, PersonView] = {}
var _leaving: Array[PersonView] = []
var _had_symbols := false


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
			_people[visitor.id] = person
			_lot.things.add_child(person)
		_give_seat(person, visitor)
		person.take_step(visitor, _layout)
	for event in night.take_events():
		var person: PersonView = _people.get(event.visitor_id)
		if person == null:
			continue
		if event.kind == CrowdEvent.Kind.BOUGHT and night.tallies[event.item_id].type.kind == ItemType.Kind.GAME_STALL:
			person.win_fish()
		if person.is_shown():
			board.add(event.kind, event.visitor_id, person.above_head())
	for id: int in _people.keys():
		if not here.has(id):
			_people[id].walk_off()
			_leaving.append(_people[id])
			_people.erase(id)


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
	_show_hidden()
	board.pass_time(real_seconds)
	for symbol in board.shown:
		if _people.has(symbol.visitor_id):
			symbol.at = _people[symbol.visitor_id].above_head()
	if _had_symbols or not board.shown.is_empty():
		queue_redraw()
	_had_symbols = not board.shown.is_empty()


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


func _show_hidden() -> void:
	var everyone := people()
	var rects: Array[Rect2] = []
	for person in everyone:
		rects.append(person.rect())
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
		var at := symbol.at - Vector2(floorf(size.x / 2.0), size.y + rise - 2.0)
		draw_texture(texture, at, Color(1, 1, 1, fade))
