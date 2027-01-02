extends RefCounted
## The crowd in the main scene, moved on by hand so that no real time passes.

const SampleMarket := preload("res://tests/sample_market.gd")
const Main := preload("res://scripts/main.gd")
const Doing := Visitor.Doing
const FRAME := 0.05

var _main: Main


func _open(random_seed := 3) -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_main.set_process(false)
	SampleMarket.fill_market(_main.layout, _main.lot)
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	_main.night_run.open(rng)


func test_a_night_looks_right_from_start_to_end() -> String:
	_open()
	var problem := _watch_a_night()
	_main.free()
	return problem


func _watch_a_night() -> String:
	var before: Dictionary[PersonView, Vector2] = {}
	var seen_hidden := false
	var seen_pair := false
	while _main.night_run.is_running():
		_main._process(FRAME)
		var night := _main.night_run.night
		if night == null:
			break
		var here: Dictionary[PersonView, Vector2] = {}
		for person in _main.crowd.people():
			var feet := person.position + person.foot
			here[person] = feet
			# A cell is 36 pixels long; the fastest walk is 1.6 cells a second,
			# a little more on the way in, and sitting down is a short hop.
			if before.has(person) and before[person].distance_to(feet) > 14.0:
				return "someone jumped %.1f pixels at %.2f s" % [before[person].distance_to(feet), night.time()]
		before = here
		var seats: Dictionary[Vector2i, bool] = {}
		for visitor in night.visitors:
			var person := _main.crowd.person(visitor.id)
			if person == null:
				return "nobody drawn for visitor %d" % visitor.id
			if visitor.doing == Doing.SITTING:
				var seat := Vector2i(visitor.item_id, person.seat)
				if seats.has(seat) or person.seat < 0:
					return "two people on one seat, at %.1f s" % night.time()
				seats[seat] = true
				seen_pair = seen_pair or seats.has(Vector2i(visitor.item_id, 1 - person.seat))
		if _main.crowd.board.shown.size() > SymbolBoard.MOST:
			return "too many symbols"
		for stall in _main.lot.stall_views():
			seen_hidden = seen_hidden or not stall.hidden_people.people.is_empty()
	if not seen_hidden or not seen_pair:
		return "the night never had anyone behind a stall, or two on a bench"
	for i in 100:
		_main._process(FRAME)
	if not _main.crowd.people().is_empty():
		return "%d people still drawn after the end" % _main.crowd.people().size()
	for stall in _main.lot.stall_views():
		if not stall.hidden_people.people.is_empty():
			return "an outline was left behind"
	return ""


func test_only_people_behind_a_stall_are_outlined_on_it() -> String:
	_open()
	var layout := _main.layout
	var stall := layout.standing_at(Vector2i(3, 9))
	var view := _main.lot.view_of(stall.id)
	var problem := ""
	for i in 1600:
		_main._process(FRAME)
		for person in view.hidden_people.people:
			var at: Vector2 = person._shown_at
			if at.x > 4.6 and at.y > 8.5 or at.y > 9.5:
				problem = "outlined someone in front, at %s" % at
	_main.free()
	return problem


## Heads turn to a stall when it is noticed, and to a lantern put down nearby.
func test_heads_turn_to_what_caught_their_eye() -> String:
	_open()
	var problem := _watch_heads()
	_main.free()
	return problem


func _watch_heads() -> String:
	var night := _main.night_run.night
	var turned := 0
	for i in 1200:
		var knew: Dictionary[int, Array] = {}
		for visitor in night.visitors:
			knew[visitor.id] = visitor.known.keys()
		_main._process(FRAME)
		for visitor in night.visitors:
			var person := _main.crowd.person(visitor.id)
			var fresh := visitor.known.keys().filter(func(id: int) -> bool: return not id in knew.get(visitor.id, []))
			if fresh.is_empty() or visitor.doing == Doing.SITTING:
				continue
			if person._glance_at != _main.layout.find(fresh[-1]).middle():
				return "someone noticed a stall and looked at %s" % person._glance_at
			turned += int(person._head.flip_h != person._body.flip_h
					or person._head.region_rect != person.art.head(person._looks_front, person.small).region)
	if turned < 10:
		return "only %d people looked" % turned
	for i in 60:
		_main._process(FRAME)
	var near := Vector2i(4, 8)
	_main.layout.place(&"lantern", near)
	_main.lot.show_layout(_main.layout)
	for i in 4:
		_main._process(FRAME)
	var looked := 0
	for visitor in night.visitors:
		var person := _main.crowd.person(visitor.id)
		if person._glance_left > 0.0 and person._glance_at == Vector2(near):
			looked += 1
			if visitor.pos.distance_to(Vector2(near)) > CrowdTuning.LANTERN_REACH + 0.5:
				return "someone looks at a lantern from %s, too far to see its light" % visitor.pos
	if looked == 0:
		return "nobody looked at the new lantern"
	for i in 40:
		_main._process(FRAME)
	for visitor in night.visitors:
		var person := _main.crowd.person(visitor.id)
		if person._glance_left > 0.0 and person._glance_at == Vector2(near):
			return "someone never looks away"
	return ""


