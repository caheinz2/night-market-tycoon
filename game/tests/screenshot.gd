extends SceneTree
## Saves a picture of the main scene. Use tools/screenshot.sh.

const SampleNights := preload("res://tests/sample_nights.gd")
const SampleMarket := preload("res://tests/sample_market.gd")
const SampleCatalogue := preload("res://tests/sample_catalogue.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if "sixteen" in args:
		SampleCatalogue.use()  # The toolbar is filled as soon as the scene is made.
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var folder := DirAccess.create_temp("market")
	if "damaged" in args or "older" in args:
		# Never the player's own, which this scene doesn't touch by itself.
		main.auto_save.file = MarketFile.new(folder.get_current_dir().path_join("market.json"))
		FileAccess.open(main.auto_save.file.path, FileAccess.WRITE).store_string("{\"version\": 1, \"even")
	if "older" in args:
		var older := SavedMarket.new(1)
		older.layout = SampleNights.first_market().layout
		older.number = 12
		FileAccess.open(main.auto_save.file.copy_path(), FileAccess.WRITE).store_string(older.to_text())
	root.add_child(main)
	await process_frame
	var frames := 30
	var random_seed := 1
	var is_timed := false
	for arg in args.slice(1):
		if arg in ["sixteen", "damaged", "older"]:
			pass
		elif arg == "start-over":
			await process_frame
			main.night_ui.start_over_button.pressed.emit()
		elif arg == "sample":
			SampleMarket.fill(main.layout, main.lot)
		elif arg == "later":
			SampleMarket.fill(main.layout, main.lot, [&"taiyaki", &"shooting", &"toys"])
		elif arg == "last":
			SampleMarket.fill(main.layout, main.lot, [&"ice", &"plants", &"ice"])
		elif arg == "eight":
			main.layout.grow(Land.LARGEST)
			SampleMarket.fill_eight(main.layout, main.lot)
		elif arg == "market":
			SampleMarket.fill_market(main.layout, main.lot)
		elif arg == "decorated":
			SampleMarket.fill_market(main.layout, main.lot)
			SampleMarket.decorate(main.layout, main.lot)
		elif arg == "plain":
			for part in main.get_children():
				if part is CanvasLayer:
					part.visible = false
			main.crowd.visible = false  # Only the symbols: people stand among the things.
		elif arg == "unlit":
			for item in main.layout.items():
				if item.type.kind == ItemType.Kind.LIGHT:
					main.layout.remove(item.id)
			main.lot.show_layout(main.layout)
		elif arg.begins_with("lot="):
			var size := arg.trim_prefix("lot=").split("x")
			main.layout.grow(Vector2i(int(size[0]), int(size[1])))
		elif arg == "lanes":
			for item in SampleNights.large_and_crammed()[1].layout.items():
				main.layout.place(item.type.id, item.cell, item.facing)
			main.lot.show_layout(main.layout)
		elif arg.begins_with("money="):
			main.purse.add(int(arg.trim_prefix("money=")) - main.purse.money)
		elif arg == "first":
			_buy(main, SampleNights.first_market())
		elif arg == "dark":
			_buy(main, SampleNights.dark_corner())
		elif arg.begins_with("corner="):
			for item in SampleNights.corner()[int(arg.trim_prefix("corner="))].layout.items():
				main.layout.place(item.type.id, item.cell, item.facing)
			main.lot.show_layout(main.layout)
		elif arg.begins_with("evenings="):
			for i in int(arg.trim_prefix("evenings=")):
				if i > 0:
					main.evenings.go_on()
				_run_night(main, random_seed + i, 300.0)
		elif arg.begins_with("facing="):
			for item in SampleNights.facing()[int(arg.trim_prefix("facing="))].layout.items():
				main.layout.place(item.type.id, item.cell, item.facing)
			main.lot.show_layout(main.layout)
		elif arg == "go-on":
			main.evenings.go_on()
		elif arg.begins_with("seed="):
			random_seed = int(arg.trim_prefix("seed="))
		elif arg.begins_with("crowd="):
			main.evenings.crowd = int(arg.trim_prefix("crowd="))
		elif arg.begins_with("night="):
			_run_night(main, random_seed, float(arg.trim_prefix("night=")))
		elif arg == "people":
			_show_people(main, random_seed)
		elif arg == "previews":
			SampleMarket.add_previews(main.lot)
		elif arg.begins_with("key="):
			var key := InputEventKey.new()
			key.keycode = OS.find_keycode_from_string(arg.trim_prefix("key="))
			key.physical_keycode = key.keycode
			key.pressed = true
			root.push_input(key)
		elif arg.begins_with("point=") or arg.begins_with("click="):
			await process_frame  # Lets the camera and the interface settle.
			var spot := arg.get_slice("=", 1).split_floats(",")
			var on_lot := IsoGrid.point_to_screen(Vector2(spot[0], spot[1]))
			_mouse(main.lot.get_global_transform_with_canvas() * on_lot, arg.begins_with("click="))
		elif arg.begins_with("tool="):
			await process_frame
			_mouse(main.build_ui.tools[StringName(arg.trim_prefix("tool="))].get_global_rect().get_center(), false)
		elif arg.begins_with("zoom="):
			main.camera.zoom_by(ViewCamera.step_of(int(arg.trim_prefix("zoom="))) - ViewCamera.step_of(main.camera.pixel_size), root.get_visible_rect().size / 2.0)
		elif arg.begins_with("cell="):
			var at := arg.trim_prefix("cell=").split_floats(",")
			main.camera.look_at_cell(Vector2(at[0], at[1]))
		elif arg == "time":
			is_timed = true
		elif arg.is_valid_int():
			frames = int(arg)
		else:
			printerr("unknown option: " + arg)
			quit(1)
			return
	for frame in frames:
		await process_frame
	if is_timed:
		await _time_frames(main)
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(args[0]))


