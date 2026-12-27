class_name HandButtons
extends Node
## The two buttons that only his hands know: punch and throw. (Use and reach come with PlayerIntent.) Quiet while a screen
## is open. It is a bridge: once PlayerIntent has these four, this file goes.

var scripted := false               ## tests and films set punch_held and throw_held themselves
var punch := false                  ## pressed on this step
var punch_held := false
var throw := false
var throw_held := false

var _punched := false
var _threw := false


func read() -> void:
	if not scripted:
		var quiet := UiScreen.any_open() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Input.get_connected_joypads().is_empty()
		punch_held = not quiet and Input.is_action_pressed(&"punch")
		throw_held = not quiet and Input.is_action_pressed(&"throw")
	punch = punch_held and not _punched
	throw = throw_held and not _threw
	_punched = punch_held
	_threw = throw_held
