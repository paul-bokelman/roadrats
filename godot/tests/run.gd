extends Node
## Runs every test_*.gd in the project: tools/test.sh [--only=part,part] [--list]
## Prints one line per failing test and a total. Exit code 1 if anything failed or didn't load.
## Every test starts from the same: nothing left over from the one before (CleanSlate), the same random numbers, and
## navigation that is worked out within the step instead of whenever the computer gets to it.

const SLOW := 3.0                   ## seconds: longer than this is mentioned

var _passed := 0
var _failed := 0


func _ready() -> void:
	var only := PackedStringArray()
	var list := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
		elif arg == "--list":
			list = true
	NavigationServer3D.map_set_use_async_iterations(get_viewport().find_world_3d().navigation_map, false)
	var files := SourceFiles.scripts()
	files.sort()
	for file: String in files:
		if not file.get_file().begins_with("test_") or file == "res://tests/test_suite.gd" or not _wanted(file, only):
			continue
		if list:
			print(_suite_name(file))
			continue
		var script := load(file) as GDScript
		if script == null or not script.can_instantiate():
			_failed += 1
			print("  FAIL  %s does not load" % file)
			continue
		for method: Dictionary in script.get_script_method_list():
			var test: String = method.name
			if test.begins_with("test_"):
				await _run(script, test, "%s.%s" % [_suite_name(file), test.trim_prefix("test_")])
	if not list:
		print("%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _run(script: GDScript, test: String, called: String) -> void:
	var slate := CleanSlate.new(self)
	var catcher := ErrorCatcher.new()
	catcher.only_scripts = true
	OS.add_logger(catcher)
	seed(hash(called))
	var suite := script.new() as TestSuite
	add_child(suite)
	var began := Time.get_ticks_msec()
	await suite.call(test)
	var took := (Time.get_ticks_msec() - began) / 1000.0
	OS.remove_logger(catcher)
	var failures := suite.failures.duplicate()
	for error: String in catcher.errors:
		failures.append("crashed: " + error)
	if failures.is_empty():
		_passed += 1
	else:
		_failed += 1
		for failure: String in failures:
			print("  FAIL  %s: %s" % [called, failure])
	if took > SLOW:
		print("  SLOW  %s took %.1f s" % [called, took])
	await get_tree().process_frame      # (we are still inside the test's own call)
	slate.put_back()
	await get_tree().process_frame


func _suite_name(file: String) -> String:
	return file.get_file().trim_prefix("test_").trim_suffix(".gd")


func _wanted(file: String, only: PackedStringArray) -> bool:
	return only.is_empty() or Array(only).any(func(part: String) -> bool: return file.contains(part))
