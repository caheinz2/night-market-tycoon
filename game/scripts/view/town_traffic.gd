class_name TownTraffic
extends Node2D
## Draws what moves along the street and the tracks: one of these for each lane, between what
## stands behind it and in front of it. Belongs in the far half of the Surroundings, and needs
## its material. TownEvening says who comes and when.

enum Kind { TRAIN, WALKERS, CYCLISTS }

## The middle of each lane, in cells as in IsoGrid.
const LANES: Dictionary[Kind, float] = {Kind.TRAIN: -10.0, Kind.WALKERS: -5.05, Kind.CYCLISTS: -2.7}
## Cells for half a turn of the pedals.
const PEDAL := 1.3
## Under someone who walks: half its width and how dark it is, as the visitors' own shadows aren't for here.
const SHADOW := 6.0
const SHADE := Color(0.06, 0.04, 0.12, 0.3)

var _kind: Kind
var _time := 0.0
var _evening := 0
var _lot := Land.SMALLEST
var _small := false
var _passers: Array[TownEvening.Passer] = []
# By their place in _passers. Only for those who walk.
var _figures: Dictionary[int, PersonFigure] = {}
var _was_empty := true


func _init(kind: Kind) -> void:
	_kind = kind
	y_sort_enabled = kind == Kind.WALKERS  # Two may meet.


## Shows the moment `time` seconds into the night.
func show_at(time: float, evening: int, lot: Vector2i, small: bool) -> void:
	if time == _time and evening == _evening and lot == _lot and small == _small:
		return
	if evening != _evening and _kind != Kind.TRAIN:
		_passers = TownEvening.passers(evening, _kind == Kind.CYCLISTS)
		for figure: PersonFigure in _figures.values():
			figure.queue_free()
		_figures.clear()
	_time = time
	_evening = evening
	_lot = lot
	_small = small
	if _kind == Kind.WALKERS:
		_show_walkers()
		queue_redraw()
	elif not (is_empty() and _was_empty):
		queue_redraw()
	_was_empty = is_empty()


func is_empty() -> bool:
	if _kind == Kind.TRAIN:
		return TownEvening.train_at(_time, _lot.y) == INF
	return not _passers.any(func(passer: TownEvening.Passer) -> bool: return passer.is_there(_time, _lot.y))


func _show_walkers() -> void:
	for i in _passers.size():
		var passer := _passers[i]
		if not passer.is_there(_time, _lot.y):
			if _figures.has(i):
				_figures[i].queue_free()
				_figures.erase(i)
			continue
		if not _figures.has(i):
			_figures[i] = PersonFigure.new(PersonArt.new(passer.random_seed))
			add_child(_figures[i])
		var figure := _figures[i]
		var y := passer.at(_time, _lot.y)
		var down := passer.speed > 0.0
		figure.small = _small
		figure.position = IsoGrid.point_to_screen(Vector2(LANES[_kind], y))
		# Their colours can't sink into the night, as they share the visitors' material.
		figure.modulate.a = 1.0 - Surroundings.darkness(Vector2(LANES[_kind], y), _lot)
		var pose := PersonView.WALKING[posmod(int(y / PersonView.STRIDE), PersonView.WALKING.size())]
		figure.show_as(pose, not down, down, not down, down)


func _draw() -> void:
	if _kind == Kind.WALKERS:
		for figure: PersonFigure in _figures.values():
			draw_set_transform(figure.position, 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, SHADOW, Color(SHADE, SHADE.a * figure.modulate.a))
		return
	if is_empty():
		return
	var sheet := Surroundings.sheet("town", _small)
	var pieces := Surroundings.Patchwork.new(sheet.get_size() / PaintedArt.detail(_small))
	if _kind == Kind.TRAIN:
		var front := TownEvening.train_at(_time, _lot.y)
		for car in range(TownEvening.CARS - 1, -1, -1):
			# A picture goes by the middle of its first cell, and the front is at the edge of the last.
			_add(pieces, "train-front-0" if car == 0 else "train-car-0", front - (car + 1) * TownEvening.CAR_LENGTH)
	else:
		var from_the_back := _passers.duplicate()
		from_the_back.sort_custom(func(a: TownEvening.Passer, b: TownEvening.Passer) -> bool: return a.at(_time, _lot.y) < b.at(_time, _lot.y))
		for passer: TownEvening.Passer in from_the_back:
			if passer.is_there(_time, _lot.y):
				var y := passer.at(_time, _lot.y)
				var turned := posmod(floori(y / PEDAL), 2) == 1
				_add(pieces, "cyclist%s-%d" % ["-later" if turned else "", 2 if passer.speed > 0.0 else 0], y)
	pieces.draw_on(self, sheet)


## Darker toward the end that is farther off, as a car is long.
func _add(pieces: Surroundings.Patchwork, art: String, y: float) -> void:
	var detail := PaintedArt.detail(_small)
	var outline := PaintedArt.town_outline(art, _small)
	var middle := IsoGrid.point_to_screen(Vector2(LANES[_kind], y))
	var at := (middle * detail).round() / detail + PaintedArt.town_offset(art, _small)
	var colors := PackedColorArray()
	var seen := false
	for corner in outline:
		var along := LANES[_kind] - (at.x + corner.x) / (IsoGrid.TILE_SIZE.x / 2.0)
		var nearness := 1.0 - Surroundings.darkness(Vector2(LANES[_kind], along), _lot)
		seen = seen or nearness > 0.0
		colors.append(Surroundings.standing_color(nearness, middle.y))
	if seen:
		pieces.add(outline, at, PaintedArt.town_area(art, _small).position, colors)