func test_a_turned_head_leaves_the_body_as_it_was() -> String:
	for i in 20:
		var figure := PersonFigure.new(PersonArt.new(i))
		figure.show_as(PersonArt.Pose.STAND, true, true, true, true)
		var body := [figure._body.region_rect, figure._body.offset, figure._body.flip_h]
		var ahead := [figure._head.region_rect, figure._head.flip_h]
		var problem := ""
		for right: bool in [true, false]:
			for front: bool in [true, false]:
				figure.show_as(PersonArt.Pose.STAND, true, true, right, front)
				if [figure._body.region_rect, figure._body.offset, figure._body.flip_h] != body:
					problem = "the body changed too"
				if ([figure._head.region_rect, figure._head.flip_h] == ahead) != (right and front):
					problem = "the head didn't turn"
		figure.free()
		if problem != "":
			return problem
	return ""


func test_people_sort_right_beside_a_stall() -> String:
	for facing in 4:
		var layout := MarketLayout.new()
		var id := layout.place(&"ramen", Vector2i(6, 9), facing)
		var cells := layout.find(id).cells()
		var stall_y := ItemView.sort_y(cells)
		var low := Vector2(cells[0]) - Vector2(0.5, 0.5)
		var high := Vector2(cells[-1]) + Vector2(0.5, 0.5)
		for x in range(45, 90, 2):
			for y in range(75, 115, 2):
				var at := Vector2(x, y) / 10.0
				var in_front := at.x >= high.x or at.y >= high.y
				var behind := at.x <= low.x or at.y <= low.y
				# Off to one side they are apart on screen, so either will do.
				if in_front == behind:
					continue
				if (PersonView.sort_y(at, layout) > stall_y) != in_front:
					return "facing %d, wrong at %s" % [facing, at]
	return ""


func test_symbols_are_drawn_over_stalls_and_previews() -> String:
	_open()
	var preview := _main.lot.add_item(&"ramen", Vector2i(0, 0), 0, ItemView.Preview.FITS)
	var over := _main.crowd.z_index > preview.z_index and _main.crowd.get_parent() == _main.lot
	_main.free()
	return "" if over else "something could cover a symbol"


## From the start, and for people who come later, not only once the view is zoomed.
func test_people_use_the_pictures_that_suit_the_window() -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var before := root.size
	var problem := ""
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		_open()
		for i in 200:
			_main._process(FRAME)
		var small := _main.camera.shows_small()
		if small != (size.y == 720):
			problem = "the test needs a window for each set of pictures"
		if _main.crowd.people().is_empty():
			problem = "the test needs people"
		for person in _main.crowd.people():
			if person.small != small or person._body.texture != PersonArt.texture(small):
				problem = "the wrong pictures at %s" % size
		_main.free()
	root.size = before
	return problem


## Everything that can be seen at a glance. Shades of skin and hair don't count.
static func _looks_like(look: PersonLook) -> String:
	var has_sash := not (look.body.begins_with("shirt") or look.body.begins_with("student-boy") or look.body in ["child-shorts", "child-hoops", "child-jinbei", "elder-man"])
	return " ".join([look.body, look.head, look.colors["top"], look.colors["accent"], look.colors["bottom"], look.colors["sash"] if has_sash else ""])


## It is up to chance, as everyone's looks come from their own seed, so once in a while there
## may be three. That should stay under one picture in a hundred.
func test_no_more_than_two_of_forty_look_the_same() -> String:
	var three_alike := PackedStringArray()
	for crowd in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = crowd
		var count: Dictionary[String, int] = {}
		for i in 40:
			var seen := _looks_like(PersonLook.new(hash(rng.randi())))
			count[seen] = count.get(seen, 0) + 1
			if count[seen] == 3:
				three_alike.append(seen)
	return "" if three_alike.size() <= 2 else "three people like this: " + "; ".join(three_alike)


func test_all_kinds_of_people_come() -> String:
	var count: Dictionary[PersonLook.Who, int] = {}
	var children := 0
	for i in 1000:
		var look := PersonLook.new(hash(i))
		count[look.who] = count.get(look.who, 0) + 1
		children += int(look.is_child())
	for who: PersonLook.Who in PersonLook.Who.values():
		if count.get(who, 0) < 25:
			return "only %d in 1000 are %s" % [count.get(who, 0), PersonLook.Who.keys()[who]]
	return "" if children < 250 else "%d in 1000 are children" % children


