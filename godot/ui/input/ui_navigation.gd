class_name UiNavigation
extends Node
## What Godot's own menu movement lacks: a held stick or d-pad repeats, and W A S D move like the arrows
## (except while typing: a text field takes the letters first). Part of every UiScreen.

const DIRECTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]
const LETTERS: Dictionary[int, StringName] = {KEY_W: &"ui_up", KEY_S: &"ui_down", KEY_A: &"ui_left", KEY_D: &"ui_right"}

var _held := &""
var _wait := 0.0

@onready var _screen := owner as UiScreen


func _process(delta: float) -> void:
	var held := _held_direction()
	if held != _held:
		_held = held
		_wait = UiLook.REPEAT_WAIT
	elif held != &"":
		_wait -= delta
		if _wait <= 0.0:
			_wait += UiLook.REPEAT_EVERY
			_press(held)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _screen.is_top() and key and key.pressed and LETTERS.has(key.physical_keycode):
		get_viewport().set_input_as_handled()
		_press(LETTERS[key.physical_keycode])


func _held_direction() -> StringName:
	if UiDevice.on_controller and _screen.is_top():   # a keyboard repeats by itself
		for direction: StringName in DIRECTIONS:
			if Input.is_action_pressed(direction):
				return direction
	return &""


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)
