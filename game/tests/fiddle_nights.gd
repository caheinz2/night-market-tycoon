extends SceneTree
## The random-changes test over many nights; see tools/fiddle-nights.sh.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var nights := int(args[0]) if args.size() > 0 else 60
	var first_seed := int(args[1]) if args.size() > 1 else 0
	if nights < 1:
		printerr("needs at least 1 night")
		quit(1)
		return
	var script: GDScript = load("res://tests/test_market_night.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var suite: Object = script.new()
	var problem: String = suite.random_changes(nights, first_seed)
	print("%d nights from seed %d: %s" % [nights, first_seed, "no problem reported" if problem == "" else "FAILED, " + problem])
	quit(0 if problem == "" else 1)
