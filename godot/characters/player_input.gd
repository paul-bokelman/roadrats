class_name PlayerInput
extends Node
## Controls -> PlayerIntent. The only place that reads the keyboard, mouse and controller for the player: whatever else
## needs a button of his asks LocalPlayer.intent. Quiet while a screen is open.

var script_intent: PlayerIntent = null  ## tests and demos: do this instead of the controls

var _mouse := Vector2.ZERO
var _fresh: Dictionary[StringName, bool] = {}    ## buttons that were up while they counted: the click that closed a menu is no punch
var _punched := false
var _threw := false


func _unhandled_input(event: InputEvent) -> void:
	if script_intent != null or UiScreen.any_open():
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += motion.relative


## How far he turned since the last picture: radians to the right and down.
func take_look(tuning: PlayerTuning, delta: float) -> Vector2:
	var mouse := _mouse
	_mouse = Vector2.ZERO
	if script_intent != null or UiScreen.any_open():
		return Vector2.ZERO
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	return (mouse * tuning.mouse_speed + stick * tuning.stick_speed * delta) * Settings.look_speed


func read() -> PlayerIntent:
	var intent := PlayerIntent.new()
	if script_intent != null:
		return _read_script()
	if UiScreen.any_open():
		_fresh.clear()
		_press_hands(intent)
		return intent
	intent.move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	intent.run = Input.is_action_pressed(&"run")
	intent.crouch = Input.is_action_pressed(&"crouch")
	intent.jump_held = Input.is_action_pressed(&"jump")
	intent.jump = Input.is_action_just_pressed(&"jump")
	intent.use = Input.is_action_just_pressed(&"use")
	intent.reach_held = Input.is_action_pressed(&"reach")
	intent.steal = intent.use and intent.reach_held
	intent.pause = Input.is_action_just_pressed(&"pause")
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not UiDevice.on_controller and Input.get_connected_joypads().is_empty():
		_fresh.clear()
	else:
		intent.punch_held = _holds(&"punch", Input.is_action_pressed(&"punch"))
		intent.throw_held = _holds(&"throw", Input.is_action_pressed(&"throw"))
	_press_hands(intent)
	return intent


func _holds(button: StringName, pressed: bool) -> bool:
	if not pressed:
		_fresh[button] = true
		return false
	return _fresh.has(button)


## Punch and throw are pressed on the step that they begin to be held: a script only holds them.
func _press_hands(now: PlayerIntent) -> void:
	now.punch = now.punch_held and not _punched
	now.throw = now.throw_held and not _threw
	_punched = now.punch_held
	_threw = now.throw_held


func _read_script() -> PlayerIntent:
	var now := PlayerIntent.new()
	now.move = script_intent.move
	now.look = script_intent.look
	now.run = script_intent.run
	now.crouch = script_intent.crouch
	now.jump = script_intent.jump
	now.jump_held = script_intent.jump_held
	now.use = script_intent.use
	now.reach_held = script_intent.reach_held
	now.steal = script_intent.steal or (now.use and now.reach_held)
	now.pause = script_intent.pause
	now.pace = script_intent.pace
	now.punch_held = script_intent.punch_held or script_intent.punch
	now.throw_held = script_intent.throw_held or script_intent.throw
	_press_hands(now)
	script_intent.spend()
	return now
