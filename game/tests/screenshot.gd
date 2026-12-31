extends SceneTree
## Saves a picture of the main scene. Use tools/screenshot.sh.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	for frame in int(args[1]) if args.size() > 1 else 30:
		await process_frame
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(args[0]))
