extends SceneTree
## Saves a picture of the main scene. Use tools/screenshot.sh.

const SampleMarket := preload("res://tests/sample_market.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var frames := 30
	for arg in args.slice(1):
		if arg == "sample":
			SampleMarket.fill(main.lot)
		elif arg.begins_with("zoom="):
			main.camera.zoom_by(int(arg.trim_prefix("zoom=")) - 1, root.get_visible_rect().size / 2.0)
		elif arg.begins_with("cell="):
			var at := arg.trim_prefix("cell=").split_floats(",")
			main.camera.look_at_cell(Vector2(at[0], at[1]))
		elif arg.is_valid_int():
			frames = int(arg)
		else:
			printerr("unknown option: " + arg)
			quit(1)
			return
	for frame in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(args[0]))
