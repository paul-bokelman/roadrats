class_name KeyBindings
extends RefCounted
## Which key or mouse button does what, and changing it. The actions and their first keys are in the project's input map.
## A key is written as a code, "key:69" or "mouse:1". Bindings hold only what the player changed: {action: code}.

const KEY := "key:"
const MOUSE := "mouse:"
const RESERVED := KEY_ESCAPE   ## always pauses and goes back, so nothing else can have it
const KEY_NAMES: Dictionary[int, String] = {KEY_ESCAPE: "Esc", KEY_CTRL: "Ctrl"}
const MOUSE_NAMES: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}

static var _first: Dictionary[StringName, Array] = {}   # the events an action had before the player changed it


## Every action of the game that has a key the player may change, in the order of the input map.
static func actions() -> Array[StringName]:
	var found: Array[StringName] = []
	for action: StringName in InputMap.get_actions():
		var code := code_of(action)
		if not action.begins_with("ui_") and code != "" and code != KEY + str(RESERVED):
			found.append(action)
	return found


## "move_forward" reads "Move forward".
static func title_of(action: StringName) -> String:
	var words := String(action).replace("_", " ")
	return words.left(1).to_upper() + words.substr(1)


## The action's first key or mouse button, "" if it has neither.
static func code_of(action: StringName) -> String:
	if InputMap.has_action(action):
		for event: InputEvent in InputMap.action_get_events(action):
			if code_from(event) != "":
				return code_from(event)
	return ""


static func code_from(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return KEY + str(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return MOUSE + str((event as InputEventMouseButton).button_index)
	return ""


## What to print for a code: "E", "Space", "Left click".
static func name_of(code: String) -> String:
	if code.begins_with(MOUSE):
		var button := code.trim_prefix(MOUSE).to_int()
		return MOUSE_NAMES.get(button, "Mouse %d" % button)
	if not code.begins_with(KEY):
		return ""
	var key := code.trim_prefix(KEY).to_int() as Key
	if KEY_NAMES.has(key):
		return KEY_NAMES[key]
	if DisplayServer.get_name() != "headless" and key < KEY_SPECIAL:   # what is printed on that key on this keyboard
		var printed := DisplayServer.keyboard_get_keycode_from_physical(key)
		if printed != KEY_NONE:
			key = printed
	return OS.get_keycode_string(key)


## The bindings after giving `action` this key. If another action had it, the two swap, so nothing loses its key.
static func assign(bindings: Dictionary[StringName, String], action: StringName, code: String) -> Dictionary[StringName, String]:
	var changed := bindings.duplicate()
	if _event_for(code) == null:
		return changed
	for other: StringName in actions():
		if other != action and code_of(other) == code:
			changed[other] = code_of(action)
	changed[action] = code
	return changed


## Makes the input map match the bindings; every other action gets its first keys back.
static func apply(bindings: Dictionary[StringName, String]) -> void:
	for action: StringName in _first:
		if InputMap.has_action(action):
			_set_events(action, _first[action])
	for action: StringName in bindings:
		var event := _event_for(bindings[action])
		if event == null or not InputMap.has_action(action):
			continue
		if not _first.has(action):
			_first[action] = InputMap.action_get_events(action)
		var events: Array = _first[action].duplicate()
		for i in events.size():
			if code_from(events[i]) != "":   # the first key changes; spare keys and controller buttons stay
				events[i] = event
				break
		_set_events(action, events)


static func _set_events(action: StringName, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


static func _event_for(code: String) -> InputEvent:
	var number := code.get_slice(":", 1).to_int()
	if number <= 0 or number == RESERVED:
		return null
	if code.begins_with(KEY):
		var key := InputEventKey.new()
		key.physical_keycode = number as Key
		return key
	if code.begins_with(MOUSE):
		var button := InputEventMouseButton.new()
		button.button_index = number as MouseButton
		return button
	return null
