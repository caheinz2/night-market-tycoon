extends SceneTree
## What each way of drawing costs in the game: painting when it opens, reading files
## instead, and drawing a busy lot.
##
## godot --path game --resolution 1920x1080 --script <this file> -- <folder from sprites.py>

const FRAMES := 60
## As in EveningLight, plus a second picture that says which way each pixel faces, the
## nearest lamps, and a table that brings every colour back to a small palette.
const LAMPLIT := "
uniform sampler2D faces : filter_nearest;
uniform sampler2D palette : filter_nearest;
uniform vec3 lamps[8];
uniform bool flat_ground = false;
varying vec2 spot;
varying vec2 foot_at;
void vertex() {
	vec2 foot = flat_ground ? (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy : MODEL_MATRIX[3].xy;
	spot = on_map(foot);
	foot_at = vec2(foot.y / 32.0 + foot.x / 64.0, foot.y / 32.0 - foot.x / 64.0);
}
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 lit = texel.rgb;
	if (!glows(texel.a)) {
		vec3 way = texture(faces, UV).xyz * 2.0 - 1.0;
		float here = 0.0;
		float open_ground = 0.0001;
		for (int i = 0; i < 8; i++) {
			vec3 to_lamp = vec3(lamps[i].xy - foot_at, 1.2);
			float away = length(to_lamp);
			float fade = max(0.0, 1.0 - length(to_lamp.xy) / 4.5);
			fade *= fade * lamps[i].z;
			here += fade * (0.25 * 1.2 / away + 0.75 * max(0.0, dot(way, to_lamp) / away));
			open_ground += fade * 1.2 / away;
		}
		float light = clamp(textureLod(light_map, spot, 0.0).r * min(1.9, here / open_ground), 0.0, 1.0);
		lit = texel.rgb * mix(sky, lamp, light);
	}
	vec3 cell = floor(clamp(lit, 0.0, 1.0) * 31.0 + 0.5);
	COLOR = vec4(textureLod(palette, (vec2(cell.r + cell.b * 32.0, cell.g) + 0.5) / vec2(1024.0, 32.0), 0.0).rgb, texel.a);
}"

var _folder: String


func _initialize() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	_measure_painting()
	for scale: int in [1, 2]:
		_measure_reading(scale)
	await process_frame
	for round in 2:
		await _measure_frames("today's shader, 64x32 tiles at 2x", 1, false)
		await _measure_frames("today's shader, 128x64 tiles at 1x", 2, false)
		await _measure_frames("lamplit, 128x64 tiles at 1x", 2, true)
	quit()


## The game paints its models when it opens. These are today's, also at double size. The
## trial's have about three times as many solids, so they would take longer.
func _measure_painting() -> void:
	var total := 0
	var solid := 0
	for make: Callable in [StallArt.yakitori, StallArt.ramen, StallArt.goldfish]:
		for facing in 4:
			var model: SolidModel = make.call().face(facing)
			var started := Time.get_ticks_usec()
			var image := model.paint().image
			total += Time.get_ticks_usec() - started
			solid += image.get_width() * image.get_height()
	print("painting today's 3 stalls, 4 facings, 64x32: %.0f ms for %d pixels" % [total / 1000.0, solid])
	# The same at double size, with every solid twice as large.
	total = 0
	solid = 0
	for make: Callable in [StallArt.yakitori, StallArt.ramen, StallArt.goldfish]:
		for facing in 4:
			var model: SolidModel = _doubled(make.call()).face(facing)
			var started := Time.get_ticks_usec()
			var image := model.paint().image
			total += Time.get_ticks_usec() - started
			solid += image.get_width() * image.get_height()
	print("the same at 128x64: %.0f ms for %d pixels" % [total / 1000.0, solid])


func _doubled(model: SolidModel) -> SolidModel:
	model.size *= 2.0
	for solid in model._solids:
		solid.low *= 2.0
		solid.high *= 2.0
		for i in solid.cuts.size():
			solid.cuts[i] = Plane(solid.cuts[i].normal, solid.cuts[i].d * 2.0)
	return model


