class_name UiDevice
extends RefCounted
## Which device the player used last (keys and mouse, or a controller), and what to print for an action on it.
## Everything in the group KEY_LABELS is told to `refresh()` when the device or the keys change.

const KEY_LABELS := &"ui_key_labels"
const STICK_USED := 0.5      ## a resting stick drifts
const MOUSE_USED := 3.0      ## pixels
const BUTTON_NAMES: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View",
	JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
}
const AXIS_NAMES: Dictionary[int, String] = {
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_LEFT_X: "LS", JOY_AXIS_LEFT_Y: "LS",
	JOY_AXIS_RIGHT_X: "RS", JOY_AXIS_RIGHT_Y: "RS",
}

static var on_controller := false

static var _window: Window


## Starts keeping track. Safe to call often: every part that prints a key does.
static func watch(tree: SceneTree) -> void:
	if _window == tree.root:
		return
	_window = tree.root
	_window.window_input.connect(note)
	_add_button(&"ui_accept", JOY_BUTTON_A)   # Godot leaves these two without a controller button
	_add_button(&"ui_cancel", JOY_BUTTON_B)


## The pages of a list turn with Q and E, and with the shoulder buttons.
static func watch_pages() -> void:
	_add_button(&"ui_page_up", JOY_BUTTON_LEFT_SHOULDER)
	_add_button(&"ui_page_down", JOY_BUTTON_RIGHT_SHOULDER)
	for pair: Array in [[&"ui_page_up", KEY_Q], [&"ui_page_down", KEY_E]]:
		var event := InputEventKey.new()
		event.physical_keycode = pair[1]
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


static func note(event: InputEvent) -> void:
	var now := on_controller
	if event is InputEventJoypadButton:
		now = true
	elif event is InputEventJoypadMotion:
		now = now or absf((event as InputEventJoypadMotion).axis_value) > STICK_USED
	elif event is InputEventKey or event is InputEventMouseButton:
		now = false
	elif event is InputEventMouseMotion:
		now = now and (event as InputEventMouseMotion).relative.length() < MOUSE_USED
	if now != on_controller:
		on_controller = now
		refresh_labels()


static func refresh_labels() -> void:
	if _window:
		_window.get_tree().call_group(KEY_LABELS, &"refresh")


## "E", or "X" on a controller. Falls back to the key when the controller has no button for it.
static func name_of(action: StringName) -> String:
	var button := _button_of(action) if on_controller else ""
	return button if button != "" else KeyBindings.name_of(KeyBindings.code_of(action))


## The mouse button that can be drawn for it, if that is what he presses.
static func mouse_button_of(action: StringName) -> MouseButton:
	var code := KeyBindings.code_of(action)
	if (on_controller and _button_of(action) != "") or not code.begins_with(KeyBindings.MOUSE):
		return MOUSE_BUTTON_NONE
	var button := code.trim_prefix(KeyBindings.MOUSE).to_int() as MouseButton
	return button if button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE] else MOUSE_BUTTON_NONE


static func _button_of(action: StringName) -> String:
	if InputMap.has_action(action):
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				return BUTTON_NAMES.get((event as InputEventJoypadButton).button_index, "")
			if event is InputEventJoypadMotion:
				return AXIS_NAMES.get((event as InputEventJoypadMotion).axis, "")
	return ""


static func _add_button(action: StringName, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1   # any controller
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