## Prints how long a frame takes while everyone walks on: the middle one of many, as other
## programs make some of them late. Where there is no graphics card, the time that the
## processor spent on each says more on a busy machine.
func _time_frames(main: Node) -> void:
	const FRAMES := 60
	if main.night_run.paused:
		main.night_run.toggle_pause()
	var took: Array[float] = []
	var worked := _processor_time()
	for i in FRAMES:
		var started := Time.get_ticks_usec()
		await process_frame
		took.append((Time.get_ticks_usec() - started) / 1000.0)
	worked = _processor_time() - worked
	took.sort()
	print("a frame takes %.1f ms, the fastest quarter %.1f or less, and %.1f ms of the processor, with %d people" % [
			took[FRAMES / 2], took[FRAMES / 4], worked / FRAMES, main.crowd.people().size()])


## All that this program has used so far, in ms. Only on Linux.
func _processor_time() -> float:
	var file := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if file == null:
		return 0.0
	var numbers := file.get_line().get_slice(") ", 1).split(" ")
	return (int(numbers[11]) + int(numbers[12])) * 10.0


## Builds a sample the way a player would, for money.
func _buy(main: Node, sample: SampleNights.Sample) -> void:
	for item in sample.layout.items():
		if main.purse.pay(item.type.cost):
			main.layout.place(item.type.id, item.cell, item.facing)
	main.lot.show_layout(main.layout)


## Opens the market and stops it that many seconds in. Goes through every
## moment on the way, as people carry things and symbols from before.
func _run_night(main: Node, random_seed: int, seconds: float) -> void:
	const FRAME := 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	main.night_run.open(rng, main.evenings.extra_people())
	for i in roundi(seconds / FRAME):
		if main.evenings.summary == null:
			main._process(FRAME)
	main.night_run.toggle_pause()


## Thirty visitors on a plain ground in the evening light, each in every pose, from in front and behind.
func _show_people(main: Node, random_seed: int) -> void:
	const Pose := PersonArt.Pose
	const POSES: Array[Array] = [  # Pose, from in front, what they hold, and whether they take a bite.
		[Pose.STAND, true, &"", false], [Pose.STEP_LEFT, true, &"", false], [Pose.STEP_RIGHT, true, &"yakitori", false],
		[Pose.STAND, true, &"goldfish", false], [Pose.STAND, true, &"yakitori", true], [Pose.SIT, true, &"ramen", false],
		[Pose.SIT, true, &"ramen", true], [Pose.STAND, false, &"", false], [Pose.STEP_LEFT, false, &"", false],
		[Pose.STEP_RIGHT, false, &"goldfish", false], [Pose.STAND, false, &"yakitori", false], [Pose.SIT, false, &"ramen", false],
	]
	main.visible = false
	for part in main.get_children():
		if part is CanvasItem or part is CanvasLayer:
			part.visible = false
	main.set_process(false)
	EveningLight.show_sky(0.1)
	var sheet := Node2D.new()
	sheet.scale = Vector2.ONE * 2 / root.content_scale_factor
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var ground := ColorRect.new()
	ground.color = Color("6a5250")
	ground.size = root.get_visible_rect().size
	layer.add_child(ground)
	layer.add_child(sheet)
	for i in 30:
		var art := PersonArt.new(hash(random_seed * 1000 + i))
		for j in POSES.size():
			var figure := PersonFigure.new(art)
			figure.position = Vector2(16 + i * 31.5, 42 + j * 44 - (10 if POSES[j][0] == Pose.SIT else 0))
			figure.show_as(POSES[j][0], true, POSES[j][1], true, POSES[j][1], POSES[j][2], POSES[j][3])
			sheet.add_child(figure)
	PersonArt.show_colors()


func _mouse(at: Vector2, click: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)
	for pressed: bool in ([true, false] if click else []):
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		button.position = at
		root.push_input(button, true)