func test_the_same_seed_brings_the_same_person() -> String:
	for i in 30:
		var once := PersonLook.new(i)
		var again := PersonLook.new(i)
		if [once.body, once.head, once.colors] != [again.body, again.head, again.colors]:
			return "seed %d looked like someone else" % i
	return ""


func test_children_are_smaller_than_grown_ups() -> String:
	var tallest_child := 0.0
	var shortest_other := INF
	for i in 300:
		var art := PersonArt.new(hash(i))
		var neck := -art.body(PersonArt.Pose.STAND, PersonArt.Arm.DOWN, true, false).head.y
		if art.look.is_child():
			tallest_child = maxf(tallest_child, neck)
		else:
			shortest_other = minf(shortest_other, neck)
	return "" if tallest_child < shortest_other * 0.9 else "a child of %d beside someone of %d" % [tallest_child, shortest_other]


func test_every_picture_of_a_person_is_there() -> String:
	for small: bool in [false, true]:
		var whole := Rect2(Vector2.ZERO, PersonArt.texture(small).get_size())
		for wear in PersonLook.wears():
			for head: String in wear.heads:
				var art := PersonArt.new(0)
				art.look.body = wear.body
				art.look.head = head
				for front: bool in [true, false]:
					if not whole.encloses(art.head(front, small).region):
						return "no picture of the head " + head
					for pose: PersonArt.Pose in PersonArt.Pose.values():
						for arm: PersonArt.Arm in PersonArt.Arm.values():
							if not whole.encloses(art.body(pose, arm, front, small).region):
								return "no picture of the body " + wear.body
		for type in Catalogue.all():
			if type.is_stall() and PaintedArt.picture("held-" + type.id, small) == null:
				return "nothing to carry from %s" % type.name
	for use in PersonLook.new(0).colors:
		if not use in ArtPeople.SLOTS:
			return "no cloth is painted as " + use
	return ""


## People share one table of colours, so nobody may get those of someone else who is still there.
func test_everyone_keeps_their_own_colours() -> String:
	var most := Land.most_visitors(Land.LARGEST)
	if PersonArt.ROWS < most * 2:
		return "only %d rows for %d visitors" % [PersonArt.ROWS, most]
	var all: Array[PersonArt] = []
	for i in most:
		all.append(PersonArt.new(hash(i)))
	@warning_ignore("integer_division")
	var column := ArtPeople.SLOTS.find("top") * ArtPeople.STEP + ArtPeople.TONES / 2
	for art in all:
		var painted := PersonArt._table.get_pixel(column, roundi(art.tint(false).r * PersonArt.ROWS))
		@warning_ignore("integer_division")
		var wanted := PersonArt.tones(art.look.colors["top"])[ArtPeople.TONES / 2]
		if absf(painted.r - wanted.r) + absf(painted.g - wanted.g) + absf(painted.b - wanted.b) > 0.02:
			return "someone wears the clothes of another"
	return ""


func test_the_crowd_responds_when_things_change_while_open() -> String:
	_open()
	var problem := _change_things()
	_main.free()
	return problem


func _change_things() -> String:
	var night := _main.night_run.night
	var busy: AttendedItem = null
	var bench_sitters: Array[Visitor] = []
	for i in 4000:
		_main._process(FRAME)
		for stall: AttendedItem in night._stalls.values():
			if stall.people.size() >= 3:
				busy = stall
		bench_sitters = night.visitors.filter(func(v: Visitor) -> bool: return v.doing == Doing.SITTING)
		if busy != null and busy.people.size() >= 3 and not bench_sitters.is_empty():
			break
	if busy == null or busy.people.size() < 3 or bench_sitters.is_empty():
		return "the test needs a queue, and someone sitting"
	# While paused nothing moves, not even when a bench under someone goes.
	_main.night_run.toggle_pause()
	for item in _main.layout.items():
		if item.type.kind == ItemType.Kind.SEAT:
			_main.layout.remove(item.id)
	_main.layout.remove(busy.id)
	_main.build_input.refresh()
	var sitter := _main.crowd.person(bench_sitters[0].id)
	var sat_at := sitter.rect()
	_main._process(FRAME)
	if sitter.rect() != sat_at:
		return "someone moved during a pause"
	_main.night_run.toggle_pause()
	for i in 10:
		_main._process(FRAME)
	for visitor in night.visitors:
		if visitor.item_id == busy.id:
			return "someone still queues at a stall that is gone"
	for visitor in bench_sitters:
		var person := _main.crowd.person(visitor.id)
		if person != null and person.seat >= 0:
			return "someone still sits on a bench that is gone"
	return ""


func test_buttons_and_keys_run_the_night() -> String:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	var problem := await _press_everything()
	_main.free()
	return problem


