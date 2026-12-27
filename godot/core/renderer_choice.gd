class_name RendererChoice
extends RefCounted
## Which renderer the game draws with: Full (Forward+, the look as designed) or Basic (Mobile, much cheaper, for weak PCs).
## Godot picks its renderer before any script runs, so the choice lies in a small file that the engine itself reads at
## start (project.godot: project_settings_override, in exported games only) and a change needs a restart.
## Settings holds the choice; this knows how to decide it, where to write it and how to start the game again.

enum Kind { FULL, BASIC }

const METHODS: Array[String] = ["forward_plus", "mobile"]        ## Godot's names, by Kind
const FILE := "user://renderer.cfg"                              ## the same as in project.godot
const RESTARTED := "--restarted"                                 ## a game started by restart() never does so by itself again


## Graphics that are part of a PC's processor. Apple's are too, but fast.
static func is_weak(adapter: RenderingDevice.DeviceType, vendor: String) -> bool:
	return adapter == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU and vendor != "Apple"


## Where a player who never chose starts. On the engine's own fallback (Compatibility) there is nothing to choose.
static func fitting(adapter: RenderingDevice.DeviceType, vendor: String, running: String) -> Kind:
	return Kind.BASIC if is_weak(adapter, vendor) and running in METHODS else Kind.FULL


## Whether the game, just started, must start again to get what is wanted.
## asked: the renderer in the project's settings. If another one runs, the command line or the engine's fallback decided.
static func must_restart(wanted: Kind, running: String, asked: String, args: PackedStringArray) -> bool:
	return running in METHODS and running != METHODS[wanted] and running == asked and not RESTARTED in args


## Puts the choice where the engine reads it. Full is what the project says, so it needs no file.
static func write(path: String, wanted: Kind) -> void:
	if wanted == Kind.FULL:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var file := ConfigFile.new()
	file.set_value("rendering", "renderer/rendering_method", METHODS[wanted])
	if file.save(path) != OK:
		push_warning("Can't write %s: the renderer stays as it is" % path)


## Starts the game again with this renderer; the caller then quits. False if it could not be started: play on.
## The renderer is also named on the command line, for a game run from its source, which reads no file.
static func restart(wanted: Kind, game_args: PackedStringArray) -> bool:
	return OS.create_instance(restart_args(wanted, game_args)) > 0


static func restart_args(wanted: Kind, game_args: PackedStringArray) -> PackedStringArray:
	var args := PackedStringArray()
	if OS.has_feature("editor"):                 # run from its source: Godot has to be told which project
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--rendering-method", METHODS[wanted], "--"])
	for arg: String in game_args:
		if arg != RESTARTED:
			args.append(arg)
	args.append(RESTARTED)
	return args
