extends Node
## Autoload `Settings`: the player's options, typed, applied the moment they change and saved a little later.
## Read and write them as plain values (`Settings.field_of_view`); `changed` names the one that changed. Owner: ui.
## Applied here: volumes, graphics level, renderer (from the next start), window, keys. Look speed and field of view are read by the player's camera,
## push to talk by the voice chat.

signal changed(key: StringName)

enum Graphics { LOW, MEDIUM, HIGH }
enum WindowMode { WINDOW, FULL_SCREEN }

const VERSION := 1
const FILE := "user://settings.json"
const SAVE_DELAY := 0.4   ## dragging a slider saves once
const KEYS: Array[StringName] = [
	&"volume_master", &"volume_music", &"volume_effects", &"volume_voice", &"push_to_talk",
	&"look_speed", &"field_of_view", &"steady_screen", &"graphics", &"renderer", &"window_mode", &"key_bindings",
]
const LOOK_SPEED := Vector2(0.2, 3.0)        ## lowest, highest
const FIELD_OF_VIEW := Vector2(60.0, 105.0)
const GRAPHICS: GraphicsTuning = preload("res://core/graphics_tuning.tres")   ## what each graphics level sets

var volume_master := 1.0:
	set(value):
		var was := volume_master
		volume_master = clampf(value, 0.0, 1.0)
		_after(&"volume_master", was)
var volume_music := 1.0:
	set(value):
		var was := volume_music
		volume_music = clampf(value, 0.0, 1.0)
		_after(&"volume_music", was)
var volume_effects := 1.0:
	set(value):
		var was := volume_effects
		volume_effects = clampf(value, 0.0, 1.0)
		_after(&"volume_effects", was)
var volume_voice := 1.0:
	set(value):
		var was := volume_voice
		volume_voice = clampf(value, 0.0, 1.0)
		_after(&"volume_voice", was)
var push_to_talk := false:
	set(value):
		var was := push_to_talk
		push_to_talk = value
		_after(&"push_to_talk", was)
var look_speed := 1.0:
	set(value):
		var was := look_speed
		look_speed = clampf(value, LOOK_SPEED.x, LOOK_SPEED.y)
		_after(&"look_speed", was)
var field_of_view := 75.0:
	set(value):
		var was := field_of_view
		field_of_view = clampf(value, FIELD_OF_VIEW.x, FIELD_OF_VIEW.y)
		_after(&"field_of_view", was)
var steady_screen := false:                 ## beer and pills move the camera much less (effects/)
	set(value):
		var was := steady_screen
		steady_screen = value
		_after(&"steady_screen", was)
var graphics := Graphics.MEDIUM:
	set(value):
		var was := graphics
		graphics = clampi(value, 0, Graphics.size() - 1) as Graphics
		_after(&"graphics", was)
var renderer := RendererChoice.Kind.FULL:   ## what the player gets from the next start on
	set(value):
		var was := renderer
		renderer = clampi(value, 0, RendererChoice.Kind.size() - 1) as RendererChoice.Kind
		_renderer_chosen = _renderer_chosen or renderer != was
		_after(&"renderer", was)
var window_mode := WindowMode.WINDOW:
	set(value):
		var was := window_mode
		window_mode = clampi(value, 0, WindowMode.size() - 1) as WindowMode
		_after(&"window_mode", was)
var key_bindings: Dictionary[StringName, String] = {}:   ## only what the player changed: see KeyBindings
	set(value):
		var was := key_bindings
		key_bindings = value
		_after(&"key_bindings", was)

## Where they are saved. "" saves nothing: tests, checks and scenes started on their own never touch the player's file.
var path := FILE if _is_real_launch() else ""
var restarting := false       ## the game is about to quit and has already been started again: nothing should begin

var _save_in := 0.0
var _renderer_chosen := false ## by the player, or for a weak PC. Otherwise it isn't saved: a better driver may change it


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size_changed.connect(_apply.bind(&"graphics"))
	graphics = _fitting_graphics()
	renderer = _fitting_renderer()
	load_file()
	if _is_players_launch() and RendererChoice.must_restart(renderer, RenderingServer.get_current_rendering_method(),
			str(ProjectSettings.get_setting_with_override(&"rendering/renderer/rendering_method")), OS.get_cmdline_user_args()):
		if restart(OS.get_cmdline_args() + OS.get_cmdline_user_args()):   # (Steam's invites come among the first)
			return
	for key: StringName in KEYS:
		_apply(key)


