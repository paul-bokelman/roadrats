extends TestSuite
## Which machine gets which renderer, and that the game never starts itself again and again.

const FULL := RendererChoice.Kind.FULL
const BASIC := RendererChoice.Kind.BASIC
const INTEGRATED := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
const DISCRETE := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
const TRIED := "user://test_renderer.cfg"


func test_only_a_weak_pc_starts_in_basic() -> void:
	eq(RendererChoice.fitting(INTEGRATED, "Intel", "forward_plus"), BASIC, "an Intel laptop")
	eq(RendererChoice.fitting(INTEGRATED, "AMD", "forward_plus"), BASIC, "an AMD laptop without a card")
	eq(RendererChoice.fitting(INTEGRATED, "Intel", "mobile"), BASIC, "the same after the restart")
	eq(RendererChoice.fitting(INTEGRATED, "Apple", "forward_plus"), FULL, "a Mac")
	eq(RendererChoice.fitting(DISCRETE, "NVIDIA", "forward_plus"), FULL, "a graphics card")
	eq(RendererChoice.fitting(INTEGRATED, "Intel", "gl_compatibility"), FULL, "on the engine's fallback nothing is chosen")
	eq(RendererChoice.fitting(RenderingDevice.DEVICE_TYPE_OTHER, "", "dummy"), FULL, "without a window")


func test_it_restarts_only_to_change_the_renderer() -> void:
	check(_restarts(BASIC, "forward_plus", "forward_plus"), "a weak PC's first start, or Basic chosen")
	check(_restarts(FULL, "mobile", "mobile"), "Full chosen while the engine's file still says Basic")
	check(not _restarts(FULL, "forward_plus", "forward_plus"), "Full already runs")
	check(not _restarts(BASIC, "mobile", "mobile"), "Basic already runs")
	check(not _restarts(BASIC, "mobile", "forward_plus"), "Basic already runs, named on the command line")
	check(not _restarts(FULL, "mobile", "forward_plus"), "the command line decides")
	for wanted: RendererChoice.Kind in [FULL, BASIC] as Array[RendererChoice.Kind]:
		for asked: String in RendererChoice.METHODS:
			check(not _restarts(wanted, "gl_compatibility", asked), "the engine fell back")


func test_it_never_restarts_twice() -> void:
	for wanted: RendererChoice.Kind in [FULL, BASIC] as Array[RendererChoice.Kind]:
		var args := RendererChoice.restart_args(wanted, ["--host"])
		var game_args := args.slice(args.find("--") + 1)
		for running: String in RendererChoice.METHODS + ["gl_compatibility"] as Array[String]:
			for asked: String in RendererChoice.METHODS:
				check(not RendererChoice.must_restart(wanted, running, asked, game_args), "%s of %s, wanting %d" % [running, asked, wanted])


func test_a_restart_keeps_what_the_game_was_started_to_do() -> void:
	var args := RendererChoice.restart_args(BASIC, ["+connect_lobby", "7", "--name=Alex", RendererChoice.RESTARTED])
	eq(args[args.find("--rendering-method") + 1], "mobile", "the renderer")
	eq(args.slice(args.find("--") + 1), PackedStringArray(["+connect_lobby", "7", "--name=Alex", RendererChoice.RESTARTED]), "the rest")


func test_the_engine_can_read_the_choice() -> void:
	RendererChoice.write(TRIED, BASIC)
	var file := ConfigFile.new()
	eq(file.load(TRIED), OK, "the file")
	eq(file.get_value("rendering", "renderer/rendering_method"), "mobile", "Basic")
	RendererChoice.write(TRIED, FULL)
	check(not FileAccess.file_exists(TRIED), "Full is the project's own: no file")
	RendererChoice.write(TRIED, FULL)


func test_a_saved_choice_wins_and_nothing_is_saved_unchosen() -> void:
	const PLACE := "user://test_renderer_settings.json"
	for saved: RendererChoice.Kind in [FULL, BASIC] as Array[RendererChoice.Kind]:
		for fitted: RendererChoice.Kind in [FULL, BASIC] as Array[RendererChoice.Kind]:
			Save.new("user://").write("test_renderer_settings", 1, {"renderer": saved})
			var settings := _settings(PLACE)
			settings.renderer = fitted
			settings.load_file()
			eq(settings.renderer, saved, "saved %d on a PC that would get %d" % [saved, fitted])
			settings.save_file()
			eq(Save.new("user://").read("test_renderer_settings", 1).get("renderer"), float(saved), "and it stays saved")
			settings.free()
	Save.new("user://").erase("test_renderer_settings")
	var fresh := _settings(PLACE)
	fresh.save_file()
	check(not Save.new("user://").read("test_renderer_settings", 1).has("renderer"), "a renderer nobody chose isn't saved")
	fresh.free()
	Save.new("user://").erase("test_renderer_settings")


func test_tests_and_tools_never_restart() -> void:
	check(not Settings.restart(), "refused")
	check(not Settings.restarting, "and nothing is on its way")


func _restarts(wanted: RendererChoice.Kind, running: String, asked: String) -> bool:
	return RendererChoice.must_restart(wanted, running, asked, ["--host"])


func _settings(place: String) -> Node:
	var settings := (load("res://core/settings.gd") as GDScript).new() as Node
	settings.path = place
	return settings