func _press_everything() -> String:
	var night_run := _main.night_run
	var ui := _main.night_ui
	await _frames()
	_click(ui.open_button.get_global_rect().get_center())
	await _frames()
	if not night_run.is_running() or ui.open_button.is_visible_in_tree():
		return "the button didn't open the market"
	_key(KEY_C)
	if night_run.speed != 4:
		return "C didn't choose 4×"
	_key(KEY_SPACE)
	await _frames()
	if not night_run.paused or not ui.pause_button.button_pressed:
		return "Space didn't pause"
	_click(ui.speed_buttons[2].get_global_rect().get_center())
	if night_run.paused or night_run.speed != 2:
		return "the 2× button didn't resume at 2×"
	_click(ui.pause_button.get_global_rect().get_center())
	if not night_run.paused:
		return "the pause button didn't pause"
	# The key in W's place, which French keyboards label Z, moves the view.
	_key(KEY_Z, KEY_W)
	if not night_run.paused:
		return "moving the view on a French keyboard changed the speed"
	# Building goes on as before.
	_key(KEY_4)
	_main.camera.zoom_by(2, Vector2.ZERO)
	_main.camera.look_at_cell(Vector2.ZERO)
	await _frames()
	for part: Control in [ui.controls, ui.status]:
		# In the margin around it, from where the note would start behind it.
		var box := part.get_global_rect()
		_move_mouse(box.position + Vector2(-20, 5) if part == ui.controls else Vector2(box.position.x + 20, 2))
		await _frames()
		if not _main.build_ui.note.visible:
			return "the test needs spots off the lot beside both panels"
		for other: Control in [ui.controls, ui.status]:
			if _main.build_ui.note.get_global_rect().intersects(other.get_global_rect()):
				return "the note is under a panel at the top"
	_main.camera.look_at_cell(Vector2(5, 5))
	await _frames()
	_click(_main.lot.get_global_transform_with_canvas() * IsoGrid.point_to_screen(Vector2(4, 4)))
	if _main.layout.standing_at(Vector2i(4, 4)) == null:
		return "nothing could be placed while open"
	var sizes: Dictionary[Vector2, bool] = {}
	for button: Button in [ui.pause_button] + ui.speed_buttons.values():
		sizes[button.size] = true
	return "" if sizes.size() == 1 else "the buttons differ in size: %s" % [sizes.keys()]


func _frames() -> void:
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _move_mouse(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	(Engine.get_main_loop() as SceneTree).root.push_input(motion, true)


func _click(at: Vector2) -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	_move_mouse(at)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		root.push_input(event, true)


func _key(code: Key, physical := code) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = physical
	event.pressed = true
	(Engine.get_main_loop() as SceneTree).root.push_input(event)


func test_a_shadow_stays_on_the_ground_while_someone_sits_down() -> String:
	var layout := MarketLayout.new()
	var bench := layout.place(&"bench", Vector2i(5, 5), Facing.DOWN_LEFT)
	var visitor := Visitor.new(1, 1, 0.0)
	visitor.pos = Vector2(5, 6)
	var person := PersonView.new(visitor)
	person.take_step(visitor, layout)
	person.show_at(1.0, 10.0, layout)
	var problem := "" if person.shadow_strength() == 1.0 else "someone standing has no full shadow"
	visitor.doing = Visitor.Doing.SITTING
	visitor.item_id = bench
	person.seat = 0
	person.take_step(visitor, layout)
	for between: float in [0.25, 0.75, 1.0]:
		person.show_at(between, 0.0, layout)
		var spot := IsoGrid.point_to_screen(person._shown_at)
		if person.on_ground().distance_to(spot) > 0.01:
			problem = "the shadow is at %s instead of %s" % [person.on_ground(), spot]
		if absf(person.shadow_strength() - (1.0 - between)) > 0.01:
			problem = "%d%% seated, the shadow shows at %.2f" % [between * 100, person.shadow_strength()]
	person.free()
	return problem


## Someone who looks the other way is the same picture mirrored, and has to be lit from the other side too.
func test_mirrored_people_are_lit_as_mirrored() -> String:
	var figure := PersonFigure.new(PersonArt.new(1))
	var problem := ""
	for right: bool in [true, false]:
		figure.show_as(PersonArt.Pose.STAND, right, true, not right, true, &"yakitori")
		if figure._body.flip_h == right or (figure._body.self_modulate.g > 0.5) == right:
			problem = "a body facing %s has its light the wrong way round" % ("right" if right else "left")
		if figure._head.flip_h != right or (figure._head.self_modulate.g > 0.5) != right:
			problem = "a head turned the other way is lit like its body"
		if figure._held.material != (EveningLight.standing() if right else EveningLight.standing_mirrored()):
			problem = "what they hold is lit the wrong way round"
	figure.free()
	return problem
