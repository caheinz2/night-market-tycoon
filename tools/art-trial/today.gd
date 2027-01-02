extends SceneTree
## The trial's corner drawn by the game itself, and the facts about it that the
## painter needs: who stands where, and the light at 19:40.
##
## godot --path game --script <this file> -- <absolute folder for the output>

const LOOK_AT := Vector2(96, 84)
const TIME := 100.0 / 180.0  # 19:40, in an evening from 18:00 to 21:00.
const BENCH := Vector2i(5, 4)
const HOUSE := Vector2i(6, -3)
const Outfit := PersonArt.Outfit
const Hair := PersonArt.Hair
const Pose := PersonArt.Pose

## Where, which way, pose, outfit, hair, child, grey, and what they carry.
const PEOPLE: Array[Array] = [
	[Vector2(2.35, 4.15), Vector2(0, -1), Pose.STAND, Outfit.YUKATA, Hair.BUN, false, false, &""],
	[Vector2(2.35, 4.85), Vector2(0, -1), Pose.STAND, Outfit.SHIRT, Hair.HAT, false, false, &""],
	[Vector2(2.30, 5.50), Vector2(0, -1), Pose.STAND, Outfit.SHIRT, Hair.SHORT, true, false, &""],
	[Vector2(7.25, 4.25), Vector2(0, -1), Pose.STAND, Outfit.SUIT, Hair.SHORT, false, false, &""],
	[Vector2(6.10, 5.20), Vector2(1, 0), Pose.STEP_LEFT, Outfit.YUKATA, Hair.BOB, false, false, &""],
	[Vector2(5.90, 6.05), Vector2(1, 0), Pose.STEP_RIGHT, Outfit.YUKATA, Hair.SHORT, false, false, &"yakitori"],
	[Vector2(4.78, 4.06), Vector2(0, 1), Pose.SIT, Outfit.SKIRT, Hair.BOB, false, false, &"ramen"],
	[Vector2(5.22, 4.06), Vector2(0, 1), Pose.SIT, Outfit.SHIRT, Hair.HAT, false, true, &"yakitori"],
	[Vector2(6.60, 7.60), Vector2(0, 1), Pose.STEP_LEFT, Outfit.YUKATA, Hair.BUN, true, false, &""],
	[Vector2(0.90, 6.10), Vector2(1, 0), Pose.STEP_RIGHT, Outfit.SUIT, Hair.HAT, false, false, &""],
]


func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var layout := MarketLayout.new()
	for x in 12:
		layout.place(&"path", Vector2i(x, 5))
		layout.place(&"path", Vector2i(x, 6))
	layout.place(&"yakitori", Vector2i(2, 3), Facing.DOWN_LEFT)
	layout.place(&"ramen", Vector2i(7, 3), Facing.DOWN_LEFT)
	layout.place(&"lantern", Vector2i(5, 3))
	layout.place(&"bench", BENCH, Facing.DOWN_LEFT)

	RenderingServer.set_default_clear_color(Surroundings.NIGHT)
	_draw_ground()
	_draw_house()
	var lot := LotView.new()
	root.add_child(lot)
	lot.show_layout(layout)
	for person: Array in PEOPLE:
		_add_person(lot, layout, person)
	for i in 40:
		lot.show_evening(TIME, true, 0.1)
	var camera := Camera2D.new()
	root.add_child.call_deferred(camera)
	var pixel_size := 1
	for arg in OS.get_cmdline_user_args().slice(1):
		pixel_size = int(arg)
	camera.zoom = Vector2.ONE * pixel_size
	camera.position = LOOK_AT

	var light := EveningLight.light_map(layout.size, MarketSenses.new(layout))
	light.save_png(folder + "/light.png")
	var sky := EveningLight.sky_at(TIME)
	print("sky %f %f %f" % [sky.r, sky.g, sky.b])
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(folder + "/today.png"))


## What is around the lot, without the fence, the gate and the other houses.
func _draw_ground() -> void:
	var canvas := Node2D.new()
	canvas.material = EveningLight.lying()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var tiles: Array[Array] = []
	for x in range(-18, 30):
		for y in range(-18, 30):
			var picture := GroundArt.tile(kind_at(Vector2i(x, y)), rng.randi() % 4)
			tiles.append([ImageTexture.create_from_image(picture.image), IsoGrid.cell_to_screen(Vector2i(x, y)) + GroundArt.OFFSET])
	canvas.draw.connect(func() -> void:
		for tile: Array in tiles:
			canvas.draw_texture(tile[0], tile[1]))
	root.add_child(canvas)


## As in Surroundings. The painter has the same.
static func kind_at(cell: Vector2i) -> GroundArt.Kind:
	if Rect2i(0, 0, 12, 12).has_point(cell):
		return GroundArt.Kind.DIRT
	if cell.x in [-1, -5]:
		return GroundArt.Kind.KERB
	if cell.x in [-2, -3, -4]:
		return GroundArt.Kind.STREET
	if cell.x < 0:
		return GroundArt.Kind.GRAVEL
	if cell.y == 13 or (cell.x == 13 and cell.y <= 12):
		return GroundArt.Kind.STREET
	if cell.y == -1 or cell.y == 12 or cell.x == 12:
		return GroundArt.Kind.GRASS
	return GroundArt.Kind.YARD


func _draw_house() -> void:
	var art := HomeArt.pictures(Facing.DOWN_LEFT)[0]
	var house := Sprite2D.new()
	house.texture = art.texture
	house.centered = false
	house.material = EveningLight.standing()
	house.position = IsoGrid.cell_to_screen(HOUSE)
	house.offset = art.offset
	root.add_child(house)


func _add_person(lot: LotView, layout: MarketLayout, person: Array) -> void:
	var art: PersonArt
	for random_seed in range(int(person[0].x * 100.0), 100000):
		art = PersonArt.new(random_seed)
		if art.outfit == person[3] and art.hair == person[4] and art.is_child == person[5] \
				and (art._colors["H"].get_luminance() > 0.4) == person[6]:
			break
	var at: Vector2 = person[0]
	var way: Vector2 = person[1]
	var sits: bool = person[2] == Pose.SIT
	var on_screen := IsoGrid.point_to_screen(at)
	var body := Sprite2D.new()
	body.centered = false
	body.material = EveningLight.standing()
	body.texture = art.picture(person[2], way.x + way.y > 0.0)
	body.flip_h = way.x < way.y
	var sort := IsoGrid.cell_to_screen(BENCH).y + 0.5 if sits else PersonView.sort_y(at, layout)
	body.position = Vector2(on_screen.x, sort)
	var height := body.texture.get_size().y
	body.offset = Vector2(-PersonArt.MIDDLE, on_screen.y - sort - height + 3.0 - (PersonView.SEAT_HEIGHT if sits else 0.0))
	lot.things.add_child(body)
	if person[7] != &"":
		var held := Sprite2D.new()
		held.centered = false
		held.material = EveningLight.standing()
		held.texture = SymbolArt.carried(person[7])
		var hand := Vector2(3 if body.flip_h else 13, height - 15.0)
		held.offset = body.offset + (hand - Vector2(held.texture.get_size().x / 2.0, 2.0)).floor()
		body.add_child(held)