func _process(delta: float) -> void:
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0:
			save_file()


func _exit_tree() -> void:
	if _save_in > 0.0:
		save_file()


## Everything back to how the game comes.
func reset() -> void:
	var fresh := (get_script() as GDScript).new() as Node
	for key: StringName in KEYS:
		set(key, fresh.get(key))
	fresh.free()
	graphics = _fitting_graphics()
	renderer = _fitting_renderer()
	_renderer_chosen = renderer != RendererChoice.Kind.FULL


## Saves, starts the game again with the renderer chosen here and quits this one. game_args: what to do, as after `--`.
## False if it can't: then the choice waits for the next start. Tests, checks and pictures never restart.
func restart(game_args: PackedStringArray = []) -> bool:
	if path == "":
		return false
	save_file()
	restarting = RendererChoice.restart(renderer, game_args)
	if restarting:
		get_tree().quit()
	return restarting


## Where a new player starts: Low where the graphics are part of a PC's processor, or too old for the usual renderer.
static func _fitting_graphics() -> Graphics:
	var weak := RendererChoice.is_weak(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_vendor())
	return Graphics.LOW if weak or RenderingServer.get_current_rendering_method() == "gl_compatibility" else Graphics.MEDIUM


static func _fitting_renderer() -> RendererChoice.Kind:
	return RendererChoice.fitting(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_vendor(),
			RenderingServer.get_current_rendering_method())


# --- The file ---

func save_file() -> void:
	_save_in = 0.0
	if path == "":
		return
	var values := {}
	for key: StringName in KEYS:
		if key != &"renderer" or _renderer_chosen:
			values[key] = get(key)
	_store().write(_file_name(), VERSION, values)
	if path == FILE:                 # (a test's own file says nothing about the player's renderer)
		RendererChoice.write(RendererChoice.FILE, renderer)


## Reads what it understands: a value that is missing or of the wrong kind stays as it is.
func load_file() -> void:
	if path == "":
		return
	var values := _store().read(_file_name(), VERSION)
	for key: StringName in KEYS:
		var loaded: Variant = values.get(String(key))
		var now: Variant = get(key)
		if loaded is Dictionary and now is Dictionary:
			key_bindings = _bindings_from(loaded as Dictionary)
		elif (loaded is bool and now is bool) or (loaded is float and (now is float or now is int)):
			set(key, loaded)
			_renderer_chosen = _renderer_chosen or key == &"renderer"
	_save_in = 0.0


func _store() -> Save:
	return Save.new(path.get_base_dir())


func _file_name() -> String:
	return path.get_file().get_basename()


func _bindings_from(raw: Dictionary) -> Dictionary[StringName, String]:
	var bindings: Dictionary[StringName, String] = {}
	for action: Variant in raw:
		if raw[action] is String:
			bindings[StringName(str(action))] = raw[action]
	return bindings


## Not a real launch: no window (tests, checks), or a scene named on the command line (tools/shot.sh, the editor's Play Scene).
static func _is_real_launch() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	for arg: String in OS.get_cmdline_args():
		if arg.begins_with("res://"):
			return false
	return true


## Someone playing: not the editor's Play button.
func _is_players_launch() -> bool:
	return path != "" and not EngineDebugger.is_active()


# --- Applying ---

func _after(key: StringName, was: Variant) -> void:
	if get(key) == was:
		return
	if is_inside_tree():
		_apply(key)
	changed.emit(key)
	_save_in = SAVE_DELAY


func _apply(key: StringName) -> void:
	match key:
		&"volume_master", &"volume_music", &"volume_effects", &"volume_voice":
			var volume: float = get(key)
			Audio.set_volume(StringName(key.trim_prefix("volume_").capitalize()), volume)  # buses: Master, Music...
		&"graphics":
			_apply_graphics()
		&"window_mode":
			_apply_window()
		&"key_bindings":
			KeyBindings.apply(key_bindings)
			UiDevice.refresh_labels()


func _apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	GRAPHICS.apply(graphics, get_viewport(), get_window().size.y)


func _apply_window() -> void:
	if path == "":
		return   # pictures and single scenes keep the window they asked for
	var full := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if window_mode == WindowMode.FULL_SCREEN and not full:
		get_window().mode = Window.MODE_FULLSCREEN
	elif window_mode == WindowMode.WINDOW and full:
		get_window().mode = Window.MODE_WINDOWED
