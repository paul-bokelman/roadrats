extends TestSuite
## The player's options: limits, the file, the keys. Uses its own file, never the player's.

const FILE := "user://test_settings.json"
const ACTION := &"test_jump"
const OTHER := &"test_use"


func test_a_test_never_uses_the_players_file() -> void:
	eq(Settings.path, "", "the real autoload saves nothing here")


func test_values_survive_a_round_trip() -> void:
	var first := _fresh()
	first.volume_music = 0.35
	first.push_to_talk = true
	first.look_speed = 1.7
	first.steady_screen = true
	first.field_of_view = 90.0
	first.graphics = first.Graphics.HIGH
	first.window_mode = first.WindowMode.FULL_SCREEN
	first.key_bindings = {&"nothing": "key:70"} as Dictionary[StringName, String]
	first.save_file()
	var second := _fresh()
	second.load_file()
	for key: StringName in first.KEYS:
		eq(second.get(key), first.get(key), String(key))
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	eq(int(saved["version"]), first.VERSION, "version")
	_done([first, second])


func test_a_bad_file_leaves_the_defaults() -> void:
	for text: String in ["", "not json", "[]", "{\"values\": 3}",
			"{\"version\": 1, \"data\": {\"look_speed\": \"fast\", \"push_to_talk\": 1, \"graphics\": {}, \"key_bindings\": 4, \"unknown\": 1}}"]:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var settings := _fresh()
		var untouched := _fresh()
		settings.load_file()
		for key: StringName in settings.KEYS:
			eq(settings.get(key), untouched.get(key), "%s after %s" % [key, text])
		_done([settings, untouched])


func test_values_stay_in_range_and_say_when_they_change() -> void:
	var settings := _fresh()
	var heard: Array[StringName] = []
	settings.changed.connect(func(key: StringName) -> void: heard.append(key))
	settings.field_of_view = 500.0
	near(settings.field_of_view, settings.FIELD_OF_VIEW.y, "field of view")
	settings.field_of_view = 400.0
	settings.graphics = 9
	eq(settings.graphics, settings.Graphics.HIGH, "graphics")
	eq(heard, [&"field_of_view", &"graphics"] as Array[StringName], "one signal per real change")
	settings.reset()
	near(settings.field_of_view, 75.0, "after a reset")
	_done([settings])


func test_changing_a_key_swaps_with_the_action_that_had_it() -> void:
	_add_action(ACTION, KEY_F13)
	_add_action(OTHER, KEY_F14)
	var spare := InputEventJoypadButton.new()
	spare.button_index = JOY_BUTTON_X
	InputMap.action_add_event(ACTION, spare)
	check(KeyBindings.actions().has(ACTION), "it is in the list")
	var none: Dictionary[StringName, String] = {}
	var bindings := KeyBindings.assign(none, ACTION, "key:%d" % KEY_F14)
	KeyBindings.apply(bindings)
	eq(KeyBindings.code_of(ACTION), "key:%d" % KEY_F14, "the new key")
	eq(KeyBindings.code_of(OTHER), "key:%d" % KEY_F13, "the other got the old one")
	check(InputMap.action_has_event(ACTION, spare), "the controller button stays")
	eq(KeyBindings.assign(none, ACTION, "key:%d" % KEY_ESCAPE), none, "Esc can't be taken")
	KeyBindings.apply(none)
	eq(KeyBindings.code_of(ACTION), "key:%d" % KEY_F13, "back to the first key")
	InputMap.erase_action(ACTION)
	InputMap.erase_action(OTHER)


func _fresh() -> Node:
	var settings := (load("res://core/settings.gd") as GDScript).new() as Node
	settings.path = FILE
	return settings


func _done(all: Array[Node]) -> void:
	for settings: Node in all:
		settings.free()
	for left: String in [FILE, FILE.replace(".json", ".unreadable.json")]:
		if FileAccess.file_exists(left):
			DirAccess.remove_absolute(left)


func _add_action(action: StringName, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.add_action(action)
	InputMap.action_add_event(action, event)
