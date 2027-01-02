extends SceneTree
## Runs every test_* method in tests/test_*.gd. A test returns "" when it
## passes, or a message saying what went wrong.
##
## Given a folder after --, several of these can share the tests: each test is
## run by whichever process makes its folder there first. A file can have a constant
## SHARES with a group for some of its tests: those of one group, also in other files,
## are all run by the same process, as they look at the same nights. tools/test-report.awk
## reads the lines that start with @, and everything printed between two of them.

const PlayedNights := preload("res://tests/played_nights.gd")

var _claims := ""
# The groups of tests that this process has, or hasn't, got hold of.
var _groups: Dictionary[String, bool] = {}


func _init() -> void:
	# From the first frame on, tests can add nodes to the tree.
	await process_frame
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_claims = args[0]
	PlayedNights.keeps = true
	var found := 0
	var run := 0
	var failures := 0
	var files := DirAccess.get_files_at("res://tests")
	# The files with long tests are late in the alphabet. Started last, one of
	# those would keep everyone waiting.
	files.reverse()
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures += 1
			if _claim(file):
				print("@fail %s doesn't load" % file)
			continue
		var suite: Object = script.new()
		for method in suite.get_method_list():
			if not method.name.begins_with("test_"):
				continue
			found += 1
			var test := "%s %s" % [file, method.name]
			var group: String = script.get_script_constant_map().get("SHARES", {}).get(method.name, "")
			if not (_claim_group(group) if group != "" else _claim(test.replace(" ", "."))):
				continue
			run += 1
			print("@start %s" % test)
			var started := Time.get_ticks_msec()
			# Tests may wait for frames.
			var problem: Variant = await suite.call(method.name)
			# A test that crashes returns null, which mustn't count as a pass.
			if not (problem is String and problem == ""):
				print("@fail %s: %s" % [test, "crashed, or returned no text" if problem == null else str(problem)])
				failures += 1
			print("@end %d %s" % [Time.get_ticks_msec() - started, test])
	# Without this line the run counts as broken off.
	print("@finished %d" % found)
	if _claims == "":
		print("%d tests, %d failures" % [run, failures])
	quit(1 if failures > 0 or found == 0 else 0)


func _claim_group(group: String) -> bool:
	if not _groups.has(group):
		_groups[group] = _claim("group." + group)
	return _groups[group]


func _claim(what: String) -> bool:
	return _claims == "" or DirAccess.make_dir_absolute(_claims.path_join(what)) == OK