func _measure_reading(scale: int) -> void:
	var started := Time.get_ticks_usec()
	var pixels := 0
	var files := 0
	for name in DirAccess.get_files_at(_folder):
		if name.ends_with("-%d.png" % scale) or name.ends_with("-%d-faces.png" % scale):
			var image := Image.load_from_file(_folder + "/" + name)
			ImageTexture.create_from_image(image)
			pixels += image.get_width() * image.get_height()
			files += 1
	var took := (Time.get_ticks_usec() - started) / 1000.0
	print("reading %d files of %dx: %.1f ms for %d pixels, so %.1f ms a million" % [files, scale, took, pixels, took / pixels * 1e6])


## A full lot: 12 stalls, 16 lanterns, 120 people, on one picture of ground.
func _measure_frames(name: String, scale: int, lamplit: bool) -> void:
	var layout := MarketLayout.new()
	for i in 16:
		layout.place(&"lantern", Vector2i(i % 4 * 3 + 1, i / 4 * 3 + 1))
	EveningLight.show_layout(layout)
	EveningLight.show_sky(0.55)
	var lot := Node2D.new()
	lot.scale = Vector2.ONE * 2.0 / scale
	lot.position = Vector2(960, 150)
	root.add_child(lot)
	var ground := Sprite2D.new()
	var image := Image.create_empty(960 * scale, 540 * scale, false, Image.FORMAT_RGBA8)
	image.fill(Color("8a6b52"))
	ground.texture = ImageTexture.create_from_image(image)
	ground.position = Vector2(0, 195) * scale
	if lamplit:
		var faces := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		faces.fill(Color(0.5, 0.5, 1.0))
		_pictures["ground-%d-faces" % scale] = ImageTexture.create_from_image(faces)
		ground.material = _lamplit_material("ground", scale)
		(ground.material as ShaderMaterial).set_shader_parameter("flat_ground", true)
	else:
		ground.material = EveningLight.lying()
	lot.add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var things := Node2D.new()
	things.y_sort_enabled = true
	lot.add_child(things)
	for i in 148:
		var what := "yakitori" if i < 6 else "ramen" if i < 12 else "lantern" if i < 28 else "person%d" % (i % 4)
		var sprite := Sprite2D.new()
		sprite.texture = _picture("%s-%d" % [what, scale])
		sprite.position = IsoGrid.point_to_screen(Vector2(rng.randf_range(0, 11), rng.randf_range(0, 11))) * scale
		sprite.material = _lamplit_material(what, scale) if lamplit else EveningLight.standing()
		things.add_child(sprite)
		if lamplit and i >= 28:  # A shadow for everyone.
			var shadow := Sprite2D.new()
			shadow.texture = sprite.texture
			shadow.modulate = Color(0, 0, 0, 0.3)
			shadow.skew = 1.0
			shadow.show_behind_parent = true
			sprite.add_child(shadow)
	for i in 10:
		await process_frame
	var started := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
	print("%s: %.1f ms a frame" % [name, (Time.get_ticks_usec() - started) / 1000.0 / FRAMES])
	lot.free()


var _pictures: Dictionary[String, Texture2D] = {}
var _lit: Dictionary[String, ShaderMaterial] = {}


func _picture(name: String) -> Texture2D:
	if not _pictures.has(name):
		_pictures[name] = ImageTexture.create_from_image(Image.load_from_file(_folder + "/" + name + ".png"))
	return _pictures[name]


func _lamplit_material(what: String, scale: int) -> ShaderMaterial:
	if not _lit.has(what):
		var lit := EveningLight.material(StringName("lamplit " + what), LAMPLIT)
		lit.set_shader_parameter("faces", _picture("%s-%d-faces" % [what, scale]))
		var lamps := PackedVector3Array()
		for i in 8:
			lamps.append(Vector3(i % 4 * 3 + 1, i / 4 * 3 + 1, 1))
		lit.set_shader_parameter("lamps", lamps)
		var table := Image.create_empty(1024, 32, false, Image.FORMAT_RGB8)
		for x in 1024:
			for y in 32:
				table.set_pixel(x, y, Color((x % 32) / 31.0, y / 31.0, (x / 32) / 31.0))
		lit.set_shader_parameter("palette", ImageTexture.create_from_image(table))
		_lit[what] = lit
	return _lit[what]
