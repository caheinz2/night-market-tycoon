extends SceneTree
## Runs every test_* method in tests/test_*.gd. A test returns "" when it
## passes, or a message saying what went wrong.


func _init() -> void:
	# From the first frame on, tests can add nodes to the tree.
	await process_frame
	var run := 0
	var failures := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			printerr("FAIL %s doesn't load" % file)
			failures += 1
			continue
		var suite: Object = script.new()
		for method in suite.get_method_list():
			if not method.name.begins_with("test_"):
				continue
			run += 1
			# Tests may wait for frames.
			var problem: Variant = await suite.call(method.name)
			# A test that crashes returns null, which mustn't count as a pass.
			if not (problem is String and problem == ""):
				printerr("FAIL %s %s: %s" % [file, method.name, problem])
				failures += 1
	print("%d tests, %d failures" % [run, failures])
	quit(1 if failures > 0 or run == 0 else 0)
